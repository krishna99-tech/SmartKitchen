#include "CommsManager.h"
#include "State.h"
#include "Config.h"
#include <ArduinoJson.h>
#include "StorageManager.h"
#include <WiFi.h>
#include <Preferences.h>
#include "BleProvisioning.h"
#include "NetworkManager.h"
#include "BuzzerManager.h"

void sendCommandToNodeA(const String& cmd, const String& action, int sensorId, const String& id) {
  StaticJsonDocument<1536> doc;
  doc["cmd"] = cmd;
  if (action != "") doc["action"] = action;
  if (sensorId != -1) doc["sensorIndex"] = sensorId;
  if (id != "") doc["id"] = id;
  
  String output;
  serializeJson(doc, output);
  
  if (commsMutex != NULL) {
    xSemaphoreTake(commsMutex, portMAX_DELAY);
    Serial2.println(output);
    xSemaphoreGive(commsMutex);
  } else {
    Serial2.println(output);
  } 
  
  Serial.println("[CommsB] Sent to Node A: " + output);
}

void TaskCommsB(void *pvParameters) {

  // Clear any junk on the line from boot-up
  Serial2.println();
  vTaskDelay(pdMS_TO_TICKS(100));
  
  // Sync DEVICE_ID to Node A
  sendCommandToNodeA("set_id", "", -1, DEVICE_ID);

  static char incomingBuffer[1024];
  size_t incomingIdx = 0;

  while (true) {
    // 1. Check for incoming sensor data from Node A
    while (Serial2.available()) {
      char c = Serial2.read();
      if (c == '\n') {
        incomingBuffer[incomingIdx] = '\0';
        // Process complete JSON message
        StaticJsonDocument<512> doc;
        DeserializationError error = deserializeJson(doc, incomingBuffer);
        incomingIdx = 0; // Reset buffer
        if (!error) {
          String type = doc["type"].as<String>();
          
          if (type == "sensor_update") {
            UpdateMessage msg;
            msg.sensorIndex = doc["sensorIndex"];
            msg.weight = doc["weight"];
            msg.preLiftWeight = doc.containsKey("preLiftWeight") ? doc["preLiftWeight"].as<float>() : 0.0f;
            msg.delta = doc.containsKey("delta") ? doc["delta"].as<float>() : 0.0f;
            String evStr = doc["event"] | "";
            strncpy(msg.event, evStr.c_str(), sizeof(msg.event) - 1);
            msg.event[sizeof(msg.event) - 1] = '\0';
            String actStr = doc["action"] | "";
            strncpy(msg.action, actStr.c_str(), sizeof(msg.action) - 1);
            msg.action[sizeof(msg.action) - 1] = '\0';
            msg.isTare = doc["isTare"];
            msg.isBootSync = doc["isBootSync"];
            msg.timestamp = doc["timestamp"];
            msg.seq = doc.containsKey("seq") ? doc["seq"].as<uint32_t>() : nextSeq();
            
            if (doc.containsKey("name")) {
              String name = doc["name"].as<String>();
              name.toCharArray(materialNames[msg.sensorIndex], 32);
            }
            
            xSemaphoreTake(stateMutex, portMAX_DELAY);
            currentWeight[msg.sensorIndex] = msg.weight;
            xSemaphoreGive(stateMutex);

            // Send to Network Task via queue with bounded timeout to prevent lockup
            if (xQueueSend(eventQueue, &msg, pdMS_TO_TICKS(100)) != pdTRUE) {
              Serial.println("[CommsB] Warning: Network eventQueue full, dropped oldest event.");
            }
            Serial.printf("[CommsB] Received weight update for sensorIndex %d: %.1f\n", msg.sensorIndex, msg.weight);
          }
          else if (type == "mqtt_publish") {
            String topicType = doc["topic"].as<String>();
            String payload = doc["payload"].as<String>();
            char topic[100];
            if (topicType == "data") {
              sprintf(topic, TOPIC_DATA, DEVICE_ID.c_str());
            } else {
              sprintf(topic, TOPIC_COMMAND, DEVICE_ID.c_str());
            }
            if (mqttClient.connected()) {
              mqttClient.publish(topic, payload.c_str());
              Serial.println("[CommsB] Published relayed MQTT msg to " + String(topic));
            } else {
              enqueueMqttPublish(topic, payload.c_str());
              Serial.println("[CommsB] Enqueued relayed MQTT msg to " + String(topic));
            }
          } else if (type == "trigger_buzzer") {
            int toneId = doc.containsKey("tone") ? doc["tone"].as<int>() : TONE_LONG_ALERT;
            startTone(toneId);
            Serial.printf("[CommsB] Triggered Buzzer from Node A: Tone %d\n", toneId);
          } else if (type == "stop_buzzer") {
            stopTone();
            Serial.println("[CommsB] Stopped Buzzer from Node A");
          } else if (type == "request_sync") {
            Serial.println("[CommsB] Node A requested sync. Sending state.");
            sendCommandToNodeA("set_id", "", -1, DEVICE_ID);
            vTaskDelay(pdMS_TO_TICKS(50));
            if (isProvisioning()) {
              sendCommandToNodeA("ui", "show_provisioning", -1, "");
            } else if (WiFi.status() == WL_CONNECTED) {
              sendCommandToNodeA("ui", "hide_provisioning", -1, "");
              vTaskDelay(pdMS_TO_TICKS(50));
              Preferences prefs;
              prefs.begin("wifi", true);
              String savedSSID = prefs.getString("ssid", WiFi.SSID());
              prefs.end();
              String payload = "{\"connected\":true,\"ssid\":\"" + savedSSID + "\"}";
              StaticJsonDocument<256> statDoc;
              statDoc["cmd"] = "ui";
              statDoc["action"] = "wifi_status";
              statDoc["connected"] = true;
              statDoc["ssid"] = savedSSID;
              statDoc["id"] = payload;
              String outStr;
              serializeJson(statDoc, outStr);
              if (commsMutex != NULL) {
                xSemaphoreTake(commsMutex, portMAX_DELAY);
                Serial2.println(outStr);
                xSemaphoreGive(commsMutex);
              } else {
                Serial2.println(outStr);
              }
            } else {
              StaticJsonDocument<256> statDoc;
              statDoc["cmd"] = "ui";
              statDoc["action"] = "wifi_status";
              statDoc["connected"] = false;
              statDoc["id"] = "{\"connected\":false}";
              String outStr;
              serializeJson(statDoc, outStr);
              if (commsMutex != NULL) {
                xSemaphoreTake(commsMutex, portMAX_DELAY);
                Serial2.println(outStr);
                xSemaphoreGive(commsMutex);
              } else {
                Serial2.println(outStr);
              }
            }
            vTaskDelay(pdMS_TO_TICKS(50));
            sendCommandToNodeA("presence", isKitchenOccupied ? "occupied" : "empty", -1, "");
          }
        }
      } else if (c != '\r') {
        if (incomingIdx < sizeof(incomingBuffer) - 1) {
          incomingBuffer[incomingIdx++] = c;
        } else {
          incomingIdx = 0; // Overflow guard
        }
      }
    }
    
    // Slight delay to prevent tight polling
    vTaskDelay(10 / portTICK_PERIOD_MS);
  }
}
