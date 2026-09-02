#include "ButtonManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include <SPIFFS.h>
#include <EEPROM.h>
#include <nvs_flash.h>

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
      } else if (millis() - pressTime > 3000) {
        Serial.println("Reset button held! Erasing config and resetting...");
        
        xSemaphoreTake(displayMutex, portMAX_DELAY);
        tft.fillScreen(ILI9341_BLACK);
        
        // CRITICAL: We must disable the custom font before scaling, otherwise it draws a giant white block!
        tft.setFont(); 
        
        tft.setTextColor(ILI9341_RED);
        tft.setTextSize(4);
        tft.setCursor(20, 60);
        tft.println("RESETTING...");
        
        tft.setTextColor(ILI9341_WHITE);
        tft.setTextSize(2);
        tft.setCursor(20, 140);
        tft.println("Erasing all config");
        tft.setCursor(20, 170);
        tft.println("Restarting device...");
        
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
