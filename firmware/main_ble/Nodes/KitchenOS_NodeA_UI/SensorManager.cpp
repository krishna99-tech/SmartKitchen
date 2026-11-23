
#include "SensorManager.h"
#include "State.h"
#include "Config.h"
#include "StorageManager.h"
#include "DisplayManager.h"

enum ScaleState {
    STATE_IDLE,
    STATE_REMOVED,
    STATE_UNSTABLE,
    STATE_WAIT_STABLE
};

void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(100); // 10Hz sampling cadence

  ScaleState currentState[NUM_SCALES];
  unsigned long stableTimestamp[NUM_SCALES];
  unsigned long idleStartTime[NUM_SCALES];
  unsigned long lastCreepCheck[NUM_SCALES];
  bool firstSample[NUM_SCALES];
  bool removalLogged[NUM_SCALES];

  for (int i = 0; i < NUM_SCALES; i++) {
      currentState[i] = STATE_IDLE;
      firstSample[i] = true;
      removalLogged[i] = false;
      stableTimestamp[i] = 0;
      idleStartTime[i] = millis();
      lastCreepCheck[i] = millis();
  }
  
  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared[NUM_SCALES];
    bool calibrating[NUM_SCALES];
    int enabledScales = activeScaleCount;
    for (int i = 0; i < NUM_SCALES; i++) {
      tared[i] = isTared[i];
      calibrating[i] = calibrationActive[i];
    }
    xSemaphoreGive(stateMutex);

    if (!paired || enabledScales <= 0) continue;

    bool anyCalibrating = false;
    for (int i = 0; i < NUM_SCALES; i++) {
      if (calibrating[i]) { anyCalibrating = true; break; }
    }
    if (anyCalibrating) {
      // Pause normal scale tracking while calibration is in progress
      continue;
    }

    float raw_readings[NUM_SCALES] = {0};
    multiScale.get_units(raw_readings, 1);

    xSemaphoreTake(stateMutex, portMAX_DELAY);

    bool triggerAlert = false;
    char alertTriggerTitle[32] = "LIMIT EXCEEDED";
    char alertTriggerMessage[128] = "";

    // Standard scan: process paired & enabled scale channels with 5-point median filter
    for (int sIdx = 0; sIdx < NUM_SCALES; sIdx++) {
      if (sIdx >= enabledScales) continue;
      if (calibrating[sIdx]) continue;
      if (!tared[sIdx]) continue;

      // 1. 5-point sliding window median filter to eliminate ADC noise & Wi-Fi RF spikes
      static float rawBuffer[NUM_SCALES][5] = {};
      static int rawCount[NUM_SCALES] = {};
      static int rawIdx[NUM_SCALES] = {};

      rawBuffer[sIdx][rawIdx[sIdx]] = raw_readings[sIdx];
      rawIdx[sIdx] = (rawIdx[sIdx] + 1) % 5;
      if (rawCount[sIdx] < 5) rawCount[sIdx]++;

      float sorted[5];
      for (int k = 0; k < rawCount[sIdx]; k++) {
        sorted[k] = rawBuffer[sIdx][k];
      }
      for (int i = 1; i < rawCount[sIdx]; i++) {
        float key = sorted[i];
        int j = i - 1;
        while (j >= 0 && sorted[j] > key) {
          sorted[j + 1] = sorted[j];
          j--;
        }
        sorted[j + 1] = key;
      }
      float raw = sorted[rawCount[sIdx] / 2];

      currentWeight[sIdx] = raw;

      // 2. Zero-Deadband Snapping: snap any empty resting reading within ±ZERO_DEADBAND (2.0g) to clean 0.0g
      float actualWeight = currentWeight[sIdx];
      if (abs(actualWeight) <= ZERO_DEADBAND) {
        actualWeight = 0.0f;
        currentWeight[sIdx] = 0.0f;
      }

      // 3. Stability buffer evaluation over STABILITY_SAMPLES (8 samples = 800ms)
      weightHistory[sIdx][historyIndex[sIdx]] = actualWeight;
      historyIndex[sIdx] = (historyIndex[sIdx] + 1) % STABILITY_SAMPLES;

      float minVal = 9999.0f, maxVal = -9999.0f;
      for (int i = 0; i < STABILITY_SAMPLES; i++) {
        if (weightHistory[sIdx][i] < minVal) minVal = weightHistory[sIdx][i];
        if (weightHistory[sIdx][i] > maxVal) maxVal = weightHistory[sIdx][i];
      }
      bool stableNow = (maxVal - minVal) < STABILITY_THRESHOLD;
      scaleIsStable[sIdx] = stableNow;

      // 4. Initial state sync on first sample after boot/tare
      static float preLiftWeight[NUM_SCALES] = {0};
      static bool containerWasLifted[NUM_SCALES] = {false};

      if (firstSample[sIdx]) {
        firstSample[sIdx] = false;
        if (actualWeight < MIN_WEIGHT_THRESHOLD) {
          currentState[sIdx] = STATE_REMOVED;
          containerWasLifted[sIdx] = true;
          preLiftWeight[sIdx] = 0.0f;
        } else {
          currentState[sIdx] = STATE_IDLE;
          lastStableWeight[sIdx] = actualWeight;
          preLiftWeight[sIdx] = actualWeight;
          containerWasLifted[sIdx] = false;
        }
        continue;
      }

      // ────────────────────────────────────────────────────────────────────────
      // STRICT CONTAINER LIFT-AND-RETURN FINITE STATE MACHINE
      // Enforces physical lift before any consumption event can ever fire.
      // Resting drift (< 1.0g) is absorbed locally and CANNOT fire cloud events.
      // ────────────────────────────────────────────────────────────────────────
      switch (currentState[sIdx]) {
        case STATE_IDLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            // Container physically LIFTED! Enter STATE_REMOVED
            currentState[sIdx] = STATE_REMOVED;
            preLiftWeight[sIdx] = lastStableWeight[sIdx];
            containerWasLifted[sIdx] = true;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            removalLogged[sIdx] = false;
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }

            // If this jar has an active health limit alert, notify the chef upon lifting
            if (hasSensorAlert[sIdx]) {
              if (strlen(sensorAlertMessage[sIdx]) > 0) {
                strncpy(alertTriggerMessage, sensorAlertMessage[sIdx], sizeof(alertTriggerMessage) - 1);
                alertTriggerMessage[sizeof(alertTriggerMessage) - 1] = '\0';
              } else {
                snprintf(alertTriggerMessage, sizeof(alertTriggerMessage), "Limit Exceeded: %s", materialNames[sIdx]);
              }
              strncpy(alertTriggerTitle, "LIMIT EXCEEDED", sizeof(alertTriggerTitle) - 1);
              triggerAlert = true;
            }
          } else {
            // Container is resting on the scale platform.
            // NO cloud events are ever generated while resting without being lifted.
            // Auto-zero tracking slowly slews ambient micro-drift (< 1.0g) into baseline.
            if (millis() - lastCreepCheck[sIdx] >= 3000) {
              lastCreepCheck[sIdx] = millis();
              float driftDelta = actualWeight - lastStableWeight[sIdx];
              if (abs(driftDelta) < 1.0f) {
                lastStableWeight[sIdx] = actualWeight; // Slew baseline to eliminate accumulated micro-drift
              }
            }
          }
          break;

        case STATE_REMOVED:
          if (actualWeight >= MIN_WEIGHT_THRESHOLD) {
            // Container returned or replaced on scale platform
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            removalLogged[sIdx] = false;
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else if (stableNow) {
            // Scale platform is empty and stable at ~0g
            if (lastStableWeight[sIdx] >= MIN_WEIGHT_THRESHOLD) {
              if (millis() - stableTimestamp[sIdx] > REMOVAL_DEBOUNCE_TIME && !removalLogged[sIdx]) {
                removalLogged[sIdx] = true;
                Serial.printf("[SensorManager] Scale %d container LIFTED (pre-lift: %.1fg)\n", sIdx, preLiftWeight[sIdx]);
              }
            }
          }
          break;

        case STATE_WAIT_STABLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            // Container was lifted again before settling
            currentState[sIdx] = STATE_REMOVED;
            stableTimestamp[sIdx] = millis();
            removalLogged[sIdx] = false;
          } else if (!stableNow) {
            // Still vibrating / oscillating: reset debounce timer
            stableTimestamp[sIdx] = millis();
          } else {
            // Container is completely stable! Settle for DEBOUNCE_TIME (1200ms)
            if (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME) {
              if (containerWasLifted[sIdx]) {
                float netDelta = preLiftWeight[sIdx] - actualWeight;
                
                if (netDelta >= 1.0f) {
                  // Genuine Consumption Event!
                  UpdateMessage msg;
                  msg.sensorIndex = sIdx;
                  msg.weight = actualWeight;
                  msg.preLiftWeight = preLiftWeight[sIdx];
                  msg.delta = netDelta;
                  strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                  msg.event[sizeof(msg.event) - 1] = '\0';
                  strncpy(msg.action, "consumption", sizeof(msg.action) - 1);
                  msg.action[sizeof(msg.action) - 1] = '\0';
                  msg.isTare = false;
                  msg.isBootSync = false;
                  time_t now; time(&now); msg.timestamp = now;
                  msg.seq = nextSeq();
                  
                  if (xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50)) != pdTRUE) {
                    Serial.println("[SensorManager] Warning: eventQueue full, dropped event.");
                  }
                  
                  lastConsumedWeights[sIdx] = netDelta;
                  oledLastConsumedWeight = netDelta;
                  currentWeight[sIdx] = actualWeight;
                  lastStableWeight[sIdx] = actualWeight;
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d CONSUMPTION: -%.1fg (pre: %.1fg -> post: %.1fg)\n",
                                sIdx, netDelta, preLiftWeight[sIdx], actualWeight);

                  // Trigger 3s consumption preview screen
                  queueConsumption(sIdx, materialNames[sIdx], netDelta, actualWeight);

                  awaitingConsumptionConfirm[sIdx] = true;
                  consumptionConfirmTimestamp[sIdx] = millis();
                } else if (netDelta <= -2.0f) {
                  // Genuine Refill Event!
                  UpdateMessage msg;
                  msg.sensorIndex = sIdx;
                  msg.weight = actualWeight;
                  msg.preLiftWeight = preLiftWeight[sIdx];
                  msg.delta = -netDelta;
                  strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                  msg.event[sizeof(msg.event) - 1] = '\0';
                  strncpy(msg.action, "refill", sizeof(msg.action) - 1);
                  msg.action[sizeof(msg.action) - 1] = '\0';
                  msg.isTare = false;
                  msg.isBootSync = false;
                  time_t now; time(&now); msg.timestamp = now;
                  msg.seq = nextSeq();
                  
                  if (xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50)) != pdTRUE) {
                    Serial.println("[SensorManager] Warning: eventQueue full, dropped event.");
                  }

                  currentWeight[sIdx] = actualWeight;
                  lastStableWeight[sIdx] = actualWeight;
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d REFILL: +%.1fg (pre: %.1fg -> post: %.1fg)\n",
                                sIdx, -netDelta, preLiftWeight[sIdx], actualWeight);
                } else {
                  // Container was lifted and returned without net consumption/refill (delta < 1.0g)
                  lastStableWeight[sIdx] = actualWeight;
                  Serial.printf("[SensorManager] Scale %d returned without change (delta: %.1fg). No cloud event sent.\n",
                                sIdx, netDelta);
                }
                containerWasLifted[sIdx] = false;
              } else {
                lastStableWeight[sIdx] = actualWeight;
              }

              currentState[sIdx] = STATE_IDLE;
              idleStartTime[sIdx] = millis();
            }
          }
          break;
      }
    }

    xSemaphoreGive(stateMutex);

    if (triggerAlert) {
      if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
        Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
        xSemaphoreGive(commsMutex);
      } else {
        Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
      }
      Serial.println("[SensorManager] Jar lifted with active limit alert; sounded buzzer without full-screen inventory alert.");
    }
  }
}
