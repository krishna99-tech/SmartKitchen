
#include "SensorManager.h"
#include "State.h"
#include "Config.h"
#include "StorageManager.h"

enum ScaleState {
    STATE_IDLE,
    STATE_REMOVED,
    STATE_UNSTABLE,
    STATE_WAIT_STABLE
};

void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(250); 
  const unsigned long DEBOUNCE_TIME = 3000; 

  ScaleState currentState = STATE_IDLE;
  unsigned long stableTimestamp = 0;
  unsigned long idleStartTime = millis();
  
  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared = isTared;
    xSemaphoreGive(stateMutex);

    if (!paired || !tared) continue;

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    
    static float rawBuffer[3] = {0, 0, 0};
    static int rawIdx = 0;

    float raw_reading = scale.get_units(1); 

    // Median filter
    rawBuffer[rawIdx] = raw_reading;
    rawIdx = (rawIdx + 1) % 3;

    float r1 = rawBuffer[0];
    float r2 = rawBuffer[1];
    float r3 = rawBuffer[2];
    
    float raw;
    if ((r1 >= r2 && r1 <= r3) || (r1 >= r3 && r1 <= r2)) {
        raw = r1;
    } else if ((r2 >= r1 && r2 <= r3) || (r2 >= r3 && r2 <= r1)) {
        raw = r2;
    } else {
        raw = r3;
    }

    weightHistory[historyIndex] = raw;
    historyIndex = (historyIndex + 1) % STABILITY_SAMPLES;

    float sum = 0; int count = 0;
    float minVal = 9999.0, maxVal = -9999.0;
    for (int i = 0; i < STABILITY_SAMPLES; i++) {
      sum += weightHistory[i]; count++; 
      if (weightHistory[i] < minVal) minVal = weightHistory[i];
      if (weightHistory[i] > maxVal) maxVal = weightHistory[i];
    }
    float rawAvg = (count > 0) ? (sum / count) : raw;

    const float HYSTERESIS = 1.5;
    if (abs(rawAvg - currentWeight) > HYSTERESIS) {
      currentWeight = rawAvg;
    }

    bool stableNow = (count > 0) && ((maxVal - minVal) < STABILITY_THRESHOLD);
    float actualWeight = currentWeight;

    if (!stableNow) {
      lastActivityTime = millis();
    }
    scaleIsStable = stableNow;

    // ────────────────────────────────────────────────────────────────────────
    // EXPLICIT STATE MACHINE
    // ────────────────────────────────────────────────────────────────────────
    switch (currentState) {
      case STATE_IDLE:
        if (actualWeight < MIN_WEIGHT_THRESHOLD) {
          currentState = STATE_REMOVED;
        } else if (!stableNow) {
          currentState = STATE_UNSTABLE;
        } else {
          // Creep Compensation (Auto-Zero Tracking)
          if (millis() - idleStartTime > 60000) {
              float totalDelta = lastStableWeight - actualWeight;
              if (abs(totalDelta) > 0.0 && abs(totalDelta) < MAX_REASONABLE_DELTA && actualWeight >= MIN_WEIGHT_THRESHOLD) {
                  lastStableWeight = actualWeight;
              }
              idleStartTime = millis();
          }
        }
        break;

      case STATE_REMOVED:
        if (actualWeight >= MIN_WEIGHT_THRESHOLD) {
          currentState = STATE_WAIT_STABLE;
          stableTimestamp = millis(); // Start debounce timer
        }
        break;

      case STATE_UNSTABLE:
        idleStartTime = millis(); // Reset idle timer since it moved
        if (actualWeight < MIN_WEIGHT_THRESHOLD) {
          currentState = STATE_REMOVED;
        } else if (stableNow) {
          currentState = STATE_WAIT_STABLE;
          stableTimestamp = millis(); // Start debounce timer
        }
        break;

      case STATE_WAIT_STABLE:
        if (actualWeight < MIN_WEIGHT_THRESHOLD) {
          currentState = STATE_REMOVED;
        } else if (!stableNow) {
          currentState = STATE_UNSTABLE;
        } else {
          // It is stable. Wait for Debounce Time.
          if (millis() - stableTimestamp > DEBOUNCE_TIME) {
            float totalDelta = lastStableWeight - actualWeight;
            
            if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
                UpdateMessage msg;
                msg.sensorIndex = 0;
                msg.weight = actualWeight;
                time_t now; time(&now); msg.timestamp = now;
                msg.isTare = false; msg.isBootSync = false;
                
                lastStableWeight = actualWeight;
                msg.seq = nextSeq(); 
                xQueueSend(eventQueue, &msg, portMAX_DELAY);
            } else {
                // Was bumped but returned to same weight, just update baseline
                lastStableWeight = actualWeight;
            }
            
            currentState = STATE_IDLE; // Processed, return to idle
            idleStartTime = millis();
          }
        }
        break;
    }

    xSemaphoreGive(stateMutex);
  }
}
