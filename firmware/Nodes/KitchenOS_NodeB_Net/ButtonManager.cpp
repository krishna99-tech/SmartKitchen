#include "ButtonManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include <Preferences.h>
#include <SPIFFS.h>
#include <EEPROM.h>
#include <nvs_flash.h>
#include "CommsManager.h"
#include "BuzzerManager.h"

void TaskButton(void* pvParameters) {
  pinMode(RESET_BTN_PIN, INPUT_PULLUP);
  
  unsigned long pressTime = 0;
  bool isPressed = false;

  while (true) {
    // ==========================================
    // 1. Reset Button Logic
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

    vTaskDelay(pdMS_TO_TICKS(100)); 
  }
}
