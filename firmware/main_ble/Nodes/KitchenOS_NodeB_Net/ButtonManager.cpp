#include "ButtonManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include <Preferences.h>
#include <SPIFFS.h>
#include <EEPROM.h>
#include <nvs_flash.h>
#include "CommsManager.h"
#include "NetworkManager.h" // Needed for MQTT publishing
#include "BuzzerManager.h"

void TaskButton(void* pvParameters) {
  pinMode(RESET_BTN_PIN, INPUT_PULLUP);
  pinMode(PIR_PIN, INPUT_PULLDOWN); // Internal pull-down for clean 0V baseline on AM312
  
  unsigned long pressTime = 0;
  bool isPressed = false;

  // --- AM312 PIR Sensor Hardware Timing & Debounce ---
  // Note: isKitchenOccupied is defined globally in State.h/.cpp
  isKitchenOccupied = false;
  unsigned long lastMotionTime = 0;
  const unsigned long KITCHEN_EMPTY_TIMEOUT_MS = 60000UL; // 1 minute vacancy timer
  const unsigned long PIR_WARMUP_MS = 15000UL;            // 15s AM312 thermal stabilization window on boot
  const unsigned long bootTime = millis();
  int consecutiveMotionSamples = 0; // Software glitch filter against Wi-Fi RF burst spikes

  while (true) {
    // ==========================================
    // 1. Reset Button Logic (Original)
    // ==========================================
    if (digitalRead(RESET_BTN_PIN) == LOW) {
      if (!isPressed) {
        isPressed = true;
        pressTime = millis();
        sendCommandToNodeA("ui", "wake", -1, ""); // Wake Node A display
      } else if (millis() - pressTime > 3000) {
        Serial.println("Reset button held! Erasing config and resetting...");
        startTone(TONE_FACTORY_RESET); // Tone 3: Factory reset confirmation audio
        
        sendCommandToNodeA("factory_reset", "", -1, "");
        sendCommandToNodeA("ui", "UI_EVENT", -1, "{\"message\":\"RESETTING...\"}");
        
        SPIFFS.begin(true);
        SPIFFS.remove("/config.json");
        SPIFFS.remove("/device_cert.pem");
        SPIFFS.remove("/device_key.pem");
        
        EEPROM.begin(EEPROM_SIZE);
        for (int i = 0; i < EEPROM_SIZE; i++) {
          EEPROM.write(i, 0);
        }
        EEPROM.commit();

        isPaired = false;
        activeScaleCount = 0;
        materialName[0] = '\0';
        for (int i = 0; i < NUM_SCALES; i++) {
          materialNames[i][0] = '\0';
        }

        
        Preferences prefs;
        prefs.begin("wifi", false);
        prefs.clear();
        prefs.end();

        WiFi.disconnect(true, true);
        delay(500);
        nvs_flash_erase();
        nvs_flash_init();
        
        vTaskDelay(pdMS_TO_TICKS(1500));
        ESP.restart();
      }
    } else {
      isPressed = false;
    }

    // ==========================================
    // 2. AM312 PIR Sensor Logic with RF Filter & Stuck/Floating Guard
    // ==========================================
    bool rawMotion = (digitalRead(PIR_PIN) == HIGH);
    bool sensorWarmedUp = (millis() - bootTime > PIR_WARMUP_MS);

    // Track how long PIR_PIN has been continuously HIGH without dropping LOW.
    // An AM312 mini PIR sensor latches HIGH for 2-3s then drops LOW for >= 2s.
    // If the pin stays continuously HIGH for > 20s, it is floating (unplugged) or stuck.
    static unsigned long highStartTime = 0;
    static bool pinStuckOrFloating = false;

    if (rawMotion) {
      if (highStartTime == 0) highStartTime = millis();
      if (millis() - highStartTime > 20000UL) {
        if (!pinStuckOrFloating) {
          pinStuckOrFloating = true;
          Serial.println("[PIR] Warning: PIR_PIN stuck HIGH > 20s! Pin floating or sensor unpopulated. Disabling occupancy.");
          if (isKitchenOccupied) {
            isKitchenOccupied = false;
            sendCommandToNodeA("presence", "empty", -1, "");
          }
        }
      }
    } else {
      highStartTime = 0;
      if (pinStuckOrFloating) {
        pinStuckOrFloating = false;
        Serial.println("[PIR] PIR_PIN restored to LOW baseline.");
      }
    }

    // Multi-sample glitch filter: require 2 consecutive HIGH readings (200ms)
    // Real human motion on AM312 latches HIGH for ~2300ms, while Wi-Fi RF spikes last < 50ms
    if (rawMotion && sensorWarmedUp && !pinStuckOrFloating) {
      if (consecutiveMotionSamples < 2) {
        consecutiveMotionSamples++;
      }
    } else {
      consecutiveMotionSamples = 0;
    }

    bool verifiedMotion = (consecutiveMotionSamples >= 2);
    static bool prevVerifiedMotion = false;
    static unsigned long lastWakeSentTime = 0;
    bool motionRisingEdge = (verifiedMotion && !prevVerifiedMotion);
    prevVerifiedMotion = verifiedMotion;

    if (verifiedMotion) {
      lastMotionTime = millis();
      
      if (!isKitchenOccupied) {
        isKitchenOccupied = true;
        lastWakeSentTime = millis();
        Serial.println("[PIR] Verified Motion Detected - Kitchen Occupied!");

        // Notify Node A: Gate presence semaphore ON & wake display once on initial arrival
        sendCommandToNodeA("presence", "occupied", -1, "");

        // Send "Occupied" Analytics to AWS
        char topic[64];
        snprintf(topic, sizeof(topic), TOPIC_DATA, DEVICE_ID.c_str());
        String payload = "{\"device\":\"" + DEVICE_ID + "\",\"event\":\"presence\",\"occupied\":true}";
        
        enqueueMqttPublish(topic, payload.c_str());
      } else if (motionRisingEdge && (millis() - lastWakeSentTime >= 85000UL)) {
        // Only send wake if >= 85s elapsed (near Node A's 90s sleep timeout) to avoid wake spam
        lastWakeSentTime = millis();
        sendCommandToNodeA("ui", "wake", -1, "");
      }
    } else {
      // If motion stopped, check if our vacancy timer expired (only if sensor is warmed up)
      if (isKitchenOccupied && (millis() - lastMotionTime > KITCHEN_EMPTY_TIMEOUT_MS)) {
        isKitchenOccupied = false;
        Serial.println("[PIR] No motion for 1 min - Kitchen Empty.");
        
        // Notify Node A: Clear presence semaphore OFF
        sendCommandToNodeA("presence", "empty", -1, "");

        // Send "Empty" Analytics to AWS
        char topic[64];
        snprintf(topic, sizeof(topic), TOPIC_DATA, DEVICE_ID.c_str());
        String payload = "{\"device\":\"" + DEVICE_ID + "\",\"event\":\"presence\",\"occupied\":false}";
        
        enqueueMqttPublish(topic, payload.c_str());
      }
    }

    vTaskDelay(pdMS_TO_TICKS(100)); 
  }
}
