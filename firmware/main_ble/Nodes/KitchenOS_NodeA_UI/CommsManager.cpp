#include "CommsManager.h"
#include "State.h"
#include "Config.h"
#include "SensorManager.h"
#include "DisplayManager.h"
#include <ArduinoJson.h>
#include "StorageManager.h"
#include "MultiHX711.h"

static void publishCalibrationStatus(const char* eventName, int scaleIdx, float factor = 0.0f) {
  StaticJsonDocument<512> doc;
  doc["type"] = "mqtt_publish";
  doc["topic"] = "data"; // Node B will format TOPIC_DATA with DEVICE_ID
  
  StaticJsonDocument<512> status;
  status["device"] = DEVICE_ID.c_str();
  status["event"] = eventName;
  status["sensorIndex"] = scaleIdx; // 0-based
  if (scaleIdx >= 0 && scaleIdx < NUM_SCALES && strlen(materialNames[scaleIdx]) > 0) {
    status["material"] = materialNames[scaleIdx];
  }
  if (factor > 0.0f) status["factor"] = factor;
  
  char payload[1024];
  serializeJson(status, payload);
  doc["payload"] = payload;
  
  String output;
  serializeJson(doc, output);
  if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
    Serial2.println(output);
    xSemaphoreGive(commsMutex);
  } else {
    Serial2.println(output);
  }
  Serial.println("[CommsA] Sent calibration status to Node B: " + output);
}

// Standardized parser to resolve 0-based sensorIndex (0..activeCount-1)
// Primary: JSON "sensorIndex"
// Secondary: Action string suffix with 0-based index (e.g., "tare_0", "calib_start_0", "calib_confirm_0_500.0")
// Fallback: Material name match
static int resolveScaleIndex(const JsonDocument& doc, const String& action, int activeCount) {
  // 1. Primary: JSON "sensorIndex"
  if (doc.containsKey("sensorIndex")) {
    int idx = doc["sensorIndex"].as<int>();
    if (idx >= 0 && idx < activeCount) return idx;
  }
  // 2. Action string parsing with 0-based index suffix
  int lastUnderscore = action.lastIndexOf('_');
  if (lastUnderscore >= 0) {
    // If format is calib_confirm_<sensorIndex>_<grams>, parse the index between the underscores
    const int calibConfirmPrefixLen = 14; // length of "calib_confirm_"
    if (action.startsWith("calib_confirm_")) {
      int secondUnderscore = action.indexOf('_', calibConfirmPrefixLen);
      if (secondUnderscore > calibConfirmPrefixLen) {
        int idx = action.substring(calibConfirmPrefixLen, secondUnderscore).toInt();
        if (idx >= 0 && idx < activeCount) return idx;
      }
    }
    int idx = action.substring(lastUnderscore + 1).toInt();
    if (idx >= 0 && idx < activeCount) return idx;
  }
  // 3. Fallback: match by material name
  if (doc.containsKey("material")) {
    String tgt = doc["material"].as<String>();
    for (int i = 0; i < activeCount; i++) {
      if (strlen(materialNames[i]) > 0 && tgt.equalsIgnoreCase(materialNames[i])) {
        return i;
      }
    }
  }
  return -1;
}

static float resolveKnownGrams(const JsonDocument& doc, const String& action) {
  if (doc.containsKey("knownGrams")) return doc["knownGrams"].as<float>();
  if (doc.containsKey("grams")) return doc["grams"].as<float>();
  if (doc.containsKey("mass")) return doc["mass"].as<float>();
  if (doc.containsKey("weight")) return doc["weight"].as<float>();
  int lastUnderscore = action.lastIndexOf('_');
  if (lastUnderscore >= 0) {
    return action.substring(lastUnderscore + 1).toFloat();
  }
  return 0.0f;
}

static void sendMqttStatus(const char* statusStr) {
  StaticJsonDocument<512> doc;
  doc["type"] = "mqtt_publish";
  doc["topic"] = "cmd"; // Node B will format TOPIC_COMMAND with DEVICE_ID
  
  StaticJsonDocument<512> status;
  status["status"] = statusStr;
  
  char payload[1024];
  serializeJson(status, payload);
  doc["payload"] = payload;
  
  String output;
  serializeJson(doc, output);
  if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
    Serial2.println(output);
    xSemaphoreGive(commsMutex);
  } else {
    Serial2.println(output);
  }
}

void TaskCommsA(void *pvParameters) {
  // Initialize Serial2 for Inter-ESP Comms
  // RX: 16, TX: 17
  Serial2.begin(115200, SERIAL_8N1, 16, 17);
  Serial.println("[CommsA] Serial2 started on pins 16(RX) & 17(TX)");

  // Wait a moment for Node B to be ready, then ask for our state
  vTaskDelay(pdMS_TO_TICKS(500));
  StaticJsonDocument<128> reqDoc;
  reqDoc["type"] = "request_sync";
  String reqOut;
  serializeJson(reqDoc, reqOut);
  Serial2.println(reqOut);
  Serial.println("[CommsA] Sent request_sync to Gateway");

  UpdateMessage msg;
  static char incomingBuffer[2048];
  size_t incomingIdx = 0;
  static bool overflowDrop = false;
  static unsigned long lastSyncRetryTime = 0;

  while (true) {
    // Retry request_sync every 2s until gateway responds and provides DEVICE_ID
    if (DEVICE_ID == "Syncing..." && (millis() - lastSyncRetryTime > 2000)) {
      lastSyncRetryTime = millis();
      StaticJsonDocument<128> retryDoc;
      retryDoc["type"] = "request_sync";
      String retryOut;
      serializeJson(retryDoc, retryOut);
      if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
        Serial2.println(retryOut);
        xSemaphoreGive(commsMutex);
      } else {
        Serial2.println(retryOut);
      }
      Serial.println("[CommsA] Retrying request_sync to Gateway...");
    }

    // 1. Check for incoming commands from Node B (Network/Buttons)
    while (Serial2.available()) {
      char c = Serial2.read();
      if (c == '\n') {
        if (overflowDrop) {
          overflowDrop = false;
          incomingIdx = 0;
          continue; // Safely discard the overflown line and reset for next packet
        }
        incomingBuffer[incomingIdx] = '\0';
        // Process complete JSON message
        StaticJsonDocument<2048> doc;
        DeserializationError error = deserializeJson(doc, incomingBuffer);
        incomingIdx = 0; // Reset buffer
        if (!error) {
          String cmd = doc["cmd"].as<String>();
          
          if (cmd == "set_id") {
            String newId = doc["id"].as<String>();
            xSemaphoreTake(stateMutex, portMAX_DELAY);
            bool idChanged = (DEVICE_ID != newId);
            DEVICE_ID = newId;
            if (currentUIState == UI_BOOT_LOADING) {
              strncpy(bootLoadingStatus, "Connecting to Cloud...", sizeof(bootLoadingStatus) - 1);
            }
            if (idChanged) {
              forceRedraw = true;
            }
            xSemaphoreGive(stateMutex);
            Serial.println("[CommsA] Synced DEVICE_ID from Gateway: " + DEVICE_ID);
          }
          else if (cmd == "factory_reset") {
            Serial.println("[CommsA] Factory Reset received from Gateway!");
            factoryReset();
            
            // Show Resetting Screen
            String msg = "RESETTING...";
            xSemaphoreTake(stateMutex, portMAX_DELAY);
            msg.toCharArray(cloudAlertMessage, 128);
            xSemaphoreGive(stateMutex);
            setUIState(UI_SYSTEM_ALERT, 10000);
            
            // Wait to allow display to render, then restart
            vTaskDelay(pdMS_TO_TICKS(2000));
            ESP.restart();
          }
          else if (cmd == "tare") {
            int sensorId = doc.containsKey("sensorIndex") ? doc["sensorIndex"].as<int>() : (doc.containsKey("sensor") ? doc["sensor"].as<int>() : 0);
            if (sensorId >= 0 && sensorId < activeScaleCount) {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              multiScale.tare(sensorId, 20);
              tareOffset[sensorId] = multiScale.get_offset(sensorId);
              currentWeight[sensorId] = 0.0;
              lastStableWeight[sensorId] = 0.0;
              lastConsumedWeights[sensorId] = 0.0f;
              for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[sensorId][i] = 0.0;
              historyIndex[sensorId] = 0;
              isTared[sensorId] = true;
              resetSensorState(sensorId);
              saveStateToEEPROM();
              saveConfigToSPIFFS();

              UpdateMessage upMsg;
              upMsg.sensorIndex  = sensorId;
              upMsg.weight       = 0.0;
              upMsg.preLiftWeight = 0.0;
              upMsg.delta        = 0.0;
              strncpy(upMsg.event, "tare", sizeof(upMsg.event) - 1);
              upMsg.event[sizeof(upMsg.event) - 1] = '\0';
              upMsg.action[0]    = '\0';
              time_t now; time(&now);
              upMsg.timestamp    = now;
              upMsg.isTare       = true;
              upMsg.isBootSync   = false;
              upMsg.seq          = nextSeq();
              xSemaphoreGive(stateMutex);

              if (xQueueSend(eventQueue, &upMsg, pdMS_TO_TICKS(100)) != pdTRUE) {
                Serial.println("[CommsA] Warning: eventQueue full on tare cmd, dropped oldest event.");
              }

              setUIState(UI_TARE_COMPLETE, 5000);
              sendMqttStatus("tared");
              Serial.printf("[CommsA] Executed tare for sensor %d (Offset: %ld)\n", sensorId, tareOffset[sensorId]);
            }
          }
          else if (cmd == "presence") {
            String action = doc["action"].as<String>();
            if (action == "occupied") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              isHumanPresent = true;
              lastActivityTime = millis();
              if (!displayOn) {
                displayOn = true;
                forceRedraw = true;
              }
              xSemaphoreGive(stateMutex);
              if (pirPresenceSem != NULL) {
                xSemaphoreGive(pirPresenceSem);
              }
              Serial.println("[CommsA] Presence: OCCUPIED (Display ON)");
            } else if (action == "empty") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              isHumanPresent = false;
              lastActivityTime = millis(); // Start vacancy countdown timer
              xSemaphoreGive(stateMutex);
              if (pirPresenceSem != NULL) {
                xSemaphoreTake(pirPresenceSem, 0); // Clear token
              }
              Serial.println("[CommsA] Presence: EMPTY (Vacancy sleep timer started)");
            }
          }
          else if (cmd == "ui") {
            String action = doc["action"].as<String>();
            Serial.printf("[CommsA] Received UI command: %s\n", action.c_str());
            if (action == "wake") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              lastActivityTime = millis();
              if (!displayOn) {
                displayOn = true;
                forceRedraw = true;
              }
              xSemaphoreGive(stateMutex);
            } else if (action == "show_provisioning") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              lastActivityTime = millis();
              displayOn = true;
              xSemaphoreGive(stateMutex);
              setUIState(UI_BLE_PROVISION);
            } else if (action == "hide_provisioning") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              bool showCloudSync = (isPaired && !isCloudSynced && currentUIState != UI_NORMAL);
              xSemaphoreGive(stateMutex);
              if (showCloudSync) {
                setUIState(UI_CLOUD_SYNC, 6000); // 6-second failsafe until config/sync arrives
              } else {
                setUIState(UI_NORMAL);
              }
            } else if (action == "wifi_connected") {
              String idStr = doc["id"].as<String>();
              StaticJsonDocument<256> innerDoc;
              String ssidVal = "";
              if (!deserializeJson(innerDoc, idStr)) {
                ssidVal = innerDoc["ssid"] | "";
              }
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              if (ssidVal.length() > 0) {
                ssidVal.toCharArray(provisionedSSID, sizeof(provisionedSSID));
              }
              isWifiConnected = true;
              forceRedraw = true;
              lastActivityTime = millis();
              displayOn = true;
              xSemaphoreGive(stateMutex);
              setUIState(UI_WIFI_CONFIRMED, 4000); // 4-second confirmation screen!
            } else if (action == "wifi_status") {
              bool conn = false;
              String ssidVal = "";
              if (doc.containsKey("connected")) {
                conn = doc["connected"].as<bool>();
                if (doc.containsKey("ssid")) ssidVal = doc["ssid"].as<String>();
              } else if (doc.containsKey("id")) {
                if (doc["id"].is<JsonObject>()) {
                  JsonObject obj = doc["id"].as<JsonObject>();
                  conn = obj["connected"].as<bool>();
                  if (obj.containsKey("ssid")) ssidVal = obj["ssid"].as<String>();
                } else {
                  String idStr = doc["id"].as<String>();
                  StaticJsonDocument<256> innerDoc;
                  if (!deserializeJson(innerDoc, idStr)) {
                    conn = innerDoc["connected"].as<bool>();
                    if (innerDoc.containsKey("ssid")) ssidVal = innerDoc["ssid"] | "";
                  }
                }
              }
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              isWifiConnected = conn;
              if (ssidVal.length() > 0) {
                ssidVal.toCharArray(provisionedSSID, sizeof(provisionedSSID));
              }
              // Do NOT set forceRedraw = true here: TaskDisplay detects isWifiConnected != lastDrawnWifi
              // and redraws only the Wi-Fi icon without full-screen fillScreen flicker.
              xSemaphoreGive(stateMutex);
              Serial.printf("[CommsA] Wi-Fi Status updated: %s (SSID: %s)\n", conn ? "CONNECTED" : "DISCONNECTED", provisionedSSID);
            } else if (action == "UI_EVENT") {
              String idStr = doc["id"].as<String>();
              StaticJsonDocument<256> innerDoc;
              if (!deserializeJson(innerDoc, idStr)) {
                String msg = innerDoc["message"] | "EVENT";
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                msg.toCharArray(cloudAlertMessage, 128);
                strcpy(cloudAlertTitle, "ATTENTION");
                lastActivityTime = millis();
                displayOn = true;
                xSemaphoreGive(stateMutex);
                setUIState(UI_APP_ALERT, 10000);
              }
            }
          }
          else if (cmd == "mqtt_action") {
            String message = doc["id"].as<String>();
            StaticJsonDocument<1536> mqttDoc;
            if (!deserializeJson(mqttDoc, message)) {
              String action = mqttDoc["action"] | "";
              
              if (action.startsWith("tare_start")) {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0 && action.length() > 12) sIdx = action.substring(12).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  taringScaleIndex = sIdx;
                  xSemaphoreGive(stateMutex);
                  setUIState(UI_TARE_PROMPT, 15000); // 15-second failsafe timeout to prevent frozen prompt
                }
              } else if (action == "tare_cancel") {
                setUIState(UI_NORMAL, 0);
              } else if (action.startsWith("calib_start")) {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0 && action.length() > 12) sIdx = action.substring(12).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  preCalibWasTared[sIdx] = isTared[sIdx];
                  preCalibTareOffset[sIdx] = tareOffset[sIdx];
                  calibrationActive[sIdx] = true;
                  calibratingScaleIndex = sIdx;
                  xSemaphoreGive(stateMutex);
                  setUIState(UI_CALIBRATING, 0);
                  publishCalibrationStatus("calibration_started", sIdx);
                }
              } else if (action.startsWith("calib_tare")) {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0 && action.length() > 11) sIdx = action.substring(11).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  bool ready = false;
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  if (calibrationActive[sIdx]) {
                    multiScale.tare(sIdx, 20);
                    long offset = multiScale.get_offset(sIdx);
                    // Health check: 24-bit ADC saturation (|count| >= 8,300,000) indicates amp failure or broken wire
                    if (abs(offset) >= 8300000) {
                      Serial.printf("[CommsA] Scale %d (Ch %d) Amplifier Failure: Saturated count (%ld)\n", sIdx, sIdx + 1, offset);
                      ready = false;
                      calibrationActive[sIdx] = false;
                      calibratingScaleIndex = -1;
                      snprintf(cloudAlertTitle, sizeof(cloudAlertTitle), "CALIBRATION ERROR");
                      snprintf(cloudAlertMessage, sizeof(cloudAlertMessage), "Scale %d: Amplifier Saturation", sIdx + 1);
                    } else {
                      calibration_raw_zero[sIdx] = offset;
                      ready = true;
                      // Note: Do NOT mark isTared[sIdx] = true here.
                      // This bare platform zero is only for known test mass calibration.
                    }
                  }
                  xSemaphoreGive(stateMutex);
                  if (!ready) {
                    setUIState(UI_APP_ALERT, 6000); // Automatically closes alert after 6 seconds
                  }
                  publishCalibrationStatus(ready ? "calibration_tared" : "calibration_error", sIdx);
                }
              } else if (action.startsWith("calib_confirm")) {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0) {
                  const int prefixLength = 14;
                  int separator = action.indexOf('_', prefixLength);
                  if (separator >= 0) {
                    sIdx = action.substring(prefixLength, separator).toInt();
                  }
                }
                float knownGrams = resolveKnownGrams(mqttDoc, action);
                if (sIdx >= 0 && sIdx < activeScaleCount && knownGrams > 0.0f) {
                  float newFactor = 0.0f;
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  if (calibrationActive[sIdx]) {
                    vTaskDelay(pdMS_TO_TICKS(150));
                    long rawSum = 0;
                    int validSamples = 0;
                    long rawArr[NUM_SCALES] = {0};
                    for (int t = 0; t < 20; t++) {
                      if (multiScale.wait_channel_ready_timeout(sIdx, 300, 2)) {
                        multiScale.read_raw(rawArr);
                        rawSum += rawArr[sIdx];
                        validSamples++;
                      }
                    }
                    if (validSamples > 0) {
                      long avgRaw = rawSum / validSamples;
                      long offset = multiScale.get_offset(sIdx);
                      float delta = (float)abs(avgRaw - offset);
                      if (delta > 50.0f) {
                        newFactor = delta / knownGrams;
                        // Sanity check: valid load cell factor must be positive and within reasonable physical limits (10 to 10000)
                        if (isfinite(newFactor) && newFactor >= 10.0f && newFactor <= 10000.0f) {
                          calibration_factors[sIdx] = newFactor;
                          multiScale.set_scale(sIdx, newFactor);
                          saveStateToEEPROM();
                          Serial.printf("[CommsA] Calibrated scale %d (Ch %d): factor=%.2f (delta=%.1f raw=%ld offset=%ld)\n",
                                        sIdx, sIdx + 1, newFactor, delta, avgRaw, offset);
                        } else {
                          Serial.printf("[CommsA] Calibration factor invalid: %.2f (delta: %.1f)\n", newFactor, delta);
                          newFactor = 0.0f;
                        }
                      } else {
                        Serial.printf("[CommsA] Calibration mass not detected: delta %.1f <= 50\n", delta);
                      }
                    }
                  }
                  xSemaphoreGive(stateMutex);
                  if (abs(newFactor) > 0.01f) {
                    setUIState(UI_CALIBRATION_DONE, 4000); // 4-second timeout to smoothly revert to dashboard
                    publishCalibrationStatus("calibration_complete", sIdx, newFactor);
                  } else {
                    publishCalibrationStatus("calibration_error", sIdx);
                  }
                }
              } else if (action.startsWith("calib_finish")) {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0 && action.length() > 13) sIdx = action.substring(13).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  bool finished = false;
                  float readings[NUM_SCALES] = {0};
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  if (calibrationActive[sIdx]) {
                    if (preCalibWasTared[sIdx]) {
                      // Mid-month re-calibration: container was already tared previously.
                      // Restore the known container tare offset so existing food inventory is preserved.
                      isTared[sIdx] = true;
                resetSensorState(sIdx);
                      tareOffset[sIdx] = preCalibTareOffset[sIdx];
                      multiScale.set_offset(sIdx, preCalibTareOffset[sIdx]);
                      multiScale.get_units(readings, 10);
                      currentWeight[sIdx] = readings[sIdx];
                      lastStableWeight[sIdx] = readings[sIdx];
                    } else {
                      // First-time setup: fresh scale has NOT yet been tared with a container.
                      // Leave untared so Node A prompts the user via "WAITING TARE" screen.
                      isTared[sIdx] = false;
                      tareOffset[sIdx] = 0;
                      currentWeight[sIdx] = 0.0;
                      lastStableWeight[sIdx] = 0.0;
                    }
                    for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[sIdx][i] = currentWeight[sIdx];
                    historyIndex[sIdx] = 0;
                    calibrationActive[sIdx] = false;
                    calibratingScaleIndex = -1;
                    resetSensorState(sIdx);
                    saveStateToEEPROM();
                    saveConfigToSPIFFS();
                    finished = true;
                  }
                  forceRedraw = true;
                  xSemaphoreGive(stateMutex);
                  if (finished) setUIState(UI_NORMAL, 0);
                  publishCalibrationStatus(finished ? "calibration_finished" : "calibration_error", sIdx);
                }
              } else if (action == "calib_cancel") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                for (int i = 0; i < NUM_SCALES; i++) {
                  if (calibrationActive[i]) {
                    isTared[i] = preCalibWasTared[i];
                    tareOffset[i] = preCalibTareOffset[i];
                    if (preCalibWasTared[i]) {
                      multiScale.set_offset(i, preCalibTareOffset[i]);
                    }
                    calibrationActive[i] = false;
                    resetSensorState(i);
                  }
                }
                calibratingScaleIndex = -1;
                xSemaphoreGive(stateMutex);
                setUIState(UI_NORMAL, 0);
              }
              else if (action == "config_update") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                isPaired = true;
                int parsedCount = mqttDoc["scaleCount"] | 0;

                // Standardized "materials" array with sensorIndex
                if (mqttDoc.containsKey("materials") && mqttDoc["materials"].is<JsonArray>()) {
                  JsonArray matArr = mqttDoc["materials"].as<JsonArray>();
                  if (parsedCount <= 0) parsedCount = matArr.size();
                  for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
                    int sIdx = i;
                    String val = "";
                    if (matArr[i].is<JsonObject>()) {
                      JsonObject obj = matArr[i].as<JsonObject>();
                      sIdx = obj.containsKey("sensorIndex") ? obj["sensorIndex"].as<int>() : (int)i;
                      val = obj["name"] | obj["material"] | "";
                      if (sIdx >= 0 && sIdx < NUM_SCALES) {
                        if (obj.containsKey("lastConsumed")) {
                          lastConsumedWeights[sIdx] = obj["lastConsumed"].as<float>();
                        } else if (obj.containsKey("lastWeight")) {
                          lastConsumedWeights[sIdx] = obj["lastWeight"].as<float>();
                        }
                        if (obj.containsKey("minConsumption")) {
                          float mc = obj["minConsumption"].as<float>();
                          if (mc > 0.0f) minConsumptionThresholds[sIdx] = mc;
                        } else if (obj.containsKey("minConsumptionDelta")) {
                          float mc = obj["minConsumptionDelta"].as<float>();
                          if (mc > 0.0f) minConsumptionThresholds[sIdx] = mc;
                        }
                      }
                    } else if (matArr[i].is<const char*>() || matArr[i].is<String>()) {
                      val = matArr[i].as<String>();
                    }
                    if (sIdx >= 0 && sIdx < NUM_SCALES && val.length() > 0) {
                      val.toCharArray(materialNames[sIdx], 32);
                      if (sIdx == 0) val.toCharArray(materialName, 32);
                    }
                  }
                }

                if (mqttDoc.containsKey("lastDay")) {
                  const char* ld = mqttDoc["lastDay"];
                  strncpy(oledLastConsumedDay, ld, sizeof(oledLastConsumedDay) - 1);
                  oledLastConsumedDay[sizeof(oledLastConsumedDay) - 1] = '\0';
                }
                if (mqttDoc.containsKey("lastTime")) {
                  const char* lt = mqttDoc["lastTime"];
                  strncpy(oledLastConsumedTime, lt, sizeof(oledLastConsumedTime) - 1);
                  oledLastConsumedTime[sizeof(oledLastConsumedTime) - 1] = '\0';
                }

                int prevCount = activeScaleCount;
                if (parsedCount > 0 && parsedCount <= NUM_SCALES) {
                  activeScaleCount = parsedCount;
                  int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN, LOADCELL_DT4_PIN, LOADCELL_DT5_PIN, LOADCELL_DT6_PIN };
                  multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);
                  for (int i = 0; i < activeScaleCount; i++) {
                    multiScale.set_scale(i, calibration_factors[i]);
                    if (isTared[i] && tareOffset[i] != 0) {
                      multiScale.set_offset(i, (long)tareOffset[i]);
                    }
                  }
                }
                saveConfigToSPIFFS();
                saveStateToEEPROM();
                isCloudSynced = true;
                if (activeScaleCount != prevCount) {
                  forceRedraw = true;
                }
                xSemaphoreGive(stateMutex);
                setUIState(UI_NORMAL, 0);
                Serial.println("[CommsA] Config updated: isPaired=true, switched to UI_NORMAL");
              }
              else if (action == "pair_confirm") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                bool alreadyPaired = isPaired;
                int parsedCount = mqttDoc["scaleCount"] | 0;

                // Standardized "materials" array with sensorIndex
                if (mqttDoc.containsKey("materials") && mqttDoc["materials"].is<JsonArray>()) {
                  JsonArray matArr = mqttDoc["materials"].as<JsonArray>();
                  if (parsedCount <= 0) parsedCount = matArr.size();
                  for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
                    int sIdx = i;
                    String val = "";
                    if (matArr[i].is<JsonObject>()) {
                      JsonObject obj = matArr[i].as<JsonObject>();
                      sIdx = obj.containsKey("sensorIndex") ? obj["sensorIndex"].as<int>() : (int)i;
                      val = obj["name"] | obj["material"] | "";
                      if (sIdx >= 0 && sIdx < NUM_SCALES) {
                        if (obj.containsKey("lastConsumed")) {
                          lastConsumedWeights[sIdx] = obj["lastConsumed"].as<float>();
                        } else if (obj.containsKey("lastWeight")) {
                          lastConsumedWeights[sIdx] = obj["lastWeight"].as<float>();
                        }
                        if (obj.containsKey("minConsumption")) {
                          float mc = obj["minConsumption"].as<float>();
                          if (mc > 0.0f) minConsumptionThresholds[sIdx] = mc;
                        } else if (obj.containsKey("minConsumptionDelta")) {
                          float mc = obj["minConsumptionDelta"].as<float>();
                          if (mc > 0.0f) minConsumptionThresholds[sIdx] = mc;
                        }
                      }
                    } else if (matArr[i].is<const char*>() || matArr[i].is<String>()) {
                      val = matArr[i].as<String>();
                    }
                    if (sIdx >= 0 && sIdx < NUM_SCALES && val.length() > 0) {
                      val.toCharArray(materialNames[sIdx], 32);
                      if (sIdx == 0) val.toCharArray(materialName, 32);
                    }
                  }
                }

                activeScaleCount = (parsedCount > 0 && parsedCount <= NUM_SCALES) ? parsedCount : 1;
                
                int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN, LOADCELL_DT4_PIN, LOADCELL_DT5_PIN, LOADCELL_DT6_PIN };
                multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);
                for (int i = 0; i < activeScaleCount; i++) {
                  multiScale.set_scale(i, calibration_factors[i]);
                  if (isTared[i] && tareOffset[i] != 0) {
                    multiScale.set_offset(i, (long)tareOffset[i]);
                  }
                }

                for (int i = activeScaleCount; i < NUM_SCALES; i++) isTared[i] = false;
                
                isPaired = true;
                isCloudSynced = true;
                lastActivityTime = millis();
                saveConfigToSPIFFS();
                saveStateToEEPROM();
                xSemaphoreGive(stateMutex);
                
                // Only hijack screen if this is an actual new pairing from the mobile app
                if (!alreadyPaired) {
                  setUIState(UI_PAIR_CONFIRM, 5000);
                } else {
                  setUIState(UI_NORMAL, 0);
                }
                sendMqttStatus("paired");
              }
              else if (action.startsWith("tare_") || action == "tare") {
                int sIdx = resolveScaleIndex(mqttDoc, action, activeScaleCount);
                if (sIdx < 0 || sIdx >= activeScaleCount) sIdx = 0;

                xSemaphoreTake(stateMutex, portMAX_DELAY);
                // Removed wait_ready_timeout to allow modular setups to tare safely
                multiScale.tare(sIdx);
                tareOffset[sIdx] = multiScale.get_offset(sIdx);

                currentWeight[sIdx] = 0.0;
                lastStableWeight[sIdx] = 0.0;
                lastConsumedWeights[sIdx] = 0.0f;
                for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[sIdx][i] = 0.0;
                historyIndex[sIdx] = 0;
                isTared[sIdx] = true;
                resetSensorState(sIdx);

                String mName = materialNames[sIdx];
                if (mName == "" || mName == "Sensor " + String(sIdx) || mName == "Sensor") {
                  mName = "Container " + String(sIdx + 1);
                }
                mName.toCharArray(lastTaredMaterial, 32);

                saveStateToEEPROM();
                saveConfigToSPIFFS();

                UpdateMessage upMsg;
                upMsg.sensorIndex  = sIdx;
                upMsg.weight       = 0.0;
                upMsg.preLiftWeight = 0.0;
                upMsg.delta        = 0.0;
                strncpy(upMsg.event, "tare", sizeof(upMsg.event) - 1);
                upMsg.event[sizeof(upMsg.event) - 1] = '\0';
                upMsg.action[0]    = '\0';
                time_t now; time(&now);
                upMsg.timestamp    = now;
                upMsg.isTare       = true;
                upMsg.isBootSync   = false;
                upMsg.seq          = nextSeq();
                xSemaphoreGive(stateMutex);

                if (xQueueSend(eventQueue, &upMsg, pdMS_TO_TICKS(100)) != pdTRUE) {
                  Serial.println("[CommsA] Warning: eventQueue full on tare action, dropped oldest event.");
                }

                setUIState(UI_TARE_COMPLETE, 5000);
                sendMqttStatus("tared");
              }
              else if (action == "alert") {
                String altMsg = mqttDoc["message"] | "";
                int sIdx = mqttDoc["sensorIndex"] | -1;
                bool showGlobal = false;
                
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                if (sIdx >= 0 && sIdx < NUM_SCALES) {
                  if (altMsg.length() == 0 || altMsg == "clear") {
                    hasSensorAlert[sIdx] = false;
                    sensorAlertMessage[sIdx][0] = '\0';
                  } else {
                    hasSensorAlert[sIdx] = true;
                    altMsg.toCharArray(sensorAlertMessage[sIdx], 128);
                    altMsg.toCharArray(cloudAlertMessage, 128);
                    strcpy(cloudAlertTitle, "LIMIT EXCEEDED");
                    showGlobal = true;
                  }
                } else if (altMsg == "clear") {
                  for (int i = 0; i < NUM_SCALES; i++) {
                    hasSensorAlert[i] = false;
                    sensorAlertMessage[i][0] = '\0';
                  }
                  cloudAlertMessage[0] = '\0';
                } else if (altMsg.length() > 0 && altMsg != "clear") {
                  altMsg.toCharArray(cloudAlertMessage, 128);
                  strcpy(cloudAlertTitle, "ATTENTION");
                  showGlobal = true;
                }
                xSemaphoreGive(stateMutex);

                if (showGlobal && altMsg.length() > 0 && altMsg != "clear") {
                  queueAlert(cloudAlertTitle, cloudAlertMessage, 6000, false);
                  Serial.println("[CommsA] Health alert received; queued display alert (Node B handles buzzer).");
                }
              }
              else if (action == "sync") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                saveConfigToSPIFFS();
                saveStateToEEPROM();
                xSemaphoreGive(stateMutex);
                setUIState(UI_NORMAL);
                sendMqttStatus("synced");
              }
              else if (action == "update_dashboard") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                String matName = mqttDoc["materialName"] | "";
                matName.toCharArray(materialName, 32);
                float incomingConsumed = mqttDoc["lastConsumedWeight"] | 0.0;
                oledLastConsumedWeight = incomingConsumed;

                String day     = mqttDoc["lastConsumedDay"]  | "--";
                String timeStr = mqttDoc["lastConsumedTime"] | "--:--";

                int resolvedIdx = -1;
                for (int i = 0; i < NUM_SCALES; ++i) {
                  if (strlen(materialNames[i]) > 0 && strcasecmp(materialNames[i], matName.c_str()) == 0) {
                    resolvedIdx = i; break;
                  }
                }
                int sIdx = mqttDoc["sensorIndex"] | -1;
                int targetIdx = (resolvedIdx >= 0) ? resolvedIdx : ((sIdx >= 0 && sIdx < NUM_SCALES) ? sIdx : -1);

                if (targetIdx >= 0) {
                  if (incomingConsumed > 0.0f || lastConsumedWeights[targetIdx] <= 0.0f) {
                    lastConsumedWeights[targetIdx] = incomingConsumed;
                  }
                }

                day.toCharArray(oledLastConsumedDay, 10);
                timeStr.toCharArray(oledLastConsumedTime, 10);

                const JsonVariant& labels = mqttDoc["labels"];
                if (!labels.isNull() && labels.is<JsonArray>() && labels.size() > 0) {
                  isPaired = true;
                  // Background update: do not reset lastActivityTime to allow normal sleep
                }

                // Check if this update corresponds to a verified new consumption event from the Cloud
                bool triggerPreview = false;
                bool isNewConsumption = mqttDoc["isNewConsumption"] | false;
                float consumedDelta = mqttDoc["consumedDelta"] | 0.0f;
                float currentRemaining = (targetIdx >= 0) ? currentWeight[targetIdx] : 0.0f;

                if (targetIdx >= 0 && isNewConsumption && consumedDelta > 0.0f) {
                  // Only pop preview from cloud if Node A didn't already show it locally
                  bool alreadyShownLocally = awaitingConsumptionConfirm[targetIdx];
                  awaitingConsumptionConfirm[targetIdx] = false;
                  if (!alreadyShownLocally) {
                    triggerPreview = true;
                  }
                  saveConfigToSPIFFS();
                  Serial.printf("[CommsA] Cloud confirmed verified consumption for scale %d: %.1fg (localShown=%d)\n",
                                targetIdx, consumedDelta, alreadyShownLocally ? 1 : 0);
                } else if (targetIdx >= 0) {
                  awaitingConsumptionConfirm[targetIdx] = false;
                }

                // Do NOT set forceRedraw = true here! 
                // Any updated weights/times will trigger a smooth partial redraw in TaskDisplay without fillScreen blinking.
                xSemaphoreGive(stateMutex);

                // Trigger dedicated preview screen strictly for external verified consumption events
                if (triggerPreview && targetIdx >= 0) {
                  const char* displayName = (matName.length() > 0) ? matName.c_str() : materialNames[targetIdx];
                  queueConsumption(targetIdx, displayName, consumedDelta, currentRemaining);
                  Serial.printf("[CommsA] External cloud consumption confirmed for scale %d: %.1fg consumed, %.1fg remaining\n",
                                targetIdx, consumedDelta, currentRemaining);
                }
              }
            }
          }
        }
      } else if (c != '\r') {
        if (!overflowDrop) {
          if (incomingIdx < sizeof(incomingBuffer) - 1) {
            incomingBuffer[incomingIdx++] = c;
          } else {
            overflowDrop = true; // Mark overflow to drop the rest of this damaged line cleanly
            incomingIdx = 0;
          }
        }
      }
    }

    // 2. Check for outgoing sensor data to send to Node B
    if (xQueueReceive(eventQueue, &msg, pdMS_TO_TICKS(10)) == pdPASS) {
      StaticJsonDocument<512> doc;
      doc["type"] = "sensor_update";
      doc["sensorIndex"] = msg.sensorIndex;
      doc["weight"] = msg.weight;
      doc["preLiftWeight"] = msg.preLiftWeight;
      doc["delta"] = msg.delta;
      doc["event"] = msg.event;
      doc["action"] = msg.action;
      doc["name"] = materialNames[msg.sensorIndex];
      doc["isTare"] = msg.isTare;
      doc["isBootSync"] = msg.isBootSync;
      doc["timestamp"] = msg.timestamp;
      doc["seq"] = msg.seq;
      
      String output;
      serializeJson(doc, output);
      if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
        Serial2.println(output);
        xSemaphoreGive(commsMutex);
      } else {
        Serial2.println(output);
      }
      Serial.println("[CommsA] Sent weight update to Node B: " + output);
    }
  }
}
