#include "SensorManager.h"
#include "State.h"
#include "Config.h"
#include "StorageManager.h"

void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(250); 

  unsigned long stableTimestamp = 0;
  bool eventSentForCurrentStability = false;
  const unsigned long DEBOUNCE_TIME = 1000; 
  
  float weightBeforeUnstable = 0.0;

  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared = isTared;
    xSemaphoreGive(stateMutex);

    if (!paired || !tared) continue;

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    float raw = scale.get_units(1); 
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
      // Scale actively fluctuating
      lastActivityTime = millis();
    }

    if (stableNow && !scaleIsStable) {
      stableTimestamp = millis();
      eventSentForCurrentStability = false;
    } else if (!stableNow && scaleIsStable) {
      weightBeforeUnstable = currentWeight;
    }

    if (stableNow && scaleIsStable && (millis() - stableTimestamp > 60000)) { 
      if (currentWeight >= MIN_WEIGHT_THRESHOLD) {
        float actualWeight = currentWeight < 0 ? 0 : currentWeight;
        float totalDelta = lastStableWeight - actualWeight;
        if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
          UpdateMessage msg;
          msg.sensorIndex = 0;
          msg.weight = actualWeight;
          time_t now;
          time(&now);
          msg.timestamp = now;
          msg.isTare = false;
          msg.isBootSync = true; 
          
          lastStableWeight = actualWeight;
          msg.seq = nextSeq();
          xQueueSend(eventQueue, &msg, portMAX_DELAY);
        }
      }
      stableTimestamp = millis(); 
    }

    if (stableNow && !eventSentForCurrentStability && (millis() - stableTimestamp > DEBOUNCE_TIME)) {
      eventSentForCurrentStability = true;
      
      if (currentWeight < MIN_WEIGHT_THRESHOLD) {
        // Container removed. Do nothing.
      } else {
        float actualWeight = currentWeight < 0 ? 0 : currentWeight;
        float totalDelta = lastStableWeight - actualWeight;
        float bumpDelta = weightBeforeUnstable - actualWeight;
        
        if (abs(bumpDelta) < MIN_EVENT_DELTA) {
          if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
            UpdateMessage msg;
            msg.sensorIndex = 0;
            msg.weight = actualWeight;
            time_t now;
            time(&now);
            msg.timestamp = now;
            msg.isTare = false;
            msg.isBootSync = true; 
            
            lastStableWeight = actualWeight;
            msg.seq = nextSeq(); 
            xQueueSend(eventQueue, &msg, portMAX_DELAY);
          } else {
            lastStableWeight = actualWeight; 
          }
        } else if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
          UpdateMessage msg;
          msg.sensorIndex = 0;
          msg.weight = actualWeight;
          time_t now;
          time(&now);
          msg.timestamp = now;
          msg.isTare = false;
          msg.isBootSync = false;
          
          lastStableWeight = actualWeight;
          msg.seq = nextSeq(); 
          xQueueSend(eventQueue, &msg, portMAX_DELAY);
        }
      }
    }
    scaleIsStable = stableNow;
    xSemaphoreGive(stateMutex);
  }
}
