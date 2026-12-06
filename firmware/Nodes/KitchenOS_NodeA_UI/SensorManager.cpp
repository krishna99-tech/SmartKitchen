#include "SensorManager.h"
#include "State.h"
#include "Config.h"
#include "StorageManager.h"
#include "DisplayManager.h"

enum ScaleState {
    STATE_IDLE,
    STATE_REMOVED,
    STATE_WAIT_STABLE
};

static ScaleState currentState[NUM_SCALES];
static unsigned long stableTimestamp[NUM_SCALES];
static unsigned long lastCreepCheck[NUM_SCALES];
static unsigned long lastReportedTime[NUM_SCALES];
static float lastReportedWeight[NUM_SCALES];
static bool firstSample[NUM_SCALES];
static bool removalLogged[NUM_SCALES];
static float preLiftWeight[NUM_SCALES] = {0};
static bool containerWasLifted[NUM_SCALES] = {false};
static float emaWeight[NUM_SCALES] = {0};
static bool emaInitialized[NUM_SCALES] = {false};
static int historyFillCount[NUM_SCALES] = {0};
static bool bootSyncSent[NUM_SCALES] = {false};

void resetSensorState(int sIdx) {
  if (sIdx >= 0 && sIdx < NUM_SCALES) {
    firstSample[sIdx] = true;
    historyFillCount[sIdx] = 0;
    currentState[sIdx] = STATE_IDLE;
    containerWasLifted[sIdx] = false;
    preLiftWeight[sIdx] = 0.0f;
    lastReportedWeight[sIdx] = -999.0f;
    lastReportedTime[sIdx] = 0;
    stableTimestamp[sIdx] = millis();
    lastCreepCheck[sIdx] = millis();
    removalLogged[sIdx] = false;
    emaInitialized[sIdx] = false;
    emaWeight[sIdx] = 0.0f;
  }
}

void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(100); // 10Hz sampling cadence

  for (int i = 0; i < NUM_SCALES; i++) {
      currentState[i] = STATE_IDLE;
      firstSample[i] = true;
      removalLogged[i] = false;
      stableTimestamp[i] = 0;
      lastCreepCheck[i] = millis();
      lastReportedTime[i] = 0;
      lastReportedWeight[i] = -999.0f;
  }
  
  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    int enabledScales = activeScaleCount;
    bool calibrating[NUM_SCALES];
    for (int i = 0; i < NUM_SCALES; i++) {
      calibrating[i] = calibrationActive[i];
    }
    xSemaphoreGive(stateMutex);

    if (!paired || enabledScales <= 0) {
      // Pause scale tracking while device is unpaired
      continue;
    }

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
      if (!isTared[sIdx] || !isCalibrated[sIdx]) {
        // Uncalibrated or untared scale: keep local weight at 0.0 and do not track inventory
        currentWeight[sIdx] = 0.0f;
        continue;
      }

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
      float rawMedian = sorted[rawCount[sIdx] / 2];

      // 2. Adaptive Exponential Moving Average (EMA) Filter
      if (!emaInitialized[sIdx]) {
        emaWeight[sIdx] = rawMedian;
        emaInitialized[sIdx] = true;
      } else {
        float diff = abs(rawMedian - emaWeight[sIdx]);
        float alpha;
        if (diff > 8.0f) {
          alpha = 0.70f;  // Rapid physical addition/removal: quick tracking
        } else if (diff > 2.0f) {
          alpha = 0.35f;  // Moderate change: responsive settle
        } else {
          alpha = 0.12f;  // Stationary resting (micro-noise < 2g): strong damping eliminates flicker
        }
        emaWeight[sIdx] = alpha * rawMedian + (1.0f - alpha) * emaWeight[sIdx];
      }

      float actualWeight = emaWeight[sIdx];

      // 3. Zero-Deadband Snapping: snap any empty resting reading within ±ZERO_DEADBAND (2.0g) to clean 0.0g
      if (abs(actualWeight) <= ZERO_DEADBAND) {
        actualWeight = 0.0f;
        emaWeight[sIdx] = 0.0f;
      }

      // 4. Stability buffer evaluation over STABILITY_SAMPLES (8 samples = 800ms)
      weightHistory[sIdx][historyIndex[sIdx]] = actualWeight;
      historyIndex[sIdx] = (historyIndex[sIdx] + 1) % STABILITY_SAMPLES;

      float minVal = 9999.0f, maxVal = -9999.0f;
      float sumHistory = 0.0f;
      for (int i = 0; i < STABILITY_SAMPLES; i++) {
        if (weightHistory[sIdx][i] < minVal) minVal = weightHistory[sIdx][i];
        if (weightHistory[sIdx][i] > maxVal) maxVal = weightHistory[sIdx][i];
        sumHistory += weightHistory[sIdx][i];
      }
      bool stableNow = (maxVal - minVal) < STABILITY_THRESHOLD;
      scaleIsStable[sIdx] = stableNow;

      // When scale has settled and is stable, use the stable mean to lock the display reading
      if (stableNow) {
        actualWeight = sumHistory / STABILITY_SAMPLES;
        if (abs(actualWeight) <= ZERO_DEADBAND) actualWeight = 0.0f;
      }
      currentWeight[sIdx] = actualWeight;

      // 4. Initial state sync: wait for stability buffer to fill (800ms) & settle before locking baseline
      if (firstSample[sIdx]) {
        historyFillCount[sIdx]++;
        if (historyFillCount[sIdx] < STABILITY_SAMPLES || (!stableNow && historyFillCount[sIdx] < 25)) {
          continue; // Wait for HX711 & filters to settle on power boot / tare
        }
        firstSample[sIdx] = false;
        currentState[sIdx] = STATE_IDLE;
        containerWasLifted[sIdx] = false;
        stableTimestamp[sIdx] = millis();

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

        if (!bootSyncSent[sIdx]) {
          bootSyncSent[sIdx] = true;
          UpdateMessage syncMsg;
          syncMsg.sensorIndex = sIdx;
          syncMsg.weight = actualWeight;
          syncMsg.preLiftWeight = actualWeight;
          syncMsg.delta = 0.0f;
          strncpy(syncMsg.event, "boot_sync", sizeof(syncMsg.event) - 1);
          syncMsg.event[sizeof(syncMsg.event) - 1] = '\0';
          syncMsg.action[0] = '\0';
          time_t now; time(&now);
          syncMsg.timestamp = now;
          syncMsg.isTare = false;
          syncMsg.isBootSync = true;
          syncMsg.seq = nextSeq();
          xQueueSend(eventQueue, &syncMsg, 0);
          Serial.printf("[SensorManager] Scale %d settled boot_sync baseline: %.1fg\n", sIdx, actualWeight);
        }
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
            // First fill after tare (container is already tared to 0.0g): log as refill once settled
            if (stableNow && (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME)) {
              float refillDelta = actualWeight - lastStableWeight[sIdx];
              UpdateMessage msg;
              msg.sensorIndex = sIdx;
              msg.weight = actualWeight;
              msg.preLiftWeight = lastStableWeight[sIdx];
              msg.delta = (refillDelta > 0.0f) ? refillDelta : actualWeight;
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
              preLiftWeight[sIdx] = actualWeight;
              containerWasLifted[sIdx] = false;
              lastReportedWeight[sIdx] = actualWeight;
              lastReportedTime[sIdx] = millis();
              lastActivityTime = millis();
              stableTimestamp[sIdx] = millis();
              Serial.printf("[SensorManager] Scale %d INITIAL REFILL: delta=%.1fg (total=%.1fg). Reported to Cloud Brain.\n",
                            sIdx, msg.delta, actualWeight);
            } else if (!stableNow) {
              stableTimestamp[sIdx] = millis();
            }
          } else {
            // Container is resting on the platform.
            // Check for in-place shift (scooping or pouring) without hardcoded min-weight threshold.
            // Physical shift facts are reported to the Cloud Brain; Cloud Brain enforces min consumption limits.
            float inPlaceDelta = lastStableWeight[sIdx] - actualWeight;

            float minThresh = (minConsumptionThresholds[sIdx] > 0.0f) ? minConsumptionThresholds[sIdx] : 1.5f;
            if (stableNow && (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME)) {
              if (abs(inPlaceDelta) >= minThresh && abs(inPlaceDelta) < MAX_REASONABLE_DELTA && lastStableWeight[sIdx] >= CONTAINER_MIN_WEIGHT) {
                // In-Place Weight Shift Event
                UpdateMessage msg;
                msg.sensorIndex = sIdx;
                msg.weight = actualWeight;
                msg.preLiftWeight = lastStableWeight[sIdx];
                msg.delta = abs(inPlaceDelta);
                strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                msg.event[sizeof(msg.event) - 1] = '\0';
                strncpy(msg.action, (inPlaceDelta > 0) ? "consumption" : "refill", sizeof(msg.action) - 1);
                msg.action[sizeof(msg.action) - 1] = '\0';
                msg.isTare = false;
                msg.isBootSync = false;
                time_t now; time(&now); msg.timestamp = now;
                msg.seq = nextSeq();

                xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));

                if (inPlaceDelta > 0) {
                  lastConsumedWeights[sIdx] = inPlaceDelta;
                  oledLastConsumedWeight = inPlaceDelta;
                  awaitingConsumptionConfirm[sIdx] = true;
                  consumptionConfirmTimestamp[sIdx] = millis();
                  if (!displayOn) {
                    displayOn = true;
                    forceRedraw = true;
                  }
                  queueConsumption(sIdx, materialNames[sIdx], inPlaceDelta, actualWeight);
                }
                lastStableWeight[sIdx] = actualWeight;
                lastReportedWeight[sIdx] = actualWeight;
                lastReportedTime[sIdx] = millis();
                lastActivityTime = millis();
                Serial.printf("[SensorManager] Scale %d IN-PLACE SHIFT: delta=%.1fg. Reported to Cloud Brain.\n", sIdx, inPlaceDelta);
                stableTimestamp[sIdx] = millis();
              } else if (abs(inPlaceDelta) < minThresh) {
                // Auto-zero tracking slowly slews ambient micro-drift (< 0.2g) into baseline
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

                // Any measurable shift above sensor noise (>= 0.2g) is reported to the Cloud Brain.
                // The Cloud Brain alone applies business rules and minimum weight thresholds.
                if (abs(netDelta) >= 0.2f && abs(netDelta) < MAX_REASONABLE_DELTA) {
                  UpdateMessage msg;
                  msg.sensorIndex = sIdx;
                  msg.weight = actualWeight;
                  msg.preLiftWeight = preLiftWeight[sIdx];
                  msg.delta = abs(netDelta);
                  strncpy(msg.event, "lift_cycle", sizeof(msg.event) - 1);
                  msg.event[sizeof(msg.event) - 1] = '\0';
                  strncpy(msg.action, (netDelta > 0) ? "consumption" : "refill", sizeof(msg.action) - 1);
                  msg.action[sizeof(msg.action) - 1] = '\0';
                  msg.isTare = false;
                  msg.isBootSync = false;
                  time_t now; time(&now); msg.timestamp = now;
                  msg.seq = nextSeq();
                  
                  xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(50));
                  
                  float liftMinThresh = (minConsumptionThresholds[sIdx] > 0.0f) ? minConsumptionThresholds[sIdx] : 1.5f;
                  if (netDelta >= liftMinThresh) {
                    lastConsumedWeights[sIdx] = netDelta;
                    oledLastConsumedWeight = netDelta;
                    awaitingConsumptionConfirm[sIdx] = true;
                    consumptionConfirmTimestamp[sIdx] = millis();
                    if (!displayOn) {
                      displayOn = true;
                      forceRedraw = true;
                    }
                    queueConsumption(sIdx, materialNames[sIdx], netDelta, actualWeight);
                  }
                  currentWeight[sIdx] = actualWeight;
                  lastStableWeight[sIdx] = actualWeight;
                  lastReportedWeight[sIdx] = actualWeight;
                  lastReportedTime[sIdx] = millis();
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d LIFT-CYCLE: delta=%.1fg (pre: %.1fg -> post: %.1fg). Reported to Cloud Brain.\n",
                                sIdx, netDelta, preLiftWeight[sIdx], actualWeight);
                } else {
                  // Container was lifted and returned without net shift (< 0.2g)
                  lastStableWeight[sIdx] = actualWeight;
                  lastReportedWeight[sIdx] = actualWeight;
                  lastReportedTime[sIdx] = millis();
                }
                containerWasLifted[sIdx] = false;
              } else {
                lastStableWeight[sIdx] = actualWeight;
              }

              currentState[sIdx] = STATE_IDLE;
            }
          }
          break;
      }

      // ── Continuous Live Weight Telemetry Stream to Mobile App ──
      // Runs only when settled (stableNow) on real weight change (>= 2.0g, 1Hz) — avoids mid-lift bounce
      bool weightChanged = (abs(actualWeight - lastReportedWeight[sIdx]) >= 2.0f);
      bool timeElapsed = (millis() - lastReportedTime[sIdx] >= 1000);

      if (stableNow && weightChanged && timeElapsed) {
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
      queueAlert(alertTriggerTitle, alertTriggerMessage, 6000, false);
      if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
        Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
        xSemaphoreGive(commsMutex);
      } else {
        Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
      }
      Serial.println("[SensorManager] Jar lifted with active limit alert; queued display alert & sounded buzzer.");
    }
  }
}
