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
  status["sensorIndex"] = scaleIdx;
  if (factor > 0.0f) status["factor"] = factor;
  
  char payload[1024];
  serializeJson(status, payload);
  doc["payload"] = payload;
  
  String output;
  serializeJson(doc, output);
  Serial2.println(output);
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
  Serial2.println(output);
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
  String incomingData = "";

  while (true) {
    // 1. Check for incoming commands from Node B (Network/Buttons)
    while (Serial2.available()) {
      char c = Serial2.read();
      if (c == '\n') {
        // Process complete JSON message
        StaticJsonDocument<1024> doc;
        DeserializationError error = deserializeJson(doc, incomingData);
        if (!error) {
          String cmd = doc["cmd"].as<String>();
          
          if (cmd == "set_id") {
            String newId = doc["id"].as<String>();
            if (DEVICE_ID != newId) {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              DEVICE_ID = newId;
              forceRedraw = true;
              xSemaphoreGive(stateMutex);
              Serial.println("[CommsA] Synced DEVICE_ID from Gateway: " + DEVICE_ID);
            }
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
            int sensorId = doc["sensor"];
            Serial.printf("[CommsA] Received tare command for sensor %d\n", sensorId);
            // In a real system, you'd trigger the tare logic here.
            // For now we just print it. The multiScale object is global in main.
          }
          else if (cmd == "presence") {
            String action = doc["action"].as<String>();
            if (action == "occupied") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              isHumanPresent = true;
              xSemaphoreGive(stateMutex);
              if (pirPresenceSem != NULL) {
                xSemaphoreGive(pirPresenceSem);
              }
              // Wake display once on initial arrival if it was sleeping, without continuous resetting
              if (!displayOn) {
                lastActivityTime = millis();
                displayOn = true;
                forceRedraw = true;
              }
              Serial.println("[CommsA] Presence: OCCUPIED (PIR semaphore active)");
            } else if (action == "empty") {
              xSemaphoreTake(stateMutex, portMAX_DELAY);
              isHumanPresent = false;
              xSemaphoreGive(stateMutex);
              if (pirPresenceSem != NULL) {
                xSemaphoreTake(pirPresenceSem, 0); // Clear token
              }
              Serial.println("[CommsA] Presence: EMPTY (PIR semaphore cleared)");
            }
          }
          else if (cmd == "ui") {
            lastActivityTime = millis(); // Wake up display on incoming command
            String action = doc["action"].as<String>();
            Serial.printf("[CommsA] Received UI command: %s\n", action.c_str());
            if (action == "show_provisioning") {
              setUIState(UI_BLE_PROVISION);
            } else if (action == "hide_provisioning") {
              setUIState(UI_NORMAL);
            } else if (action == "wifi_status") {
              String idStr = doc["id"].as<String>();
              StaticJsonDocument<256> innerDoc;
              if (!deserializeJson(innerDoc, idStr)) {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                isWifiConnected = innerDoc["connected"].as<bool>();
                forceRedraw = true;
                xSemaphoreGive(stateMutex);
              }
            } else if (action == "UI_EVENT") {
              String idStr = doc["id"].as<String>();
              StaticJsonDocument<256> innerDoc;
              if (!deserializeJson(innerDoc, idStr)) {
                String msg = innerDoc["message"] | "EVENT";
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                msg.toCharArray(cloudAlertMessage, 128);
                strcpy(cloudAlertTitle, "ATTENTION");
                xSemaphoreGive(stateMutex);
                setUIState(UI_APP_ALERT, 10000);
              }
            }
          }
          else if (cmd == "mqtt_action") {
            lastActivityTime = millis(); // Wake up display on incoming command
            String message = doc["id"].as<String>();
            StaticJsonDocument<1024> mqttDoc;
            if (!deserializeJson(mqttDoc, message)) {
              String action = mqttDoc["action"] | "";
              
              if (action.startsWith("tare_start_d")) {
                int sIdx = action.substring(12).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  taringScaleIndex = sIdx;
                  xSemaphoreGive(stateMutex);
                  setUIState(UI_TARE_PROMPT, 0); // show prompt indefinitely until Tare is pressed
                }
              } else if (action == "tare_cancel") {
                setUIState(UI_NORMAL, 0);
              } else if (action.startsWith("calib_start_")) {
                int sIdx = action.substring(12).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  calibrationActive[sIdx] = true;
                  calibratingScaleIndex = sIdx;
                  xSemaphoreGive(stateMutex);
                  setUIState(UI_CALIBRATING, 0);
                  publishCalibrationStatus("calibration_started", sIdx);
                }
              } else if (action.startsWith("calib_tare_")) {
                int sIdx = action.substring(11).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  bool ready = false;
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  if (calibrationActive[sIdx]) {
                    multiScale.tare(sIdx);
                    long offset = multiScale.get_offset(sIdx);
                    // Health check: 24-bit ADC saturation (|count| >= 8,300,000) indicates amp failure or broken wire
                    if (abs(offset) >= 8300000) {
                      Serial.printf("[CommsA] Scale %d Amplifier Failure: Saturated count (%ld)\n", sIdx, offset);
                      ready = false;
                      calibrationActive[sIdx] = false;
                      calibratingScaleIndex = -1;
                      snprintf(cloudAlertTitle, sizeof(cloudAlertTitle), "CALIBRATION ERROR");
                      snprintf(cloudAlertMessage, sizeof(cloudAlertMessage), "Scale %d: Amplifier Saturation", sIdx + 1);
                    } else {
                      tareOffset[sIdx] = offset;
                      ready = true;
                    }
                  }
                  xSemaphoreGive(stateMutex);
                  if (!ready) {
                    setUIState(UI_APP_ALERT, 6000); // Automatically closes alert after 6 seconds
                  }
                  publishCalibrationStatus(ready ? "calibration_tared" : "calibration_error", sIdx);
                }
              } else if (action.startsWith("calib_confirm_")) {
                const int prefixLength = 14;
                int separator = action.indexOf('_', prefixLength);
                if (separator >= 0) {
                  int sIdx = action.substring(prefixLength, separator).toInt();
                  float knownGrams = action.substring(separator + 1).toFloat();
                  if (sIdx >= 0 && sIdx < activeScaleCount && knownGrams > 0.0f) {
                    float newFactor = 0.0f;
                    xSemaphoreTake(stateMutex, portMAX_DELAY);
                    if (calibrationActive[sIdx]) {
                      float readings[NUM_SCALES] = {0};
                      multiScale.get_units(readings, 15);
                      float measured = readings[sIdx];
                      if (isfinite(measured) && abs(measured) > 0.01f) {
                        newFactor = multiScale.get_scale(sIdx) * (measured / knownGrams);
                        if (isfinite(newFactor) && abs(newFactor) > 0.01f) {
                          calibration_factors[sIdx] = newFactor;
                          multiScale.set_scale(sIdx, newFactor);
                          saveStateToEEPROM();
                        } else {
                          newFactor = 0.0f;
                        }
                      }
                    }
                    xSemaphoreGive(stateMutex);
                    if (abs(newFactor) > 0.01f) {
                      setUIState(UI_CALIBRATION_DONE, 0);
                      publishCalibrationStatus("calibration_complete", sIdx, newFactor);
                    } else {
                      publishCalibrationStatus("calibration_error", sIdx);
                    }
                  }
                }
              } else if (action.startsWith("calib_finish_")) {
                int sIdx = action.substring(13).toInt();
                if (sIdx >= 0 && sIdx < activeScaleCount) {
                  bool finished = false;
                  float readings[NUM_SCALES] = {0};
                  xSemaphoreTake(stateMutex, portMAX_DELAY);
                  if (calibrationActive[sIdx]) {
                    multiScale.get_units(readings, 10);
                    currentWeight[sIdx] = readings[sIdx];
                    lastStableWeight[sIdx] = readings[sIdx];
                    for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[sIdx][i] = readings[sIdx];
                    historyIndex[sIdx] = 0;
                    calibrationActive[sIdx] = false;
                    calibratingScaleIndex = -1;
                    finished = true;
                  }
                  xSemaphoreGive(stateMutex);
                  if (finished) setUIState(UI_NORMAL, 0);
                  publishCalibrationStatus(finished ? "calibration_finished" : "calibration_error", sIdx);
                }
              } else if (action == "calib_cancel") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                for (int i = 0; i < NUM_SCALES; i++) {
                  calibrationActive[i] = false;
                }
                calibratingScaleIndex = -1;
                xSemaphoreGive(stateMutex);
                setUIState(UI_NORMAL, 0);
              }
              else if (action == "config_update") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                int parsedCount = mqttDoc["scaleCount"] | mqttDoc["sensorCount"] | mqttDoc["dataCount"] | 0;
                if (parsedCount > 0 && parsedCount <= NUM_SCALES) {
                  activeScaleCount = parsedCount;
                }
                for (int i = 0; i < NUM_SCALES; i++) {
                  String keyName = "d" + String(i) + "_name";
                  if (mqttDoc.containsKey(keyName)) {
                    String sn = mqttDoc[keyName];
                    sn.toCharArray(materialNames[i], 32);
                  }
                }
                if (mqttDoc.containsKey("d0_name")) {
                  String name = mqttDoc["d0_name"];
                  name.toCharArray(materialName, 32);
                }
                saveConfigToSPIFFS();
                saveStateToEEPROM();
                xSemaphoreGive(stateMutex);
                Serial.println("[CommsA] Config updated without re-pairing");
              }
              else if (action == "pair_confirm") {
                xSemaphoreTake(stateMutex, portMAX_DELAY);
                int parsedCount = mqttDoc["scaleCount"] | mqttDoc["sensorCount"] | mqttDoc["dataCount"] | 0;
                if (parsedCount > 0 && parsedCount <= NUM_SCALES) {
                  activeScaleCount = parsedCount;
                } else {
                  int count = 0;
                  for (int i = 0; i < NUM_SCALES; i++) {
                    if (mqttDoc.containsKey("d" + String(i) + "_name")) count++;
                  }
                  activeScaleCount = count > 0 ? count : 1;
                }
                
                int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN, LOADCELL_DT4_PIN, LOADCELL_DT5_PIN, LOADCELL_DT6_PIN };
                multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);
                String name = mqttDoc["d0_name"] | "Sensor";
                name.toCharArray(materialName, 32);

                for (int i = 0; i < NUM_SCALES; i++) {
                  String keyName = "d" + String(i) + "_name";
                  String sn = mqttDoc[keyName] | String("Sensor " + String(i));
                  sn.toCharArray(materialNames[i], 32);
                }
                for (int i = activeScaleCount; i < NUM_SCALES; i++) isTared[i] = false;
                
                isPaired = true;
                lastActivityTime = millis();
                saveConfigToSPIFFS();
                saveStateToEEPROM();
                xSemaphoreGive(stateMutex);
                
                setUIState(UI_PAIR_CONFIRM, 5000);
                sendMqttStatus("paired");
              }
              else if (action.startsWith("tare_d")) {
                int sIdx = 0;
                if (action.length() > 6) sIdx = action.substring(6).toInt();
                if (sIdx < 0 || sIdx >= activeScaleCount) sIdx = 0;

                xSemaphoreTake(stateMutex, portMAX_DELAY);
                // Removed wait_ready_timeout to allow modular setups to tare safely
                multiScale.tare(sIdx);
                tareOffset[sIdx] = multiScale.get_offset(sIdx);

                currentWeight[sIdx] = 0.0;
                lastStableWeight[sIdx] = 0.0;
                for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[sIdx][i] = 0.0;
                historyIndex[sIdx] = 0;
                isTared[sIdx] = true;

                String mName = materialNames[sIdx];
                if (mName == "" || mName == "Sensor " + String(sIdx) || mName == "Sensor") {
                  mName = "Container " + String(sIdx + 1);
                }
                mName.toCharArray(lastTaredMaterial, 32);

                saveStateToEEPROM();

                UpdateMessage upMsg;
                upMsg.sensorIndex  = sIdx;
                upMsg.weight       = 0.0;
                time_t now; time(&now);
                upMsg.timestamp    = now;
                upMsg.isTare       = true;
                upMsg.isBootSync   = false;
                upMsg.seq          = nextSeq();
                xQueueSend(eventQueue, &upMsg, portMAX_DELAY);
                xSemaphoreGive(stateMutex);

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
                    snprintf(cloudAlertTitle, sizeof(cloudAlertTitle), "Alert for %s", materialNames[sIdx]);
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

                if (showGlobal) {
                  setUIState(UI_INVENTORY_ALERT, 10000);
                } else if (altMsg == "clear" && (currentUIState == UI_INVENTORY_ALERT || currentUIState == UI_APP_ALERT)) {
                  setUIState(UI_NORMAL, 0);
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
                  if (strlen(materialNames[i]) > 0 && strcmp(materialNames[i], matName.c_str()) == 0) {
                    resolvedIdx = i; break;
                  }
                }
                int sIdx = mqttDoc["sensorIndex"] | -1;
                if (resolvedIdx >= 0) lastConsumedWeights[resolvedIdx] = incomingConsumed;
                else if (sIdx >= 0 && sIdx < NUM_SCALES) lastConsumedWeights[sIdx] = incomingConsumed;

                day.toCharArray(oledLastConsumedDay, 10);
                timeStr.toCharArray(oledLastConsumedTime, 10);

                const JsonVariant& labels = mqttDoc["labels"];
                if (!labels.isNull() && labels.is<JsonArray>() && labels.size() > 0) {
                  isPaired = true;
                  lastActivityTime = millis();
                }
                // Always save the updated dashboard values to flash memory
                saveConfigToSPIFFS();
                forceRedraw = true;
                xSemaphoreGive(stateMutex);
              }
            }
          }
        }
        incomingData = ""; // Reset buffer
      } else {
        incomingData += c;
        if (incomingData.length() > 2048) incomingData = "";
      }
    }

    // 2. Check for outgoing sensor data to send to Node B
    if (xQueueReceive(eventQueue, &msg, pdMS_TO_TICKS(10)) == pdPASS) {
      StaticJsonDocument<512> doc;
      doc["type"] = "sensor_update";
      doc["sensorIndex"] = msg.sensorIndex;
      doc["weight"] = msg.weight;
      doc["name"] = materialNames[msg.sensorIndex];
      doc["isTare"] = msg.isTare;
      doc["isBootSync"] = msg.isBootSync;
      doc["timestamp"] = msg.timestamp;
      
      String output;
      serializeJson(doc, output);
      Serial2.println(output);
      Serial.println("[CommsA] Sent weight update to Node B: " + output);
    }
  }
}
