#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <Preferences.h>
#include <WiFi.h>
#include "CommsManager.h"
#include "BuzzerManager.h"

// ---- Config ----------------------------------------------------------------
#define BUTTON_PIN        27      // active-low, wire button to GND this is for only for to updated the wifi creditionals
#define HOLD_MS           3000   // hold time to enter provisioning (ms)
#define WIFI_TEST_TIMEOUT 15000  // ms to wait before declaring new-creds failure

// ---- UUIDs â€” MUST match BleUuids in the Flutter app exactly ----------------
#define PROV_SERVICE_UUID  "0901e7ea-9330-487e-aa7e-bbc3b407d1c2"
#define SSID_CHAR_UUID     "4528b976-7bac-4923-88a9-9ba4da86a6bf"
#define PASS_CHAR_UUID     "f48e84c7-5bd1-4b65-af0d-db2c037917bc"
#define STATUS_CHAR_UUID   "89a3cb5f-2fb1-41b6-aa44-f0b7cad3bdb0"

// DEVICE_ID is defined in KitchenOS_main.ino
#include "Config.h"
#include "State.h"
#include "BleProvisioning.h"
#include "CommsManager.h"

// ---- Module state ----------------------------------------------------------
Preferences provPrefs;
BLECharacteristic *statusChar = nullptr;
BLEServer         *bleServer  = nullptr;
bool               provisioningActive = false;

String pendingSSID = "";
String pendingPASS = "";

// Button-hold tracking
unsigned long buttonPressStart = 0;
bool          buttonHeld       = false;

// ---- Helpers ---------------------------------------------------------------

void notifyStatus(const String &msg) {
  if (statusChar == nullptr) return;
  statusChar->setValue(msg.c_str());
  statusChar->notify();
  Serial.printf("[BLE-Prov] notify -> %s\n", msg.c_str());
}

// Wi-Fi connection attempts are now safely handled by TaskNetwork 
// to prevent BLE + Wi-Fi memory exhaustion panics.

void commitCredentials(const String &ssid, const String &pass) {
  provPrefs.begin("wifi", false);
  provPrefs.putString("ssid", ssid);
  provPrefs.putString("pass", pass);
  provPrefs.end();
}

bool loadSavedCredentials(String &ssid, String &pass) {
  provPrefs.begin("wifi", true);
  ssid = provPrefs.getString("ssid", "");
  pass = provPrefs.getString("pass", "");
  provPrefs.end();
  return ssid.length() > 0;
}

// ---- GATT write callbacks --------------------------------------------------

class SSIDCallback : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    if (c->getLength() > 0) {
      pendingSSID = String((char*)c->getData(), c->getLength());
    } else {
      pendingSSID = "";
    }
    Serial.printf("[BLE-Prov] SSID received: '%s'\n", pendingSSID.c_str());
  }
};

bool wifiTestRequested = false;

class PassCallback : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    if (c->getLength() > 0) {
      pendingPASS = String((char*)c->getData(), c->getLength());
    } else {
      pendingPASS = "";
    }
    Serial.printf("[BLE-Prov] Password received (length: %d).\n", pendingPASS.length());

    if (pendingSSID.length() == 0) {
      notifyStatus("FAILED:NO_SSID");
      return;
    }

    notifyStatus("CONNECTING");
    wifiTestRequested = true; // Signal main loop to test Wi-Fi
  }
};

// ---- Provisioning lifecycle ------------------------------------------------

void handleProvisioningTasks() {
  if (wifiTestRequested) {
    wifiTestRequested = false;

    // 1. Save credentials immediately
    commitCredentials(pendingSSID, pendingPASS);

    // 2. Notify Node A over UART so it displays the confirmation screen with the provisioned SSID!
    String payload = "{\"ssid\":\"" + pendingSSID + "\"}";
    sendCommandToNodeA("ui", "wifi_connected", -1, payload);

    // 3. Notify the app SUCCESS over BLE & play confirmation chime.
    notifyStatus("SUCCESS");
    startTone(TONE_CONFIRM);
    Serial.printf("[BLE-Prov] Credentials saved for '%s'. Displaying confirmation screen on Node A...\n", pendingSSID.c_str());
    
    // 4. Give Node A display & BLE stack time to show confirmation (4000ms) and flush to phone before restarting.
    delay(4000);
    
    // 5. Shut down BLE safely.
    // stopProvisioning() followed by WiFi often causes heap panics on ESP32.
    // Restarting is much cleaner and guarantees a fresh heap for AWS IoT TLS.
    ESP.restart();
  }
}

void startProvisioning() {
  if (provisioningActive) return;
  provisioningActive = true;

  // Gracefully close TLS sockets to free massive mbedTLS memory chunks (~40KB)!
  // If we don't do this, the ESP32 will crash out of memory when Android connects to BLE.
  if (mqttClient.connected()) {
      mqttClient.disconnect();
  }
  wifiClient.stop();

  WiFi.disconnect(true, true);

  String advName = DEVICE_ID.length() > 0
                   ? DEVICE_ID
                   : "KitchenOS-UNKNOWN";

  Serial.printf("[BLE-Prov] Starting â€” advertising as: %s\n", advName.c_str());

  delay(500); // Give Wi-Fi radio time to shut down completely
  BLEDevice::init(advName.c_str());
  BLEDevice::setMTU(512); // Pre-allocate MTU to prevent Android 133 connection crashes
  sendCommandToNodeA("set_id", "", -1, DEVICE_ID);
  sendCommandToNodeA("ui", "show_provisioning", -1, "");
  bleServer = BLEDevice::createServer();
  BLEService *service = bleServer->createService(PROV_SERVICE_UUID);

  BLECharacteristic *ssidChar = service->createCharacteristic(
      SSID_CHAR_UUID, BLECharacteristic::PROPERTY_WRITE);
  ssidChar->setCallbacks(new SSIDCallback());

  BLECharacteristic *passChar = service->createCharacteristic(
      PASS_CHAR_UUID, BLECharacteristic::PROPERTY_WRITE);
  passChar->setCallbacks(new PassCallback());

  statusChar = service->createCharacteristic(
      STATUS_CHAR_UUID, BLECharacteristic::PROPERTY_NOTIFY);
  statusChar->addDescriptor(new BLE2902());

  service->start();

  BLEAdvertising *advertising = BLEDevice::getAdvertising();
  advertising->addServiceUUID(PROV_SERVICE_UUID);
  advertising->setScanResponse(true);
  advertising->start();

  notifyStatus("READY");
}

void stopProvisioning() {
  if (!provisioningActive) return;
  // Passing 'false' prevents releasing memory, avoiding heap corruption crashes
  BLEDevice::deinit(false);
  
  // Restore full Wi-Fi transmit power for normal operation
  WiFi.setTxPower(WIFI_POWER_19_5dBm);
  
  bleServer          = nullptr;
  statusChar         = nullptr;
  provisioningActive = false;
  sendCommandToNodeA("ui", "hide_provisioning", -1, ""); // Restore normal screen since we skip reboot
  Serial.println("[BLE-Prov] Stopped. Full Wi-Fi power restored.");
}

bool isProvisioning() {
  return provisioningActive;
}

// ---- Called from KitchenOS_main.ino ----------------------------------------

void setupProvisioning() {
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  Serial.println("[BLE-Prov] Button GPIO ready.");
}

void handleProvisionButton() {
  bool pressed = digitalRead(BUTTON_PIN) == LOW;

  if (pressed && !buttonHeld) {
    buttonHeld       = true;
    buttonPressStart = millis();
    sendCommandToNodeA("ui", "wake", -1, ""); // Wake Node A display
  } else if (pressed && buttonHeld) {
    if (millis() - buttonPressStart >= HOLD_MS && !provisioningActive) {
      Serial.println("[BLE-Prov] Button held â€” entering provisioning mode.");
      startProvisioning();
    }
  } else if (!pressed) {
    buttonHeld = false;
  }
}