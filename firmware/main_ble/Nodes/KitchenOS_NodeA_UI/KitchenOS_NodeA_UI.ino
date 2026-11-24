#include <Arduino.h>
#include "Config.h"
#include "State.h"
#include "StorageManager.h"
#include "DisplayManager.h"
#include "SensorManager.h"
#include "CommsManager.h"

void setup() {
  Serial.begin(115200);
  Serial.println("KitchenOS Node A (UI & Sensors) Booting...");

  // DEVICE_ID will be provided by Node B (Gateway) over UART
  
  DEVICE_ID = "Syncing...";
  Serial.println("Waiting for DEVICE_ID from Gateway...");

  // Initialize FreeRTOS Primitives FIRST so Comms can safely start
  stateMutex = xSemaphoreCreateMutex();
  displayMutex = xSemaphoreCreateMutex();
  commsMutex = xSemaphoreCreateMutex();
  pirPresenceSem = xSemaphoreCreateBinary();
  eventQueue = xQueueCreate(25, sizeof(UpdateMessage));
  displayQueue = xQueueCreate(16, sizeof(UiCommand));
  consumptionQueue = xQueueCreate(10, sizeof(ConsumptionEvent));
  alertQueue = xQueueCreate(5, sizeof(AlertItem));

  // Init storage BEFORE creating tasks. EEPROM is authoritative for config + hardware state.
  // SPIFFS provides display-only extras (lastConsumedWeights, lastDay, lastTime).
  loadStateFromEEPROM();
  loadConfigFromSPIFFS();

  // Ensure activeScaleCount is valid if paired
  if (isPaired && (activeScaleCount <= 0 || activeScaleCount > NUM_SCALES)) {
    activeScaleCount = 2;
  }

  // Initialize UI State to UI_BOOT_LOADING (timeout starts once TaskDisplay is created)
  setUIState(UI_BOOT_LOADING, 0);
  strncpy(bootLoadingStatus, "Starting KitchenOS...", sizeof(bootLoadingStatus) - 1);

  // Create Comms Task immediately so we don't miss messages during boot!
  xTaskCreatePinnedToCore(TaskCommsA,  "CommsA",  4096, NULL, 1, NULL, 0); // Core 0

  // Initialize TFT
  tft.begin();
  tft.setRotation(1);
  drawLogoFullScreen();
  delay(2000);
  tft.fillScreen(ILI9341_BLACK);
  drawBootLoadingScreen("Starting KitchenOS...");

  lastActivityTime = millis();

  // Initialize HX711
  int dtPins[NUM_SCALES] = { LOADCELL_DT1_PIN, LOADCELL_DT2_PIN, LOADCELL_DT3_PIN, LOADCELL_DT4_PIN, LOADCELL_DT5_PIN, LOADCELL_DT6_PIN };
  multiScale.begin(dtPins, activeScaleCount, LOADCELL_SCK_PIN);

  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    multiScale.set_scale(i, calibration_factors[i]);
    if (isTared[i] && tareOffset[i] != 0) {
      multiScale.set_offset(i, (long)tareOffset[i]);
    } else {
      tareOffset[i] = 0;
      isTared[i] = false;
    }
  }

  delay(800);
  float bootWeights[NUM_SCALES];
  // Discard initial power-on ADC conversions before sampling boot_sync baseline
  multiScale.get_units(bootWeights, 2);
  multiScale.get_units(bootWeights, 5);
  for (int i = 0; i < NUM_SCALES; i++) {
    if (i >= activeScaleCount) continue;
    if (!isTared[i]) {
      currentWeight[i] = 0.0f;
      lastStableWeight[i] = 0.0f;
      continue;
    }
    currentWeight[i] = bootWeights[i];
    lastStableWeight[i] = bootWeights[i];

    // Enqueue boot sync so AWS Cloud and Node B learn the real physical baseline
    // on reboot without generating false consumption or activity log entries
    UpdateMessage syncMsg;
    syncMsg.sensorIndex = i;
    syncMsg.weight = bootWeights[i];
    syncMsg.preLiftWeight = bootWeights[i];
    syncMsg.delta = 0.0f;
    strncpy(syncMsg.event, "boot_sync", sizeof(syncMsg.event) - 1);
    syncMsg.event[sizeof(syncMsg.event) - 1] = '\0';
    syncMsg.action[0] = '\0';
    time_t now; time(&now);
    syncMsg.timestamp = now;
    syncMsg.isTare = false;
    syncMsg.isBootSync = true;
    syncMsg.seq = nextSeq();
    xQueueSend(eventQueue, &syncMsg, 0);
  }
  saveStateToEEPROM();

  // Start 6-second boot-loading failsafe timer now that TaskDisplay is about to run
  xSemaphoreTake(stateMutex, portMAX_DELAY);
  bool stillBooting = (currentUIState == UI_BOOT_LOADING);
  xSemaphoreGive(stateMutex);
  if (stillBooting) {
    setUIState(UI_BOOT_LOADING, 6000);
  }

  // Create Remaining Tasks
  xTaskCreatePinnedToCore(TaskSensor,  "Sensor",  4096, NULL, 2, NULL, 1); // Core 1
  xTaskCreatePinnedToCore(TaskDisplay, "Display", 6144, NULL, 1, NULL, 1); // Core 1
}

void loop() {
  delay(10); 
}
