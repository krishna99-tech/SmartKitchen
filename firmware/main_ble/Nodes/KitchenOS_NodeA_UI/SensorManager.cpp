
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
  for (int i = 0; i < NUM_SCALES; i++) {
      currentState[i] = STATE_IDLE;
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

    if (!paired) continue;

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

    // Round-Robin active scanning: strictly process paired & enabled scale channels
    for (int sIdx = 0; sIdx < enabledScales; sIdx++) {
      if (calibrating[sIdx]) continue;
      if (!tared[sIdx]) continue;

      float raw = raw_readings[sIdx];

      // Multi-tier adaptive EMA filter:
      // - Big step change (delta >= 8g): instant response (alpha = 0.85)
      // - Medium change (2.5g <= delta < 8g): responsive ingredient tracking (alpha = 0.35)
      // - Small fluctuations (delta < 2.5g): strong noise & drift suppression (alpha = 0.08)
      float deltaRaw = abs(raw - currentWeight[sIdx]);
      float alpha;
      if (deltaRaw >= 8.0f) {
        alpha = 0.85f;
      } else if (deltaRaw >= 2.5f) {
        alpha = 0.35f;
      } else {
        alpha = 0.08f;
      }
      currentWeight[sIdx] = (alpha * raw) + ((1.0f - alpha) * currentWeight[sIdx]);

      // Zero-Deadband Snapping: snap any idle reading within ±ZERO_DEADBAND (2.0g) to clean 0.0g
      float actualWeight = currentWeight[sIdx];
      if (abs(actualWeight) <= ZERO_DEADBAND) {
        actualWeight = 0.0f;
        currentWeight[sIdx] = 0.0f;
      }

      // Stability buffer evaluation (fast 4-sample window)
      weightHistory[sIdx][historyIndex[sIdx]] = actualWeight;
      historyIndex[sIdx] = (historyIndex[sIdx] + 1) % STABILITY_SAMPLES;

      float minVal = 9999.0f, maxVal = -9999.0f;
      for (int i = 0; i < STABILITY_SAMPLES; i++) {
        if (weightHistory[sIdx][i] < minVal) minVal = weightHistory[sIdx][i];
        if (weightHistory[sIdx][i] > maxVal) maxVal = weightHistory[sIdx][i];
      }
      bool stableNow = (maxVal - minVal) < STABILITY_THRESHOLD;
      scaleIsStable[sIdx] = stableNow;

      if (currentState[sIdx] != STATE_REMOVED && actualWeight < MIN_WEIGHT_THRESHOLD) {
        lastActivityTime = millis();
        if (!displayOn) {
          displayOn = true;
          forceRedraw = true;
        }
        if (hasSensorAlert[sIdx]) {
          if (strlen(sensorAlertMessage[sIdx]) > 0) {
            strncpy(cloudAlertMessage, sensorAlertMessage[sIdx], sizeof(cloudAlertMessage) - 1);
            cloudAlertMessage[sizeof(cloudAlertMessage) - 1] = '\0';
          } else {
            snprintf(cloudAlertMessage, sizeof(cloudAlertMessage), "Limit Exceeded: %s", materialNames[sIdx]);
          }
          strcpy(cloudAlertTitle, "LIMIT EXCEEDED");
          triggerAlert = true;
        }
      }

      // ────────────────────────────────────────────────────────────────────────
      // FAST LOW-LATENCY STATE MACHINE
      // ────────────────────────────────────────────────────────────────────────
      switch (currentState[sIdx]) {
        case STATE_IDLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            // Container lifted/removed! Transition to REMOVED and begin removal debounce
            currentState[sIdx] = STATE_REMOVED;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else if (!stableNow) {
            currentState[sIdx] = STATE_UNSTABLE;
          } else if (abs(actualWeight - lastStableWeight[sIdx]) >= MIN_EVENT_DELTA) {
            // Significant weight change while container is on scale
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else {
            // Continuous Creep Compensation within drift bounds (< 0.5g)
            if (millis() - lastCreepCheck[sIdx] >= 5000) {
              lastCreepCheck[sIdx] = millis();
              float driftDelta = actualWeight - lastStableWeight[sIdx];
              if (abs(driftDelta) > 0.05f && abs(driftDelta) < 0.5f) {
                if (driftDelta > 0.0f) {
                  lastStableWeight[sIdx] += min(driftDelta, 0.05f);
                } else {
                  lastStableWeight[sIdx] += max(driftDelta, -0.05f);
                }
              }
            }

            // Periodic baseline synchronization
            if (millis() - idleStartTime[sIdx] > 60000) {
              lastStableWeight[sIdx] = actualWeight;
              idleStartTime[sIdx] = millis();
            }
          }
          break;

        case STATE_REMOVED:
          if (actualWeight >= MIN_WEIGHT_THRESHOLD) {
            // Container returned or replaced
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else if (stableNow) {
            // Scale is empty and stable near zero
            if (lastStableWeight[sIdx] >= MIN_WEIGHT_THRESHOLD) {
              // Rapid removal debounce (400ms): dispatch 0.0g event immediately
              if (millis() - stableTimestamp[sIdx] > REMOVAL_DEBOUNCE_TIME) {
                UpdateMessage msg;
                msg.sensorIndex = sIdx;
                msg.weight = 0.0f;
                time_t now; time(&now); msg.timestamp = now;
                msg.isTare = false; msg.isBootSync = false;
                msg.seq = nextSeq();
                xQueueSend(eventQueue, &msg, portMAX_DELAY);

                lastStableWeight[sIdx] = 0.0f;
                lastActivityTime = millis();
                Serial.printf("[SensorManager] Scale %d container REMOVED -> 0.0g queued to Node B\n", sIdx);

                currentState[sIdx] = STATE_IDLE;
                idleStartTime[sIdx] = millis();
              }
            } else {
              currentState[sIdx] = STATE_IDLE;
              idleStartTime[sIdx] = millis();
            }
          }
          break;

        case STATE_UNSTABLE:
          lastCreepCheck[sIdx] = millis();
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_REMOVED;
            stableTimestamp[sIdx] = millis();
          } else if (stableNow) {
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis();
          }
          break;

        case STATE_WAIT_STABLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_REMOVED;
            stableTimestamp[sIdx] = millis();
          } else if (!stableNow) {
            currentState[sIdx] = STATE_UNSTABLE;
          } else {
            // Settle for fast debounce window (600ms)
            if (millis() - stableTimestamp[sIdx] > DEBOUNCE_TIME) {
              float totalDelta = lastStableWeight[sIdx] - actualWeight;
              
              if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
                  UpdateMessage msg;
                  msg.sensorIndex = sIdx;
                  msg.weight = actualWeight;
                  time_t now; time(&now); msg.timestamp = now;
                  msg.isTare = false; msg.isBootSync = false;
                  
                  lastStableWeight[sIdx] = actualWeight;
                  msg.seq = nextSeq(); 
                  xQueueSend(eventQueue, &msg, portMAX_DELAY);

                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d weight update queued: %.1fg (delta: %.1fg, present: %d)\n",
                                sIdx, actualWeight, totalDelta, (int)isHumanPresent);

                  if (totalDelta > 0.0f) {
                    awaitingConsumptionConfirm[sIdx] = true;
                    consumptionConfirmTimestamp[sIdx] = millis();
                  } else {
                    awaitingConsumptionConfirm[sIdx] = false;
                  }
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
      queueAlert("LIMIT EXCEEDED", cloudAlertMessage, 8000, true);
    }
  }
}
