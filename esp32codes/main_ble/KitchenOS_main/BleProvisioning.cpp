#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <Preferences.h>
#include <WiFi.h>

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
#include "BleProvisioning.h"
#include "DisplayManager.h"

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

bool attemptWifiConnect(const String &ssid, const String &pass, unsigned long timeoutMs) {
  Serial.printf("[BLE-Prov] attemptWifiConnect started. SSID: %s\n", ssid.c_str());
  WiFi.disconnect(true, true);
  delay(200);
  
  // LOWER TX POWER TO PREVENT USB BROWNOUT/DISCONNECTS!
  // Running BLE + Wi-Fi simultaneously causes massive power spikes.
  WiFi.setTxPower(WIFI_POWER_8_5dBm);
  
  Serial.println("[BLE-Prov] Calling WiFi.begin...");
  WiFi.begin(ssid.c_str(), pass.c_str());
  
  unsigned long start = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - start < timeoutMs) {
    delay(250);
    yield(); // keep the RTOS watchdog happy
    Serial.print(".");
  }
  Serial.println();
  
  bool success = (WiFi.status() == WL_CONNECTED);
  Serial.printf("[BLE-Prov] attemptWifiConnect finished. Success: %d\n", success);
  return success;
}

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
    pendingSSID = String(c->getValue().c_str());
    Serial.printf("[BLE-Prov] SSID received: %s\n", pendingSSID.c_str());
  }
};

bool wifiTestRequested = false;

class PassCallback : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    pendingPASS = String(c->getValue().c_str());
    Serial.println("[BLE-Prov] Password received.");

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

    // Preserve old credentials before changing anything
    String oldSSID, oldPASS;
    bool hadOldCreds = loadSavedCredentials(oldSSID, oldPASS);

    bool ok = attemptWifiConnect(pendingSSID, pendingPASS, WIFI_TEST_TIMEOUT);

    if (ok) {
      commitCredentials(pendingSSID, pendingPASS);
      notifyStatus("SUCCESS");
      delay(2000);   // give BLE stack time to flush the notification
      
      // Stop provisioning to transition smoothly back to main loop
      stopProvisioning();
    } else {
      notifyStatus("FAILED:CONNECT_TIMEOUT");
      if (hadOldCreds) {
        Serial.println("[BLE-Prov] Reverting to old credentials...");
        attemptWifiConnect(oldSSID, oldPASS, WIFI_TEST_TIMEOUT);
      }
      pendingSSID = "";
      pendingPASS = "";
      // Stay in BLE mode â€” user can retry without rebooting
    }
  }
}

void startProvisioning() {
  if (provisioningActive) return;
  provisioningActive = true;

  WiFi.disconnect(true, true);

  String advName = DEVICE_ID.length() > 0
                   ? DEVICE_ID
                   : "KitchenOS-UNKNOWN";

  Serial.printf("[BLE-Prov] Starting â€” advertising as: %s\n", advName.c_str());

  BLEDevice::init(advName.c_str());
    setUIState(UI_BLE_PROVISION, 0);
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
  bleServer          = nullptr;
  statusChar         = nullptr;
  provisioningActive = false;
  setUIState(UI_NORMAL, 0); // Restore normal screen since we skip reboot
  Serial.println("[BLE-Prov] Stopped.");
}

bool isProvisioning() {
  return provisioningActive;
}

// ---- Called from KitchenOS_main.ino ----------------------------------------

void setupProvisioning() {
  pinMode(BUTTON_PIN, INPUT);
  Serial.println("[BLE-Prov] Button GPIO ready.");
}

void handleProvisionButton() {
  bool pressed = digitalRead(BUTTON_PIN) == LOW;

  if (pressed && !buttonHeld) {
    buttonHeld       = true;
    buttonPressStart = millis();
  } else if (pressed && buttonHeld) {
    if (millis() - buttonPressStart >= HOLD_MS && !provisioningActive) {
      Serial.println("[BLE-Prov] Button held â€” entering provisioning mode.");
      startProvisioning();
    }
  } else if (!pressed) {
    buttonHeld = false;
  }
}