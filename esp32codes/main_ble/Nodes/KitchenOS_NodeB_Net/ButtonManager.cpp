#include "ButtonManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include <SPIFFS.h>
#include <EEPROM.h>
#include <nvs_flash.h>
#include "CommsManager.h"

void TaskButton(void* pvParameters) {
  pinMode(RESET_BTN_PIN, INPUT_PULLUP);
  unsigned long pressTime = 0;
  bool isPressed = false;

  while (true) {
    if (digitalRead(RESET_BTN_PIN) == LOW) {
      if (!isPressed) {
        isPressed = true;
        pressTime = millis();
        lastActivityTime = millis();
        sendCommandToNodeA("ui", "wake", -1, ""); // Wake Node A display
      } else if (millis() - pressTime > 3000) {
        Serial.println("Reset button held! Erasing config and resetting...");
        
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
    vTaskDelay(pdMS_TO_TICKS(100)); 
  }
}
