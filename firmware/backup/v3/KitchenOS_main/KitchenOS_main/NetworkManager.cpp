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

  StaticJsonDocument<512> doc;
  if (deserializeJson(doc, message)) return;

  String action = doc["action"] | "";

  if (action.startsWith("calib_start_")) {
    int sIdx = action.substring(12).toInt();
    if (sIdx < 0 || sIdx >= activeScaleCount) return;
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    calibrationActive[sIdx] = true;
    calibratingScaleIndex = sIdx;
    xSemaphoreGive(stateMutex);
    setUIState(UI_CALIBRATING, 0);
    publishCalibrationStatus("calibration_started", sIdx);
  } else if (action.startsWith("calib_tare_")) {
    int sIdx = action.substring(11).toInt();
    if (sIdx < 0 || sIdx >= activeScaleCount) return;
    bool ready = false;
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    if (calibrationActive[sIdx]) {
      ready = multiScale.wait_ready_timeout(2000);
      if (ready) {
        multiScale.tare(sIdx);
        tareOffset[sIdx] = multiScale.get_offset(sIdx);
        isTared[sIdx] = true;
      }
    }
    xSemaphoreGive(stateMutex);
    publishCalibrationStatus(ready ? "calibration_tared" : "calibration_error", sIdx);
  } else if (action.startsWith("calib_confirm_")) {
    const int prefixLength = 14;
    int separator = action.indexOf('_', prefixLength);
    if (separator < 0) return;
    int sIdx = action.substring(prefixLength, separator).toInt();
    float knownGrams = action.substring(separator + 1).toFloat();
    if (sIdx < 0 || sIdx >= activeScaleCount || knownGrams <= 0.0f) return;
    float newFactor = 0.0f;
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    if (calibrationActive[sIdx] && multiScale.wait_ready_timeout(2000)) {
      float readings[NUM_SCALES] = {0};
      multiScale.get_units(readings, 15);
      float measured = readings[sIdx];
      if (isfinite(measured) && measured > 0.0f) {
        newFactor = multiScale.get_scale(sIdx) * (measured / knownGrams);
        if (isfinite(newFactor) && newFactor > 0.0f) {
          calibration_factors[sIdx] = newFactor;
          multiScale.set_scale(sIdx, newFactor);
          saveStateToEEPROM();
        } else {
          newFactor = 0.0f;
        }
      }
    }
    xSemaphoreGive(stateMutex);
    if (newFactor > 0.0f) {
      setUIState(UI_CALIBRATION_DONE, 0);
      publishCalibrationStatus("calibration_complete", sIdx, newFactor);
    } else {
      publishCalibrationStatus("calibration_error", sIdx);
    }
  } else if (action.startsWith("calib_finish_")) {
    int sIdx = action.substring(13).toInt();
    if (sIdx < 0 || sIdx >= activeScaleCount) return;
    bool finished = false;
    float readings[NUM_SCALES] = {0};
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    if (calibrationActive[sIdx] && multiScale.wait_ready_timeout(2000)) {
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

  // ─────────────────────────────────────────────────────────────────────────
  // pair_confirm
  // ─────────────────────────────────────────────────────────────────────────
  if (action == "pair_confirm") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    activeScaleCount = NUM_SCALES; // Force all 3 sensors to initialize
    int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN };
    multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);
    String name = doc["d0_name"] | "Sensor";
    name.toCharArray(materialName, 32);

    // Store names for ALL 6 slots (limits ignored — backend-only)
    for (int i = 0; i < 6; i++) {
      String keyName = "d" + String(i) + "_name";
      String sn = doc[keyName] | String("Sensor " + String(i));
      sn.toCharArray(materialNames[i], 32);
      Serial.printf("[PAIR] Slot %d → '%s'\n", i, materialNames[i]);
    }
    for (int i = activeScaleCount; i < NUM_SCALES; i++) {
      isTared[i] = false;
    }

    isPaired = true;
    lastActivityTime = millis();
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

  // ─────────────────────────────────────────────────────────────────────────
  // tare / tare0 / tare1 / tare2
  // ─────────────────────────────────────────────────────────────────────────
  else if (action.startsWith("tare_d")) {
    int sIdx = 0;
    if (action.length() > 6) {
      sIdx = action.substring(6).toInt(); // Handles "tare_d2"
    }
    if (sIdx < 0 || sIdx >= activeScaleCount) sIdx = 0;

    // Must take stateMutex during hardware communication to prevent race
    // condition with SensorManager bit-banging on the same HX711 bus!
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool hx711_ok = multiScale.wait_ready_timeout(2000);
    if (hx711_ok) {
      multiScale.tare(sIdx);
      tareOffset[sIdx] = multiScale.get_offset(sIdx);
    }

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

    UpdateMessage msg;
    msg.sensorIndex  = sIdx;
    msg.weight       = 0.0;
    time_t now; time(&now);
    msg.timestamp    = now;
    msg.isTare       = true;
    msg.isBootSync   = false;
    msg.seq          = nextSeq();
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

  // ─────────────────────────────────────────────────────────────────────────
  // alert
  // ─────────────────────────────────────────────────────────────────────────
  else if (action == "alert") {
    String msg = doc["message"] | "Cloud Alert!";
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    msg.toCharArray(cloudAlertMessage, 128);
    xSemaphoreGive(stateMutex);
    setUIState(UI_CLOUD_ALERT, 10000);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // sync
  // ─────────────────────────────────────────────────────────────────────────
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

  // ─────────────────────────────────────────────────────────────────────────
  // update_dashboard  (backend → ESP, one message per sensor after consumption)
  // ─────────────────────────────────────────────────────────────────────────
  else if (action == "update_dashboard") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);

    // The backend sends the material name in "materialName"
    String matName = doc["materialName"] | "";
    matName.toCharArray(materialName, 32);

    float incomingConsumed = doc["lastConsumedWeight"] | 0.0;
    oledLastConsumedWeight = incomingConsumed;

    String day     = doc["lastConsumedDay"]  | "--";
    String timeStr = doc["lastConsumedTime"] | "--:--";

    // ── Resolve which display slot to update ─────────────────────────────
    // Strategy 1 (preferred): match material name against configured names.
    // Strategy 2 (fallback):  use the sensorIndex the backend provided.
    // This makes the display correct even if the backend's sensorIndex and
    // the ESP's physical pin order ever diverge.
    int resolvedIdx = -1;
    for (int i = 0; i < NUM_SCALES; ++i) {
      if (strlen(materialNames[i]) > 0 &&
          strcmp(materialNames[i], matName.c_str()) == 0) {
        resolvedIdx = i;
        break;
      }
    }

    int sIdx = doc["sensorIndex"] | -1;

    if (resolvedIdx >= 0) {
      lastConsumedWeights[resolvedIdx] = incomingConsumed;
      Serial.printf("[DASH] name-match  slot=%d name='%s' consumed=%.1fg\n",
                    resolvedIdx, materialNames[resolvedIdx], incomingConsumed);
    } else if (sIdx >= 0 && sIdx < NUM_SCALES) {
      lastConsumedWeights[sIdx] = incomingConsumed;
      Serial.printf("[DASH] idx-fallback slot=%d consumed=%.1fg\n",
                    sIdx, incomingConsumed);
    } else {
      Serial.printf("[DASH] WARNING: cannot map materialName='%s' to any slot!\n",
                    matName.c_str());
    }

    day.toCharArray(oledLastConsumedDay, 10);
    timeStr.toCharArray(oledLastConsumedTime, 10);

    // If the message also carries fresh labels, stay paired and refresh config
    const JsonVariant& labels = doc["labels"];
    if (!labels.isNull() && labels.is<JsonArray>() && labels.size() > 0) {
      isPaired = true;
      lastActivityTime = millis();
      saveConfigToSPIFFS();
    }

    xSemaphoreGive(stateMutex);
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
          Serial.println("\nNTP sync failed! Retrying Wi-Fi connection...");
          WiFi.disconnect();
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
          StaticJsonDocument<256> liveDoc;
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

          StaticJsonDocument<256> pub;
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
