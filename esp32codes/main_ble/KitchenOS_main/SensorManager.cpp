
#include "SensorManager.h"
#include "State.h"
#include "Config.h"
#include "StorageManager.h"

void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(250); 

  unsigned long stableTimestamp = 0;
  bool eventSentForCurrentStability = false;
  const unsigned long DEBOUNCE_TIME = 3000; 
  
  float weightBeforeUnstable = 0.0;

  // freefallDetected: set to true the moment a sudden >50g jump is seen on
  // the RAW reading (BEFORE any median/rolling filter).  While true, we
  // skip the freefall check so it does not re-trigger every 250 ms (since
  // lastStableWeight hasn't been updated yet).  Cleared when the scale
  // transitions back to stable and the event logic resets the cycle.
  static bool freefallDetected = false;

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

    // ── Freefall / container-removal detector ─────────────────────────────
    // Check RAW reading BEFORE the median filter.
    // Without the flag: abs(350 - (-2)) = 352 > 50 fires every 250 ms forever
    // and the refill/consumption event never gets a chance to publish.
    if (!freefallDetected && abs(raw_reading - lastStableWeight) > 30.0) {
      // Flush both the 3-sample median buffer and the 8-sample history so
      // no stale readings can blend toward a false intermediate weight.
      for (int i = 0; i < 3; i++) rawBuffer[i] = raw_reading;
      rawIdx = 0;
      for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[i] = raw_reading;
      historyIndex = 0;
      freefallDetected = true;
      scaleIsStable = false;
      currentWeight = raw_reading;
      xSemaphoreGive(stateMutex);
      continue; // Skip all event logic this cycle
    }
    // ─────────────────────────────────────────────────────────────────────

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

    if (!stableNow) {
      lastActivityTime = millis();
    }

    if (stableNow && !scaleIsStable) {
      stableTimestamp = millis();
      eventSentForCurrentStability = false;
    } else if (!stableNow && scaleIsStable) {
      weightBeforeUnstable = currentWeight;
    }

    if (stableNow && scaleIsStable && (millis() - stableTimestamp > 60000)) { 
      float actualWeight = currentWeight;
      float totalDelta = lastStableWeight - actualWeight;
      
      // Auto-Zero Tracking (Creep Compensation)
      // Do not auto-zero if the container is removed (actualWeight < -MIN_WEIGHT_THRESHOLD)
      if (abs(totalDelta) > 0.0 && abs(totalDelta) < MAX_REASONABLE_DELTA && actualWeight >= -MIN_WEIGHT_THRESHOLD) {
          lastStableWeight = actualWeight;
      }
      stableTimestamp = millis();
    }

    // Active Interaction Publishing (runs when scale goes from UNSTABLE back to STABLE)
    if (stableNow && !eventSentForCurrentStability && (millis() - stableTimestamp > DEBOUNCE_TIME)) {
      eventSentForCurrentStability = true;
      freefallDetected = false; // Clear freefall state now that lastStableWeight is being updated
      
      float actualWeight = currentWeight;
      
      // If the container is removed, actualWeight drops negative by the tare weight.
      // We ignore these readings so we don't publish false consumptions/refills,
      // and we don't update lastStableWeight so the delta is correct when returned.
      if (actualWeight < -MIN_WEIGHT_THRESHOLD) {
          // Do nothing. Container is off the scale.
      } else {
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
              lastStableWeight = actualWeight;
          }
      }
    }
    scaleIsStable = stableNow;
    xSemaphoreGive(stateMutex);
  }
}

