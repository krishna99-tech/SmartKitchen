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
  tft.begin();  // Standard TFT initialization
  tft.setRotation(1); // Landscape (320x240)
  
  // Show logo for 3 seconds
   drawLogoFullScreen(); // Temporarily disabled to prevent ESP32 Watchdog Crash
   delay(3000);
  tft.fillScreen(ILI9341_BLACK);

  // Start sleep timer from now (prevents immediate blank-screen on boot)
  lastActivityTime = millis();

  // Setup BLE provisioning Button
  setupProvisioning();

  // Initialize FreeRTOS Primitives
  stateMutex = xSemaphoreCreateMutex();
  displayMutex = xSemaphoreCreateMutex();
  eventQueue = xQueueCreate(10, sizeof(UpdateMessage));
  // New UI command queue for non‑blocking UI updates
  displayQueue = xQueueCreate(8, sizeof(UiCommand));

  loadConfigFromSPIFFS();
  loadStateFromEEPROM();

  int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN };
  multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);

  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    multiScale.set_scale(i, calibration_factors[i]);
    if (isTared[i]) {
      multiScale.set_offset(i, (long)tareOffset[i]);
    } else {
      multiScale.tare(i);
      // We don't save isTared[i] = true here because they MUST tare the empty container via the app!
    }
  }

  delay(500);
  float bootWeights[NUM_SCALES];
  multiScale.get_units(bootWeights, 5);
  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    currentWeight[i] = bootWeights[i];
    lastStableWeight[i] = bootWeights[i];
    Serial.printf("[BOOT] Scale %d raw weight: %.1f, isTared: %d\n", i, bootWeights[i], isTared[i]);
  }
  saveStateToEEPROM();

  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    if (isPaired && isTared[i]) {
      UpdateMessage msg;
      msg.sensorIndex = i;
      msg.weight = currentWeight[i];
      time_t now; time(&now);
      msg.timestamp = now;
      msg.isTare = false;
      msg.isBootSync = true;
      msg.seq = nextSeq();
      xQueueSend(eventQueue, &msg, portMAX_DELAY);
    }
  }
  // If currentWeight < 0 the container is OFF the scale at boot.
  // Skip the boot sync — Lambda keeps last known inventory weight.
  // SensorManager will publish the negative reading naturally, and
  // the Lambda will correctly ignore it as "Container removed".

  // Create Tasks (Pin Network to Core 0, others to Core 1)
  xTaskCreatePinnedToCore(TaskNetwork, "Network", 8192, NULL, 1, NULL, 0);
  xTaskCreatePinnedToCore(TaskSensor,  "Sensor",  4096, NULL, 2, NULL, 1);
  xTaskCreatePinnedToCore(TaskDisplay, "Display", 6144, NULL, 1, NULL, 1);
  xTaskCreatePinnedToCore(TaskButton,  "Button",  2048, NULL, 1, NULL, 1);
}

void loop() {
  handleProvisionButton();
  
  if (isProvisioning()) {
    handleProvisioningTasks();
  }
  
  delay(10); // small yield
}
