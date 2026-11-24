#include "NetworkManager.h"
#include "State.h"
#include "Config.h"

#include "StorageManager.h"
#include "BleProvisioning.h"
#include <WiFi.h>
#include "FleetProvisioning.h"
#include <ArduinoJson.h>
#include <Preferences.h>
#include "CommsManager.h"
#include "BuzzerManager.h"

QueueHandle_t mqttPublishQueue = NULL;

bool enqueueMqttPublish(const char* topic, const char* payload) {
    if (mqttPublishQueue == NULL) {
        mqttPublishQueue = xQueueCreate(10, sizeof(MqttPublishMsg));
    }
    MqttPublishMsg msg;
    strncpy(msg.topic, topic, sizeof(msg.topic) - 1);
    msg.topic[sizeof(msg.topic) - 1] = '\0';
    
    strncpy(msg.payload, payload, sizeof(msg.payload) - 1);
    msg.payload[sizeof(msg.payload) - 1] = '\0';
    
    return xQueueSend(mqttPublishQueue, &msg, 0) == pdTRUE;
}

void beepBuzzerTask(void* pvParameters) {
  startTone(TONE_LONG_ALERT); // Tone 1: Long duration alert sound (2500ms)
  vTaskDelete(NULL);
}

void mqttCallback(char* topic, uint8_t* payload, unsigned int length) {
  if (length == 0 || length >= 4096) return;
  static char messageBuf[4096];
  memcpy(messageBuf, payload, length);
  messageBuf[length] = '\0';
  String message = String(messageBuf);
  Serial.printf("Received topic: %s\n", topic);

  if (!hasPermanentCerts()) {
    if (handleProvisioningCallback(String(topic), message)) {
      return;
    }
  }

  StaticJsonDocument<2048> doc;
  if (deserializeJson(doc, message)) return;

  String action = doc["action"] | "";
  if (action != "") {
    // Forward the action and full JSON message to Node A for hardware processing
    sendCommandToNodeA("mqtt_action", action, -1, message);

    // Keep Node B's material configuration in sync with Node A and Cloud
    if (action == "config_update" || action == "pair_confirm") {
      bool configChanged = false;
      xSemaphoreTake(stateMutex, portMAX_DELAY);
      isPaired = true;
      int parsedCount = doc["scaleCount"] | 0;

      // Standardized "materials" array with sensorIndex
      if (doc.containsKey("materials") && doc["materials"].is<JsonArray>()) {
        JsonArray matArr = doc["materials"].as<JsonArray>();
        if (parsedCount <= 0) parsedCount = matArr.size();
        for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
          int sIdx = i;
          String val = "";
          if (matArr[i].is<JsonObject>()) {
            JsonObject obj = matArr[i].as<JsonObject>();
            sIdx = obj.containsKey("sensorIndex") ? obj["sensorIndex"].as<int>() : (int)i;
            val = obj["name"] | obj["material"] | "";
          } else if (matArr[i].is<const char*>() || matArr[i].is<String>()) {
            val = matArr[i].as<String>();
          }
          if (sIdx >= 0 && sIdx < NUM_SCALES && val.length() > 0) {
            strncpy(materialNames[sIdx], val.c_str(), 31);
            materialNames[sIdx][31] = '\0';
            configChanged = true;
          }
        }
      }

      if (parsedCount > 0 && parsedCount <= NUM_SCALES) {
        activeScaleCount = parsedCount;
        configChanged = true;
      }

      xSemaphoreGive(stateMutex);
      if (configChanged) {
        saveConfigToSPIFFS();
        saveStateToEEPROM();
        Serial.printf("[CommsB] Synced activeScaleCount=%d and materials to storage.\n", activeScaleCount);
      }
    }

    // If it's an active limit alert (not a clear command), trigger the buzzer; clear command silences it
    if (action == "alert") {
      String altMsg = doc["message"] | "";
      if (altMsg.length() > 0 && altMsg != "clear") {
        startTone(TONE_LONG_ALERT); // Tone 1: Long duration alert sound (5000ms)
      } else if (altMsg == "clear") {
        stopTone();
      }
    }
  }


}

// =============================================================================
// TaskNetwork – WiFi + MQTT + event publishing
// =============================================================================
void TaskNetwork(void* pvParameters) {
  unsigned long lastWifiAttempt = 0;
  bool timeSynced = false;

  Preferences prefs;
  prefs.begin("wifi", true);
  String ssid = prefs.getString("ssid", "");
  String pass = prefs.getString("pass", "");
  prefs.end();

  if (ssid.length() > 0) {
    Serial.printf("Connecting to saved SSID: %s\n", ssid.c_str());
    WiFi.mode(WIFI_STA);
    WiFi.setAutoReconnect(true);
    if (pass.length() > 0) {
      WiFi.begin(ssid.c_str(), pass.c_str());
    } else {
      WiFi.begin(ssid.c_str());
    }
    lastWifiAttempt = millis();
    
    // Ensure Node A has the ID and isn't stuck on the provisioning screen
    sendCommandToNodeA("set_id", "", -1, DEVICE_ID);
    vTaskDelay(pdMS_TO_TICKS(50));
    sendCommandToNodeA("ui", "hide_provisioning", -1, "");
  } else {
    Serial.println("No saved Wi-Fi credentials. Enter BLE provisioning mode.");
    startProvisioning();
  }

  while (true) {
    if (isProvisioning()) {
      vTaskDelay(pdMS_TO_TICKS(100));
      continue;
    }

    static int lastReportedWifiState = -1;
    static unsigned long lastWifiHeartbeat = 0;
    bool currentWifiState = (WiFi.status() == WL_CONNECTED);
    // Send status on change or as failsafe heartbeat every 5 seconds for responsive UI icon sync
    if ((int)currentWifiState != lastReportedWifiState || (millis() - lastWifiHeartbeat > 5000)) {
      lastReportedWifiState = (int)currentWifiState;
      lastWifiHeartbeat = millis();
      String activeSSID = ssid.length() > 0 ? ssid : WiFi.SSID();
      StaticJsonDocument<256> statDoc;
      statDoc["cmd"] = "ui";
      statDoc["action"] = "wifi_status";
      statDoc["connected"] = currentWifiState;
      statDoc["ssid"] = currentWifiState ? activeSSID : "";
      statDoc["id"] = currentWifiState ? ("{\"connected\":true,\"ssid\":\"" + activeSSID + "\"}") : "{\"connected\":false}";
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

    if (!currentWifiState) {
      if (ssid.length() == 0) {
        if (!isProvisioning()) {
          Serial.println("[WiFi] No saved credentials. Starting BLE provisioning...");
          startProvisioning();
        }
      } else {
        // Saved credentials exist: active search & retry periodically without falling back to BLE mode
        if (millis() - lastWifiAttempt > 10000) {
          Serial.printf("[WiFi] Active search & reconnecting to %s...\n", ssid.c_str());
          WiFi.disconnect();
          WiFi.mode(WIFI_STA);
          WiFi.setAutoReconnect(true);
          vTaskDelay(pdMS_TO_TICKS(50));
          if (pass.length() > 0) {
            WiFi.begin(ssid.c_str(), pass.c_str());
          } else {
            WiFi.begin(ssid.c_str());
          }
          lastWifiAttempt = millis();
        }
      }
      timeSynced = false;
    } else {
      static bool certsConfigured = false;
      if (!certsConfigured) {
        wifiClient.setCACert(AWS_ROOT_CA);

        static String permCert, permKey;
        if (hasPermanentCerts()) {
          Serial.println("Loading permanent certificates from SPIFFS...");
          loadPermanentCerts(permCert, permKey);
          wifiClient.setCertificate(permCert.c_str());
          wifiClient.setPrivateKey(permKey.c_str());
        } else {
          Serial.println("No permanent certs found! Connecting with Claim Certificate for Provisioning...");
          wifiClient.setCertificate(CLAIM_CERT);
          wifiClient.setPrivateKey(CLAIM_KEY);
        }

        mqttClient.setServer(AWS_IOT_ENDPOINT, 8883);
        mqttClient.setCallback(mqttCallback);
        mqttClient.setBufferSize(4096);
        certsConfigured = true;

        // Initiate background NTP sync
        configTime(19800, 0, "pool.ntp.org", "time.nist.gov");
      }

      if (!timeSynced) {
        time_t now = time(nullptr);
        if (now >= 1600000000) {
          timeSynced = true;
          Serial.println("\n[NTP] Time synced successfully!");
        }
      }

      if (!mqttClient.connected()) {
        static unsigned long lastMqttAttempt = 0;
        if (millis() - lastMqttAttempt > 5000) {
          lastMqttAttempt = millis();
          if (mqttClient.connect(DEVICE_ID.c_str())) {
            Serial.println("MQTT Connected");
            mqttClient.setBufferSize(4096);
            if (!hasPermanentCerts()) {
              subscribeToProvisioningTopics(mqttClient);
            } else {
              char topicBuf[100];
              sprintf(topicBuf, TOPIC_COMMAND, DEVICE_ID.c_str());
              mqttClient.subscribe(topicBuf);

              // Request config sync from Cloud Brain upon connecting
              char topicData[100];
              sprintf(topicData, TOPIC_DATA, DEVICE_ID.c_str());
              String connectPayload = "{\"device\":\"" + DEVICE_ID + "\",\"eventType\":\"connected\"}";
              mqttClient.publish(topicData, connectPayload.c_str());
              Serial.println("[MQTT] Sent connected event to cloud for config sync.");
            }
          } else {
            Serial.print("MQTT Connect failed, state=");
            Serial.print(mqttClient.state());
            Serial.println(". Will retry in 5 seconds in background...");
          }
        }
      } else {
        mqttClient.loop();

        if (!hasPermanentCerts()) {
          performProvisioningStep(mqttClient);
          vTaskDelay(pdMS_TO_TICKS(100));
          continue; // Skip normal publishing logic during provisioning
        }

        // ── Drain the event queue and publish each event ──────────────────
        UpdateMessage msg;
        while (xQueueReceive(eventQueue, &msg, 0) == pdPASS) {
          // Include the configured material name for the sensor slot
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          char nameBuf[32];
          if (msg.sensorIndex < NUM_SCALES && strlen(materialNames[msg.sensorIndex]) > 0 &&
              strncmp(materialNames[msg.sensorIndex], "Sensor ", 7) != 0) {
            strcpy(nameBuf, materialNames[msg.sensorIndex]);
          } else {
            snprintf(nameBuf, sizeof(nameBuf), "Material%d", msg.sensorIndex + 1);
          }
          xSemaphoreGive(stateMutex);

          StaticJsonDocument<512> pub;
          pub["device"]      = DEVICE_ID.c_str();
          pub["sensorIndex"] = msg.sensorIndex;
          pub["name"]        = nameBuf;   // <<< send name so backend can always resolve
          pub["weight"]      = msg.weight;
          pub["seq"]         = msg.seq;
          pub["occupied"]    = isKitchenOccupied;

          time_t ntpNow = time(nullptr);
          if (ntpNow >= 1600000000) {
            pub["timestamp"] = (long)ntpNow;
          } else if ((long)msg.timestamp >= 1600000000) {
            pub["timestamp"] = (long)msg.timestamp;
          }

          if (strlen(msg.event) > 0) {
            pub["event"] = msg.event;
          } else if (msg.isTare) {
            pub["event"] = "tare";
          } else if (msg.isBootSync) {
            pub["event"] = "boot_sync";
          }

          if (strlen(msg.action) > 0) {
            pub["action"] = msg.action;
          }
          if (msg.preLiftWeight > 0.0f) {
            pub["preLiftWeight"] = msg.preLiftWeight;
          }
          if (msg.delta > 0.0f) {
            pub["delta"] = msg.delta;
          }

          char jsonBuffer[1024];
          serializeJson(pub, jsonBuffer);
          char topicBuf[100];
          sprintf(topicBuf, TOPIC_DATA, DEVICE_ID.c_str());
          bool ok = mqttClient.publish(topicBuf, jsonBuffer);
          Serial.printf("[MQTT] Published sensorIndex=%d name='%s' weight=%.1f seq=%u isTare=%d isBootSync=%d ok=%d\n",
                        msg.sensorIndex, nameBuf, msg.weight, msg.seq,
                        (int)msg.isTare, (int)msg.isBootSync, (int)ok);
        }

        // ── Drain generic MQTT publish queue ──────────────────
        if (mqttPublishQueue != NULL) {
          MqttPublishMsg pMsg;
          while (xQueueReceive(mqttPublishQueue, &pMsg, 0) == pdPASS) {
            bool ok = mqttClient.publish(pMsg.topic, pMsg.payload);
            Serial.printf("[MQTT] Raw publish topic=%s ok=%d payload=%s\n", pMsg.topic, (int)ok, pMsg.payload);
          }
        }
      }
    }
    vTaskDelay(pdMS_TO_TICKS(50));
  }
}
