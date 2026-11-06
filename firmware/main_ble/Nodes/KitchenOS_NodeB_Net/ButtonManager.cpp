#include "ButtonManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include <SPIFFS.h>
#include <EEPROM.h>
#include <nvs_flash.h>
#include "CommsManager.h"
#include "NetworkManager.h" // Needed for MQTT publishing
#include "BuzzerManager.h"

void TaskButton(void* pvParameters) {
  pinMode(RESET_BTN_PIN, INPUT_PULLUP);
  pinMode(PIR_PIN, INPUT);
  
  unsigned long pressTime = 0;
  bool isPressed = false;

  // --- PIR Sensor Variables ---
  // Note: isKitchenOccupied is defined globally in State.h/.cpp
  isKitchenOccupied = false;
  unsigned long lastMotionTime = 0;
    const unsigned long KITCHEN_EMPTY_TIMEOUT_MS = 60000; // 1 minute (60 seconds)

  while (true) {
    // ==========================================
    // 1. Reset Button Logic (Original)
    // ==========================================
    if (digitalRead(RESET_BTN_PIN) == LOW) {
      if (!isPressed) {
        isPressed = true;
        pressTime = millis();
        lastActivityTime = millis();
        sendCommandToNodeA("ui", "wake", -1, ""); // Wake Node A display
      } else if (millis() - pressTime > 3000) {
        Serial.println("Reset button held! Erasing config and resetting...");
        startTone(TONE_FACTORY_RESET); // Tone 3: Factory reset confirmation audio
        
        sendCommandToNodeA("factory_reset", "", -1, "");
        sendCommandToNodeA("ui", "UI_EVENT", -1, "{\"message\":\"RESETTING...\"}");
        
        SPIFFS.begin(true);
        SPIFFS.remove("/config.json");
        
        EEPROM.begin(EEPROM_SIZE);
        for (int i = 0; i < EEPROM_SIZE; i++) {
          EEPROM.write(i, 0);
        }
        EEPROM.commit();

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
    // 2. PIR Sensor Logic (New)
    // ==========================================
    bool currentMotion = (digitalRead(PIR_PIN) == HIGH);

    if (currentMotion) {
      lastMotionTime = millis();
      
      if (!isKitchenOccupied) {
        isKitchenOccupied = true;
        Serial.println("[PIR] Motion Detected - Kitchen Occupied!");

        // Notify Node A: Gate presence semaphore ON & wake display once on initial arrival
        sendCommandToNodeA("presence", "occupied", -1, "");

        // Send "Occupied" Analytics to AWS
        char topic[64];
        snprintf(topic, sizeof(topic), TOPIC_DATA, DEVICE_ID.c_str());
        String payload = "{\"device\":\"" + DEVICE_ID + "\",\"event\":\"presence\",\"occupied\":true}";
        
        enqueueMqttPublish(topic, payload.c_str());
      }
    } else {
      // If motion stopped, check if our 1 minute timer expired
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
