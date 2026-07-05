#include <Arduino.h>
#include "Config.h"
#include "State.h"
#include "StorageManager.h"
#include "DisplayManager.h"
#include "SensorManager.h"
#include "NetworkManager.h"
#include "ButtonManager.h"
#include "BleProvisioning.h"
#include <WiFi.h>
#include <Wire.h>

void setup() {
  Serial.begin(115200);

  // Generate reliable unique DEVICE_ID from hardware MAC
  uint64_t chipid = ESP.getEfuseMac(); 
  char macStr[13];
  snprintf(macStr, sizeof(macStr), "%04X%08X", (uint16_t)(chipid >> 32), (uint32_t)chipid);
  DEVICE_ID = "KitchenOS-" + String(macStr);
  Serial.println("DEVICE_ID configured as: " + DEVICE_ID);

  // Initialize TFT
  tft.begin();
  tft.setRotation(1); // Landscape (320x240)
  
  // Show logo for 3 seconds
  drawLogoFullScreen();
  delay(3000);
  tft.fillScreen(ILI9341_BLACK);

  // Setup BLE provisioning Button
  setupProvisioning();

  // Initialize FreeRTOS Primitives
  stateMutex = xSemaphoreCreateMutex();
  displayMutex = xSemaphoreCreateMutex();
  eventQueue = xQueueCreate(10, sizeof(UpdateMessage));

  loadConfigFromSPIFFS();
  loadStateFromEEPROM();

  scale.begin(LOADCELL_DT_PIN, LOADCELL_SCK_PIN);
  scale.set_scale(calibration_factor); 
  
  if (isTared) {
    scale.set_offset((long)tareOffset);
  } else {
    scale.tare();
  }

  delay(500);
  currentWeight = scale.get_units(5);

  if (isPaired && isTared && currentWeight >= -5.0) {
    float actualWeight = currentWeight < 0 ? 0 : currentWeight;

    UpdateMessage msg;
    msg.sensorIndex = 0;
    msg.weight = actualWeight;
    time_t now; time(&now);
    msg.timestamp = now;
    msg.isTare = false;
    msg.isBootSync = true;
    msg.seq = nextSeq();
    xQueueSend(eventQueue, &msg, portMAX_DELAY);
  } else if (lastStableWeight == 0.0 && currentWeight >= -5.0) {
    float actualWeight = currentWeight < 0 ? 0 : currentWeight;
    lastStableWeight = actualWeight;
    saveStateToEEPROM();
  }

  // Create Tasks (Pin Network to Core 0, others to Core 1)
  xTaskCreatePinnedToCore(TaskNetwork, "Network", 8192, NULL, 1, NULL, 0);
  xTaskCreatePinnedToCore(TaskSensor,  "Sensor",  4096, NULL, 2, NULL, 1);
  xTaskCreatePinnedToCore(TaskDisplay, "Display", 4096, NULL, 1, NULL, 1);
  xTaskCreatePinnedToCore(TaskButton,  "Button",  2048, NULL, 1, NULL, 1);
}

void loop() {
  handleProvisionButton();
  
  if (isProvisioning()) {
    handleProvisioningTasks();
  }
  
  delay(10); // small yield
}
