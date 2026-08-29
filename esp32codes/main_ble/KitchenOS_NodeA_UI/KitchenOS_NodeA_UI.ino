#include <Arduino.h>
#include "Config.h"
#include "State.h"
#include "StorageManager.h"
#include "DisplayManager.h"
#include "SensorManager.h"
#include "CommsManager.h"
#include <Wire.h>

void setup() {
  Serial.begin(115200);
  Serial.println("KitchenOS Node A (UI & Sensors) Booting...");

  // DEVICE_ID will be provided by Node B (Gateway) over UART
  DEVICE_ID = "Syncing...";
  Serial.println("Waiting for DEVICE_ID from Gateway...");

  // Initialize TFT
  tft.begin();
  tft.setRotation(1);
  drawLogoFullScreen();
  delay(3000);
  tft.fillScreen(ILI9341_BLACK);

  lastActivityTime = millis();

  // Initialize FreeRTOS Primitives
  stateMutex = xSemaphoreCreateMutex();
  displayMutex = xSemaphoreCreateMutex();
  eventQueue = xQueueCreate(10, sizeof(UpdateMessage));
  displayQueue = xQueueCreate(8, sizeof(UiCommand));

  // Init SPIFFS and EEPROM for Calibration data
  loadConfigFromSPIFFS();
  loadStateFromEEPROM();

  // Initialize HX711
  int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN };
  multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);

  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    multiScale.set_scale(i, calibration_factors[i]);
    if (isTared[i]) {
      multiScale.set_offset(i, (long)tareOffset[i]);
    } else {
      multiScale.tare(i);
    }
  }

  delay(500);
  float bootWeights[NUM_SCALES];
  multiScale.get_units(bootWeights, 5);
  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    currentWeight[i] = bootWeights[i];
    lastStableWeight[i] = bootWeights[i];
  }
  saveStateToEEPROM();

  // Create Tasks
  xTaskCreatePinnedToCore(TaskCommsA,  "CommsA",  4096, NULL, 1, NULL, 0); // Core 0
  xTaskCreatePinnedToCore(TaskSensor,  "Sensor",  4096, NULL, 2, NULL, 1); // Core 1
  xTaskCreatePinnedToCore(TaskDisplay, "Display", 6144, NULL, 1, NULL, 1); // Core 1
}

void loop() {
  delay(10); 
}
