#include <Arduino.h>
#include "Config.h"
#include "State.h"
#include "StorageManager.h"
#include "NetworkManager.h"
#include "BleProvisioning.h"
#include "ButtonManager.h"
#include "CommsManager.h"
#include "BuzzerManager.h"

void setup() {
  Serial.begin(115200);
  buzzerInit();
  pinMode(PIR_PIN, INPUT); // Initialize PIR Sensor
  Serial.println("KitchenOS Node B (Network & Gateway) Booting...");

  // Print Buzzer Test helper instructions
  Serial.println("-------------------");
  Serial.println("SMART KITCHEN SCALE");
  Serial.println("BUZZER TEST READY (3 Tones)");
  Serial.println("Enter 1 = Long Duration Alert");
  Serial.println("Enter 2 = Confirm / Paired");
  Serial.println("Enter 3 = Factory Reset");
  Serial.println("Enter 0 = Stop buzzer");
  Serial.println("-------------------");

  // Generate reliable unique DEVICE_ID from hardware MAC
  uint64_t chipid = ESP.getEfuseMac(); 
  char macStr[13];
  snprintf(macStr, sizeof(macStr), "%04X%08X", (uint16_t)(chipid >> 32), (uint32_t)chipid);
  DEVICE_ID = "KitchenOS-" + String(macStr);
  Serial.println("DEVICE_ID configured as: " + DEVICE_ID);

  // Initialize FreeRTOS Primitives
  stateMutex = xSemaphoreCreateMutex();
  commsMutex = xSemaphoreCreateMutex();
  eventQueue = xQueueCreate(10, sizeof(UpdateMessage));

  // Initialize Serial2 for Inter-ESP Comms BEFORE any tasks start
  Serial2.begin(115200, SERIAL_8N1, 16, 17);
  Serial.println("[CommsB] Serial2 started on pins 16(RX) & 17(TX)");

  // Init EEPROM/SPIFFS
  loadConfigFromSPIFFS();
  loadStateFromEEPROM();

  // Setup BLE provisioning Button (Reads GPIO)
  setupProvisioning();

  // Create Tasks
  xTaskCreatePinnedToCore(TaskNetwork, "Network", 8192, NULL, 1, NULL, 0); // Core 0
  xTaskCreatePinnedToCore(TaskCommsB,  "CommsB",  4096, NULL, 2, NULL, 0); // Core 0
  xTaskCreatePinnedToCore(TaskButton,  "Button",  2048, NULL, 1, NULL, 1); // Core 1
}

void loop() {
  // Check if the provisioning button was pressed
  handleProvisionButton();
  
  if (isProvisioning()) {
    handleProvisioningTasks();
  }
  
  // Non-blocking PWM Buzzer pattern sequencer & Serial test command reader
  buzzerUpdate();
  handleBuzzerSerial();
  
  delay(5);
}
