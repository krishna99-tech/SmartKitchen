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

static void publishCalibrationStatus(const char* eventName, int scaleIdx, float factor = 0.0f) {
  StaticJsonDocument<256> status;
  status["device"] = DEVICE_ID.c_str();
  status["event"] = eventName;
  status["sensorIndex"] = scaleIdx;
  if (factor > 0.0f) status["factor"] = factor;
  char payload[256];
  serializeJson(status, payload);
  char topic[100];
  sprintf(topic, TOPIC_DATA, DEVICE_ID.c_str());
  mqttClient.publish(topic, payload);
}

void mqttCallback(char* topic, uint8_t* payload, unsigned int length) {
  char* payloadStr = new char[length + 1];
  memcpy(payloadStr, payload, length);
  payloadStr[length] = '\0';
  String message = String(payloadStr);
  delete[] payloadStr;
  Serial.printf("Received topic: %s\n", topic);

  if (!hasPermanentCerts()) {
    if (handleProvisioningCallback(String(topic), message)) {
      return;
    }
  }

  StaticJsonDocument<1024> doc;
  if (deserializeJson(doc, message)) return;

  String action = doc["action"] | "";
  if (action != "") {
    // Forward the action and full JSON message to Node A for hardware processing
    sendCommandToNodeA("mqtt_action", action, -1, message);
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
    WiFi.begin(ssid.c_str(), pass.c_str());
    lastWifiAttempt = millis();
  } else {
    Serial.println("No saved Wi-Fi credentials. Enter BLE provisioning mode.");
    startProvisioning();
  }

  while (true) {
    if (isProvisioning()) {
      vTaskDelay(pdMS_TO_TICKS(100));
      continue;
    }

    if (WiFi.status() != WL_CONNECTED) {
      if (millis() - lastWifiAttempt > 15000 || lastWifiAttempt == 0) {
        // Reload credentials in case they changed during BLE provisioning
        Preferences prefs;
        prefs.begin("wifi", true);
        ssid = prefs.getString("ssid", "");
        pass = prefs.getString("pass", "");
        prefs.end();

        if (ssid.length() > 0) {
          Serial.println("WiFi reconnecting using saved credentials...");
          WiFi.disconnect();
          WiFi.begin(ssid.c_str(), pass.c_str());
        }
        lastWifiAttempt = millis();
        timeSynced = false;
      }
    } else {
      if (!timeSynced) {
        Serial.print("Syncing time via NTP");
        configTime(19800, 0, "pool.ntp.org", "time.nist.gov");
        time_t now = time(nullptr);
        int retries = 0;
        while (now < 1600000000 && retries < 30) { // 15s timeout
          vTaskDelay(pdMS_TO_TICKS(500));
          Serial.print(".");
          now = time(nullptr);
          retries++;
        }
        
        if (now < 1600000000) {
          Serial.println("\nNTP sync failed! Retrying in 5s...");
          vTaskDelay(pdMS_TO_TICKS(5000));
          continue;
        }

        Serial.println("\nTime synced!");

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

        timeSynced = true;
      }

      if (!mqttClient.connected()) {
        if (mqttClient.connect(DEVICE_ID.c_str())) {
          Serial.println("MQTT Connected");
          if (!hasPermanentCerts()) {
            subscribeToProvisioningTopics(mqttClient);
          } else {
            char topicBuf[100];
            sprintf(topicBuf, TOPIC_COMMAND, DEVICE_ID.c_str());
            mqttClient.subscribe(topicBuf);
          }
        } else {
          Serial.print("MQTT Connect failed, state=");
          Serial.print(mqttClient.state());
          Serial.println(". Retrying in 5 seconds...");
          vTaskDelay(pdMS_TO_TICKS(5000));
        }
      } else {
        mqttClient.loop();

        if (!hasPermanentCerts()) {
          performProvisioningStep(mqttClient);
          vTaskDelay(pdMS_TO_TICKS(100));
          continue; // Skip normal publishing logic during provisioning
        }

        // ── Live weight broadcast (250 ms interval) ──────────────────────
        static unsigned long lastLivePublish = 0;
        if (millis() - lastLivePublish >= 250) {
          lastLivePublish = millis();
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          StaticJsonDocument<512> liveDoc;
          for (int i = 0; i < NUM_SCALES; i++) {
            liveDoc["m" + String(i)] = currentWeight[i];
          }
          char liveBuf[256];
          serializeJson(liveDoc, liveBuf);
          char liveTopic[100];
          sprintf(liveTopic, "kitchen/live/%s", DEVICE_ID.c_str());
          mqttClient.publish(liveTopic, liveBuf);
          xSemaphoreGive(stateMutex);
        }

        // ── Drain the event queue and publish each event ──────────────────
        UpdateMessage msg;
        while (xQueueReceive(eventQueue, &msg, 0) == pdPASS) {
          // Include the configured material name for the sensor slot
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          char nameBuf[32];
          if (msg.sensorIndex < NUM_SCALES && strlen(materialNames[msg.sensorIndex]) > 0) {
            strcpy(nameBuf, materialNames[msg.sensorIndex]);
          } else {
            strcpy(nameBuf, materialName);  // legacy single-name fallback
          }
          xSemaphoreGive(stateMutex);

          StaticJsonDocument<512> pub;
          pub["device"]      = DEVICE_ID.c_str();
          pub["sensor"]      = "d" + String(msg.sensorIndex);
          pub["name"]        = nameBuf;   // <<< send name so backend can always resolve
          pub["weight"]      = msg.weight;
          pub["seq"]         = msg.seq;

          long ts = (long)msg.timestamp;
          if (ts < 1600000000) {
            ts = (long)time(nullptr);
          }
          pub["timestamp"] = ts;

          if (msg.isTare) {
            pub["event"] = "tare";
          } else if (msg.isBootSync) {
            pub["event"] = "boot_sync";
          }

          char jsonBuffer[256];
          serializeJson(pub, jsonBuffer);
          char topicBuf[100];
          sprintf(topicBuf, TOPIC_DATA, DEVICE_ID.c_str());
          bool ok = mqttClient.publish(topicBuf, jsonBuffer);
          Serial.printf("[MQTT] Published sensor=d%d name='%s' weight=%.1f seq=%u isTare=%d isBootSync=%d ok=%d\n",
                        msg.sensorIndex, nameBuf, msg.weight, msg.seq,
                        (int)msg.isTare, (int)msg.isBootSync, (int)ok);
        }
      }
    }
    vTaskDelay(pdMS_TO_TICKS(50));
  }
}
