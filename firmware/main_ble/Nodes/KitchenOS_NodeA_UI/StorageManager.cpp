#include "StorageManager.h"
#include "State.h"
#include "Config.h"
#include <SPIFFS.h>
#include <EEPROM.h>
#include <ArduinoJson.h>

void loadConfigFromSPIFFS() {
  if (!SPIFFS.begin(true)) {
    strcpy(materialName, "Sensor");
    isPaired = false;
    return;
  }
  File file = SPIFFS.open("/config.json", "r");
  if (!file) {
    strcpy(materialName, "Sensor");
    isPaired = false;
    return;
  }
  StaticJsonDocument<1024> doc;
  DeserializationError error = deserializeJson(doc, file);
  file.close();
  if (!error) {
    strcpy(materialName, doc["name"] | "Sensor");
    isPaired = doc["paired"] | false;
    activeScaleCount = doc["scaleCount"] | 1; // Load dynamic scale count, default to 1

    for (int i = 0; i < NUM_SCALES; i++) {
      String kName   = "d" + String(i) + "_name";
      String kWeight = "d" + String(i) + "_w";
      String defName = "Sensor " + String(i);
      String parsedName = doc[kName] | defName;
      strcpy(materialNames[i], parsedName.c_str());
      lastConsumedWeights[i] = doc[kWeight] | 0.0f;
    }
    
    String parsedDay = doc["lastDay"] | "--";
    String parsedTime = doc["lastTime"] | "--:--";
    strcpy(oledLastConsumedDay, parsedDay.c_str());
    strcpy(oledLastConsumedTime, parsedTime.c_str());
  } else {
    strcpy(materialName, "Sensor");
    isPaired = false;
  }
}

void saveConfigToSPIFFS() {
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;
  StaticJsonDocument<1024> doc;
  doc["name"]   = materialName;
  doc["paired"] = isPaired;
  doc["scaleCount"] = activeScaleCount;
  // Limits removed from ESP32 storage — backend owns them

  for (int i = 0; i < NUM_SCALES; i++) {
    String kName = "d" + String(i) + "_name";
    String kWeight = "d" + String(i) + "_w";
    doc[kName] = materialNames[i];
    doc[kWeight] = lastConsumedWeights[i];
  }
  doc["lastDay"] = oledLastConsumedDay;
  doc["lastTime"] = oledLastConsumedTime;
    
  serializeJson(doc, file);
  file.close();
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);

  uint8_t version = 0;
  EEPROM.get(ADDR_EEPROM_VERSION, version);

  if (version != 0x02 && version != 0x03 && version != 0x04) {
    // Layout changed or corrupted: wipe state to prevent dangerous hardware behavior
    for (int i = 0; i < NUM_SCALES; i++) {
      isTared[i] = false;
      tareOffset[i] = 0;
      lastStableWeight[i] = 0.0;
    }
    seqCounter = 0;
    
    // Save new layout and mark as version 4.
    version = 0x04;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
    Serial.println("[STORAGE] EEPROM layout upgraded/reset. Tare forced.");
    return;
  }

  EEPROM.get(ADDR_IS_TARED, isTared);
  EEPROM.get(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.get(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.get(ADDR_SEQ_COUNTER, seqCounter);
  if (version == 0x04) {
    EEPROM.get(ADDR_CAL_FACTORS, calibration_factors);
    for (int i = 0; i < NUM_SCALES; i++) {
      if (!isfinite(calibration_factors[i]) || calibration_factors[i] <= 0.0f) {
        calibration_factors[i] = DEFAULT_CALIBRATION_FACTOR;
      }
    }
  } else {
    // Legacy versions did not store factors properly or had overlapping memory. Retain tare state and upgrade safely.
    version = 0x04;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
  }
  if (seqCounter == 0xFFFFFFFF) seqCounter = 0; // Handle uninitialized EEPROM
  for (int i = 0; i < NUM_SCALES; i++) {
    if (isnan(lastStableWeight[i]) || lastStableWeight[i] < 0) lastStableWeight[i] = 0;
  }
}

void saveStateToEEPROM() {
  EEPROM.put(ADDR_IS_TARED, isTared);
  EEPROM.put(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.put(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.put(ADDR_SEQ_COUNTER, seqCounter);
  EEPROM.put(ADDR_CAL_FACTORS, calibration_factors);
  EEPROM.commit();
}

uint32_t nextSeq() {
  seqCounter++;
  saveStateToEEPROM();
  return seqCounter;
}

void factoryReset() {
  SPIFFS.begin(true);
  SPIFFS.remove("/config.json");
  EEPROM.begin(EEPROM_SIZE);
  for (int i = 0; i < EEPROM_SIZE; i++) {
    EEPROM.write(i, 0);
  }
  EEPROM.commit();
}

bool hasPermanentCerts() {
  return SPIFFS.exists("/device_cert.pem") && SPIFFS.exists("/device_key.pem");
}

void savePermanentCerts(const String& cert, const String& key) {
  File certFile = SPIFFS.open("/device_cert.pem", FILE_WRITE);
  if (certFile) {
    certFile.print(cert);
    certFile.close();
  }
  
  File keyFile = SPIFFS.open("/device_key.pem", FILE_WRITE);
  if (keyFile) {
    keyFile.print(key);
    keyFile.close();
  }
}

void loadPermanentCerts(String& cert, String& key) {
  File certFile = SPIFFS.open("/device_cert.pem", FILE_READ);
  if (certFile) {
    cert = certFile.readString();
    certFile.close();
  }
  
  File keyFile = SPIFFS.open("/device_key.pem", FILE_READ);
  if (keyFile) {
    key = keyFile.readString();
    keyFile.close();
  }
}
