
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
  const TickType_t xFrequency = pdMS_TO_TICKS(250); 
  const unsigned long DEBOUNCE_TIME = 2500; // 2.5s debounce to allow 3.3V rail and scale to settle 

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

    for (int sIdx = 0; sIdx < NUM_SCALES; sIdx++) {
      if (sIdx >= enabledScales) continue;
      if (calibrating[sIdx]) continue;
      if (!tared[sIdx]) continue;

      static float rawBuffer[NUM_SCALES][5] = {};
      static int rawCount[NUM_SCALES] = {};
      static int rawIdx[NUM_SCALES] = {};

      // 5-point sliding window median filter to eliminate Wi-Fi RF & switching spikes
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

      weightHistory[sIdx][historyIndex[sIdx]] = raw;
      historyIndex[sIdx] = (historyIndex[sIdx] + 1) % STABILITY_SAMPLES;

      float sum = 0; int count = 0;
      float minVal = 9999.0, maxVal = -9999.0;
      for (int i = 0; i < STABILITY_SAMPLES; i++) {
        sum += weightHistory[sIdx][i]; count++; 
        if (weightHistory[sIdx][i] < minVal) minVal = weightHistory[sIdx][i];
        if (weightHistory[sIdx][i] > maxVal) maxVal = weightHistory[sIdx][i];
      }
      float rawAvg = (count > 0) ? (sum / count) : raw;

      const float HYSTERESIS = 0.5;
      if (abs(rawAvg - currentWeight[sIdx]) > HYSTERESIS) {
        currentWeight[sIdx] = rawAvg;
      }

      bool stableNow = (count > 0) && ((maxVal - minVal) < STABILITY_THRESHOLD);
      float actualWeight = currentWeight[sIdx];

      // NOTE: lastActivityTime is not reset on simple noise/instability, allowing TFT sleep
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
      // EXPLICIT STATE MACHINE
      // ────────────────────────────────────────────────────────────────────────
      switch (currentState[sIdx]) {
        case STATE_IDLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_REMOVED;
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else if (!stableNow) {
            currentState[sIdx] = STATE_UNSTABLE;
          } else if (abs(actualWeight - lastStableWeight[sIdx]) >= MIN_EVENT_DELTA) {
            // If the weight shifted smoothly by more than the event delta without triggering instability
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis();
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          } else {
            // Continuous Creep Compensation (Auto-Zero Tracking / Slew Rate Filter)
            // Evaluated every 5 seconds when scale is stable and within drift bounds (< MIN_EVENT_DELTA)
            if (millis() - lastCreepCheck[sIdx] >= 5000) {
              lastCreepCheck[sIdx] = millis();
              float driftDelta = actualWeight - lastStableWeight[sIdx];
              if (abs(driftDelta) > 0.05f && abs(driftDelta) < MIN_EVENT_DELTA) {
                // Slew baseline smoothly by at most 0.05g per 5s (~0.6g/min max drift absorption)
                if (driftDelta > 0.0f) {
                  lastStableWeight[sIdx] += min(driftDelta, 0.05f);
                } else {
                  lastStableWeight[sIdx] += max(driftDelta, -0.05f);
                }
              }
            }

            // Fallback: 60-second full synchronization
            if (millis() - idleStartTime[sIdx] > 60000) {
              lastStableWeight[sIdx] = actualWeight;
              idleStartTime[sIdx] = millis();
            }
          }
          break;

        case STATE_REMOVED:
          if (actualWeight >= MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis(); // Start debounce timer
            lastActivityTime = millis();
            if (!displayOn) {
              displayOn = true;
              forceRedraw = true;
            }
          }
          break;

        case STATE_UNSTABLE:
          lastCreepCheck[sIdx] = millis();
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_REMOVED;
          } else if (stableNow) {
            currentState[sIdx] = STATE_WAIT_STABLE;
            stableTimestamp[sIdx] = millis(); // Start debounce timer
          }
          break;

        case STATE_WAIT_STABLE:
          if (actualWeight < MIN_WEIGHT_THRESHOLD) {
            currentState[sIdx] = STATE_REMOVED;
          } else if (!stableNow) {
            currentState[sIdx] = STATE_UNSTABLE;
          } else {
            // It is stable. Wait for Debounce Time.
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

                  // Genuine human interaction resets inactivity timer
                  lastActivityTime = millis();
                  Serial.printf("[SensorManager] Scale %d weight update queued: %.1fg (delta: %.1fg, present: %d)\n",
                                sIdx, actualWeight, totalDelta, (int)isHumanPresent);

                  // All consumption calculations are 100% cloud-driven.
                  // If weight dropped (totalDelta > 0), mark scale as awaiting cloud calculation.
                  // The dedicated preview screen and card update will be triggered upon receiving
                  // the authoritative update_dashboard response from AWS Lambda.
                  if (totalDelta > 0.0f) {
                    awaitingConsumptionConfirm[sIdx] = true;
                    consumptionConfirmTimestamp[sIdx] = millis();
                  } else {
                    awaitingConsumptionConfirm[sIdx] = false;
                  }
              } else {
                  // Was bumped but returned to same weight, just update baseline
                  lastStableWeight[sIdx] = actualWeight;
              }
              
              currentState[sIdx] = STATE_IDLE; // Processed, return to idle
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
