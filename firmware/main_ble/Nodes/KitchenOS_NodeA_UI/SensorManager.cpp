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
  unsigned long lastReportedTime[NUM_SCALES];
  float lastReportedWeight[NUM_SCALES];
  bool firstSample[NUM_SCALES];
  bool removalLogged[NUM_SCALES];
  static float preLiftWeight[NUM_SCALES] = {0};
  static bool containerWasLifted[NUM_SCALES] = {false};

  for (int i = 0; i < NUM_SCALES; i++) {
      currentState[i] = STATE_IDLE;
      firstSample[i] = true;
      removalLogged[i] = false;
      stableTimestamp[i] = 0;
      idleStartTime[i] = millis();
      lastCreepCheck[i] = millis();
      lastReportedTime[i] = 0;
      lastReportedWeight[i] = -999.0f;
  }
  
  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool calibrating[NUM_SCALES];
    int enabledScales = (activeScaleCount > 0 && activeScaleCount <= NUM_SCALES) ? activeScaleCount : 1;
    for (int i = 0; i < NUM_SCALES; i++) {
      calibrating[i] = calibrationActive[i];
    }
    xSemaphoreGive(stateMutex);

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

    // Standard scan: process all enabled scale channels with 5-point median filter
    for (int sIdx = 0; sIdx < NUM_SCALES; sIdx++) {
      if (sIdx >= enabledScales) continue;
      if (calibrating[sIdx]) continue;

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
      if (firstSample[sIdx]) {
        firstSample[sIdx] = false;
        currentState[sIdx] = STATE_IDLE;
        containerWasLifted[sIdx] = false;

        if (actualWeight < MIN_WEIGHT_THRESHOLD) {
          // Empty scale at boot: establish zero baseline without triggering refill
          lastStableWeight[sIdx] = 0.0f;
          preLiftWeight[sIdx] = 0.0f;
        } else {
          // Container already on scale at boot: establish container baseline
          lastStableWeight[sIdx] = actualWeight;
          preLiftWeight[sIdx] = actualWeight;
        }
        lastReportedWeight[sIdx] = actualWeight;
        lastReportedTime[sIdx] = millis();
        continue;
      }

      // ────────────────────────────────────────────────────────────────────────
      // UNIVERSAL FINITE STATE MACHINE: LIFT-CYCLE, IN-PLACE DELTA & LIVE WEIGHT
      // ────────────────────────────────────────────────────────────────────────
      switch (currentState[sIdx]) {
        case STATE_IDLE:
          // Container physical lift check:
          // Negative reading (< -5.0g) OR weight drops below empty threshold when baseline was a resting container
          if ((actualWeight < -5.0f) || (actualWeight < MIN_WEIGHT_THRESHOLD && lastStableWeight[sIdx] >= CONTAINER_MIN_WEIGHT)) {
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

            // Broadcast live weight = 0.0g to app so user sees scale is empty (NOT a consumption!)
            UpdateMessage liveMsg;
            liveMsg.sensorIndex = sIdx;
            liveMsg.weight = 0.0f;
            liveMsg.preLiftWeight = preLiftWeight[sIdx];
            liveMsg.delta = 0.0f;
            strncpy(liveMsg.event, "live_weight", sizeof(liveMsg.event) - 1);
            liveMsg.event[sizeof(liveMsg.event) - 1] = '\0';
            liveMsg.action[0] = '\0';
            liveMsg.isTare = false;
            liveMsg.isBootSync = false;
            time_t now; time(&now); liveMsg.timestamp = now;
            liveMsg.seq = nextSeq();
            xQueueSend(eventQueue, &liveMsg, 0);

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
          } else if (lastStableWeight[sIdx] < MIN_WEIGHT_THRESHOLD && actualWeight >= CONTAINER_MIN_WEIGHT) {
            // Initial placement of a container onto a previously empty scale platform
            // Establish baseline without firing false consumption or refill
            if (stableNow && (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME)) {
              lastStableWeight[sIdx] = actualWeight;
              preLiftWeight[sIdx] = actualWeight;
              containerWasLifted[sIdx] = false;
              lastReportedWeight[sIdx] = actualWeight;
              lastReportedTime[sIdx] = millis();
              Serial.printf("[SensorManager] Scale %d container PLACED on scale: %.1fg (baseline set)\n", sIdx, actualWeight);

              UpdateMessage liveMsg;
              liveMsg.sensorIndex = sIdx;
              liveMsg.weight = actualWeight;
              liveMsg.preLiftWeight = actualWeight;
              liveMsg.delta = 0.0f;
              strncpy(liveMsg.event, "live_weight", sizeof(liveMsg.event) - 1);
              liveMsg.event[sizeof(liveMsg.event) - 1] = '\0';
              liveMsg.action[0] = '\0';
              liveMsg.isTare = false;
              liveMsg.isBootSync = false;
              time_t now; time(&now); liveMsg.timestamp = now;
              liveMsg.seq = nextSeq();
              xQueueSend(eventQueue, &liveMsg, 0);
            }
          } else {
            // Container is resting on the platform.
            // Check for in-place consumption (e.g. scooping out) or in-place refill (pouring in directly)
            float inPlaceDelta = lastStableWeight[sIdx] - actualWeight;

            if (stableNow && (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME)) {
              if (inPlaceDelta >= 1.0f && inPlaceDelta < MAX_REASONABLE_DELTA && lastStableWeight[sIdx] >= CONTAINER_MIN_WEIGHT) {
                // In-Place Consumption Event (e.g., spoonful taken directly from jar)
                UpdateMessage msg;
                msg.sensorIndex = sIdx;
                msg.weight = actualWeight;
                msg.preLiftWeight = lastStableWeight[sIdx];
                msg.delta = inPlaceDelta;
                strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                msg.event[sizeof(msg.event) - 1] = '\0';
                strncpy(msg.action, "consumption", sizeof(msg.action) - 1);
                msg.action[sizeof(msg.action) - 1] = '\0';
                msg.isTare = false;
                msg.isBootSync = false;
                time_t now; time(&now); msg.timestamp = now;
                msg.seq = nextSeq();

                xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));

                lastConsumedWeights[sIdx] = inPlaceDelta;
                oledLastConsumedWeight = inPlaceDelta;
                lastStableWeight[sIdx] = actualWeight;
                lastReportedWeight[sIdx] = actualWeight;
                lastReportedTime[sIdx] = millis();
                lastActivityTime = millis();
                Serial.printf("[SensorManager] Scale %d IN-PLACE CONSUMPTION: -%.1fg\n", sIdx, inPlaceDelta);

                queueConsumption(sIdx, materialNames[sIdx], inPlaceDelta, actualWeight);
                awaitingConsumptionConfirm[sIdx] = true;
                consumptionConfirmTimestamp[sIdx] = millis();
                stableTimestamp[sIdx] = millis();
              } else if (inPlaceDelta <= -2.0f && abs(inPlaceDelta) < MAX_REASONABLE_DELTA && actualWeight >= CONTAINER_MIN_WEIGHT) {
                // In-Place Refill Event (e.g., pouring material directly into resting container)
                UpdateMessage msg;
                msg.sensorIndex = sIdx;
                msg.weight = actualWeight;
                msg.preLiftWeight = lastStableWeight[sIdx];
                msg.delta = -inPlaceDelta;
                strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                msg.event[sizeof(msg.event) - 1] = '\0';
                strncpy(msg.action, "refill", sizeof(msg.action) - 1);
                msg.action[sizeof(msg.action) - 1] = '\0';
                msg.isTare = false;
                msg.isBootSync = false;
                time_t now; time(&now); msg.timestamp = now;
                msg.seq = nextSeq();

                xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));

                lastStableWeight[sIdx] = actualWeight;
                lastReportedWeight[sIdx] = actualWeight;
                lastReportedTime[sIdx] = millis();
                lastActivityTime = millis();
                Serial.printf("[SensorManager] Scale %d IN-PLACE REFILL: +%.1fg (preview suppressed per spec)\n", sIdx, -inPlaceDelta);
                stableTimestamp[sIdx] = millis();
              } else if (abs(inPlaceDelta) < 1.0f) {
                // Auto-zero tracking slowly slews ambient micro-drift (< 1.0g) into baseline
                if (millis() - lastCreepCheck[sIdx] >= 3000) {
                  lastCreepCheck[sIdx] = millis();
                  lastStableWeight[sIdx] = actualWeight;
                }
              }
            } else if (!stableNow) {
              stableTimestamp[sIdx] = millis(); // Weight is shifting
            }
          }
          break;

        case STATE_REMOVED:
          if (actualWeight >= CONTAINER_MIN_WEIGHT) {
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
            if (lastStableWeight[sIdx] >= CONTAINER_MIN_WEIGHT) {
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
              if (containerWasLifted[sIdx] && preLiftWeight[sIdx] >= CONTAINER_MIN_WEIGHT && actualWeight >= CONTAINER_MIN_WEIGHT) {
                float netDelta = preLiftWeight[sIdx] - actualWeight;

                if (netDelta >= 1.0f && netDelta < MAX_REASONABLE_DELTA) {
                  // Genuine Lift-Cycle Consumption Event!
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
                  
                  xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));
                  
                  lastConsumedWeights[sIdx] = netDelta;
                  oledLastConsumedWeight = netDelta;
                  currentWeight[sIdx] = actualWeight;
                  lastStableWeight[sIdx] = actualWeight;
                  lastReportedWeight[sIdx] = actualWeight;
                  lastReportedTime[sIdx] = millis();
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d LIFT-CONSUMPTION: -%.1fg (pre: %.1fg -> post: %.1fg)\n",
                                sIdx, netDelta, preLiftWeight[sIdx], actualWeight);

                  // Trigger 3s consumption preview screen
                  queueConsumption(sIdx, materialNames[sIdx], netDelta, actualWeight);

                  awaitingConsumptionConfirm[sIdx] = true;
                  consumptionConfirmTimestamp[sIdx] = millis();
                } else if (netDelta <= -2.0f && abs(netDelta) < MAX_REASONABLE_DELTA) {
                  // Genuine Lift-Cycle Refill Event!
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
                  
                  xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));

                  currentWeight[sIdx] = actualWeight;
                  lastStableWeight[sIdx] = actualWeight;
                  lastReportedWeight[sIdx] = actualWeight;
                  lastReportedTime[sIdx] = millis();
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d LIFT-REFILL: +%.1fg (preview suppressed per spec)\n",
                                sIdx, -netDelta);
                  // Per user request, refill does NOT trigger preview screen on firmware display!
                } else {
                  // Container was lifted and returned without net consumption/refill (delta < 1.0g)
                  lastStableWeight[sIdx] = actualWeight;
                  lastReportedWeight[sIdx] = actualWeight;
                  lastReportedTime[sIdx] = millis();

                  // Send live weight update so cloud knows container is returned
                  UpdateMessage liveMsg;
                  liveMsg.sensorIndex = sIdx;
                  liveMsg.weight = actualWeight;
                  liveMsg.preLiftWeight = preLiftWeight[sIdx];
                  liveMsg.delta = 0.0f;
                  strncpy(liveMsg.event, "live_weight", sizeof(liveMsg.event) - 1);
                  liveMsg.event[sizeof(liveMsg.event) - 1] = '\0';
                  liveMsg.action[0] = '\0';
                  liveMsg.isTare = false;
                  liveMsg.isBootSync = false;
                  time_t now; time(&now); liveMsg.timestamp = now;
                  liveMsg.seq = nextSeq();
                  xQueueSend(eventQueue, &liveMsg, 0);

                  Serial.printf("[SensorManager] Scale %d returned without change (delta: %.1fg).\n",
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

      // ── Continuous Live Weight Telemetry Stream to Mobile App ──
      // Runs across all states: throttled to 1Hz on change >= 0.5g, with 15s stationary heartbeat
      bool weightChanged = (abs(actualWeight - lastReportedWeight[sIdx]) >= 0.5f);
      bool timeElapsed = (millis() - lastReportedTime[sIdx] >= 1000);
      bool heartbeat = (millis() - lastReportedTime[sIdx] >= 15000);

      if ((weightChanged && timeElapsed) || heartbeat) {
        lastReportedWeight[sIdx] = actualWeight;
        lastReportedTime[sIdx] = millis();

        UpdateMessage liveMsg;
        liveMsg.sensorIndex = sIdx;
        liveMsg.weight = actualWeight;
        liveMsg.preLiftWeight = lastStableWeight[sIdx];
        liveMsg.delta = 0.0f;
        strncpy(liveMsg.event, "live_weight", sizeof(liveMsg.event) - 1);
        liveMsg.event[sizeof(liveMsg.event) - 1] = '\0';
        liveMsg.action[0] = '\0';
        liveMsg.isTare = false;
        liveMsg.isBootSync = false;
        time_t now; time(&now); liveMsg.timestamp = now;
        liveMsg.seq = nextSeq();
        xQueueSend(eventQueue, &liveMsg, 0);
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
      Serial.println("[SensorManager] Jar lifted with active limit alert; sounded buzzer.");
    }
  }
}
