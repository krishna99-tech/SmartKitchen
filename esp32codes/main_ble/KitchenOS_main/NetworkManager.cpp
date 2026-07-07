#include "NetworkManager.h"
#include "State.h"
#include "Config.h"
#include "DisplayManager.h"
#include "StorageManager.h"
#include "BleProvisioning.h"
#include <WiFi.h>
#include "FleetProvisioning.h"
#include <ArduinoJson.h>
#include <Preferences.h>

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

  StaticJsonDocument<512> doc;
  if (deserializeJson(doc, message)) return;

  String action = doc["action"] | "";

  if (action == "pair_confirm") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    String name = doc["d0_name"] | "Sensor";
    name.toCharArray(materialName, 32);
    dailyLimit = doc["d0_limit"] | 25.0;
    
    for (int i=0; i<6; i++) {
      String keyName = "d" + String(i) + "_name";
      String keyLimit = "d" + String(i) + "_limit";
      String sn = doc[keyName] | String("Sensor " + String(i));
      sn.toCharArray(materialNames[i], 32);
      dailyLimits[i] = doc[keyLimit] | 0.0;
    }

    isPaired = true;
    saveConfigToSPIFFS();
    saveStateToEEPROM();
    xSemaphoreGive(stateMutex);

    setUIState(UI_PAIR_CONFIRM, 5000); 

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "paired";
    char topicBuf[100];
    sprintf(topicBuf, TOPIC_COMMAND, DEVICE_ID.c_str());
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "tare") {
    // Must take stateMutex during hardware communication to prevent race condition with SensorManager bit-banging!
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool hx711_ok = scale.wait_ready_timeout(2000);
    if (hx711_ok) {
      scale.tare();
      tareOffset = scale.get_offset();
    }
    
    currentWeight = 0.0;
    lastStableWeight = 0.0;
    oledLastConsumedWeight = 0.0;
    strcpy(oledLastConsumedDay, "--");
    strcpy(oledLastConsumedTime, "--:--");
    for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[i] = 0.0;
    historyIndex = 0;
    isTared = true;
    
    saveStateToEEPROM();
    
    UpdateMessage msg;
    msg.sensorIndex = 0;
    msg.weight = 0.0;
    time_t now; time(&now);
    msg.timestamp = now;
    msg.isTare = true;
    msg.isBootSync = false;
    msg.seq = nextSeq();
    xQueueSend(eventQueue, &msg, portMAX_DELAY);
    
    xSemaphoreGive(stateMutex);

    setUIState(UI_TARE_COMPLETE, 5000);

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "tared";
    char topicBuf[100];
    sprintf(topicBuf, TOPIC_COMMAND, DEVICE_ID.c_str());
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "sync") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    saveConfigToSPIFFS();
    saveStateToEEPROM();
    xSemaphoreGive(stateMutex);

    setUIState(UI_NORMAL);

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "synced";
    char topicBuf[100];
    sprintf(topicBuf, TOPIC_COMMAND, DEVICE_ID.c_str());
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "update_dashboard") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
      String matName = doc["materialName"] | "Sensor";
      matName.toCharArray(materialName, 32);
        oledLastConsumedWeight = doc["lastConsumedWeight"] | 0.0;
        String day = doc["lastConsumedDay"] | "--";
        String timeStr = doc["lastConsumedTime"] | "--:--";
        
        // Backward compatibility: If cloud sends old 'lastConsumedWeight', use it for slot 0
        lastConsumedWeights[0] = doc["d0_consumed"] | (doc["lastConsumedWeight"] | 0.0);
        
        for (int i=1; i<6; i++) {
          String keyName = "d" + String(i) + "_consumed";
          lastConsumedWeights[i] = doc[keyName] | 0.0;
        }
      
      day.toCharArray(oledLastConsumedDay, 10);
      timeStr.toCharArray(oledLastConsumedTime, 10);
    if (!isPaired) {
      isPaired = true;
      saveConfigToSPIFFS();
    }
    xSemaphoreGive(stateMutex);
  }
}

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
        while (now < 1600000000) { 
          vTaskDelay(pdMS_TO_TICKS(500));
          Serial.print(".");
          now = time(nullptr);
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
          // In a full blocking implementation, we would connect using CLAIM_CERT,
          // subscribe to $aws/certificates/create/json/accepted, publish empty JSON,
          // parse the response, save it via savePermanentCerts(), and reconnect.
          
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
        
        static unsigned long lastLivePublish = 0;
        if (millis() - lastLivePublish >= 250) {
           lastLivePublish = millis();
           xSemaphoreTake(stateMutex, portMAX_DELAY);
           StaticJsonDocument<256> liveDoc;
           liveDoc["m0"] = currentWeight;
           
           char liveBuf[256];
           serializeJson(liveDoc, liveBuf);
           char liveTopic[100];
           sprintf(liveTopic, "kitchen/live/%s", DEVICE_ID.c_str());
           mqttClient.publish(liveTopic, liveBuf);
           xSemaphoreGive(stateMutex);
        }
        
        UpdateMessage msg;
        while (xQueueReceive(eventQueue, &msg, 0) == pdPASS) {
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          char nameBuf[32]; strcpy(nameBuf, materialName);
          xSemaphoreGive(stateMutex);

          StaticJsonDocument<200> doc;
          doc["device"] = DEVICE_ID.c_str();
          doc["sensorIndex"] = msg.sensorIndex;
          doc["weight"] = msg.weight;
          doc["seq"] = msg.seq;
          
          long ts = (long)msg.timestamp;
          if (ts < 1600000000) {
            time_t now = time(nullptr);
            ts = (long)now;
          }
          doc["timestamp"] = ts;
          
          if (msg.isTare) {
            doc["event"] = "tare";
          } else if (msg.isBootSync) {
            doc["event"] = "boot_sync";
          }

          char jsonBuffer[256];
          serializeJson(doc, jsonBuffer);
          char topicBuf[100];
          sprintf(topicBuf, TOPIC_DATA, DEVICE_ID.c_str());
          bool ok = mqttClient.publish(topicBuf, jsonBuffer);
          Serial.printf("[MQTT] Published weight=%.1f seq=%u isTare=%d ok=%d\n",
                        msg.weight, msg.seq, (int)msg.isTare, (int)ok);
        }
      }
    }
    vTaskDelay(pdMS_TO_TICKS(50));
  }
}
