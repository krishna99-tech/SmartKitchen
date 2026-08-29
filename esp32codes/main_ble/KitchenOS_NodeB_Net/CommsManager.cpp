#include "CommsManager.h"
#include "State.h"
#include "Config.h"
#include <ArduinoJson.h>
#include "StorageManager.h"

void sendCommandToNodeA(String cmd, String action, int sensorId, String id) {
  StaticJsonDocument<128> doc;
  doc["cmd"] = cmd;
  if (action != "") doc["action"] = action;
  if (sensorId != -1) doc["sensor"] = sensorId;
  if (id != "") doc["id"] = id;
  
  String output;
  serializeJson(doc, output);
  Serial2.println(output);
  Serial.println("[CommsB] Sent to Node A: " + output);
}

void TaskCommsB(void *pvParameters) {
  // Initialize Serial2 for Inter-ESP Comms
  // RX: 16, TX: 17
  Serial2.begin(115200, SERIAL_8N1, 16, 17);
  Serial.println("[CommsB] Serial2 started on pins 16(RX) & 17(TX)");

  // Sync DEVICE_ID to Node A
  sendCommandToNodeA("set_id", "", -1, DEVICE_ID);

  String incomingData = "";

  while (true) {
    // 1. Check for incoming sensor data from Node A
    while (Serial2.available()) {
      char c = Serial2.read();
      if (c == '\n') {
        // Process complete JSON message
        StaticJsonDocument<256> doc;
        DeserializationError error = deserializeJson(doc, incomingData);
        if (!error) {
          String type = doc["type"].as<String>();
          
          if (type == "sensor_update") {
            UpdateMessage msg;
            msg.sensorIndex = doc["sensorIndex"];
            msg.weight = doc["weight"];
            msg.isTare = doc["isTare"];
            msg.isBootSync = doc["isBootSync"];
            msg.timestamp = doc["timestamp"];
            msg.seq = nextSeq();
            
            if (doc.containsKey("name")) {
              String name = doc["name"].as<String>();
              name.toCharArray(materialNames[msg.sensorIndex], 32);
            }
            
            xSemaphoreTake(stateMutex, portMAX_DELAY);
            currentWeight[msg.sensorIndex] = msg.weight;
            xSemaphoreGive(stateMutex);

            // Send to Network Task via queue
            xQueueSend(eventQueue, &msg, portMAX_DELAY);
            Serial.printf("[CommsB] Received weight update for sensor %d: %.1f\n", msg.sensorIndex, msg.weight);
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
            }
          }
        }
        incomingData = ""; // Reset buffer
      } else {
        incomingData += c;
      }
    }
    
    // Slight delay to prevent tight polling
    vTaskDelay(10 / portTICK_PERIOD_MS);
  }
}
