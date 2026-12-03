#include "StorageManager.h"
#include "State.h"
#include "Config.h"
#include <SPIFFS.h>
#include <EEPROM.h>
#include <ArduinoJson.h>

void loadConfigFromSPIFFS() {
  // Mount SPIFFS (needed for AWS cert operations later).
  // Config data (isPaired, activeScaleCount, materialNames) lives exclusively in EEPROM.
  SPIFFS.begin(true);
}

void saveConfigToSPIFFS() {
  // Config data lives exclusively in EEPROM. No config.json write needed on Node B.
  // SPIFFS is only used for AWS cert storage (managed by savePermanentCerts/loadPermanentCerts).
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);

  uint8_t version = 0;
  EEPROM.get(ADDR_EEPROM_VERSION, version);

  if (version != 0x02 && version != 0x03 && version != 0x04 && version != CURRENT_EEPROM_VERSION) {
    // Layout changed or corrupted: reset state to safe defaults
    isPaired = false;
    activeScaleCount = 0;
    for (int i = 0; i < NUM_SCALES; i++) {
      isTared[i] = false;
      tareOffset[i] = 0;
      lastStableWeight[i] = 0.0;
      materialNames[i][0] = '\0';
    }
    seqCounter = 0;
    
    // Save new layout and mark as current version.
    version = CURRENT_EEPROM_VERSION;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
    Serial.println("[STORAGE] EEPROM layout upgraded/reset. Default 0 scales initialized (unpaired).");
    return;
  }

  EEPROM.get(ADDR_IS_PAIRED, isPaired);
  EEPROM.get(ADDR_IS_TARED, isTared);
  EEPROM.get(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.get(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.get(ADDR_SEQ_COUNTER, seqCounter);
  if (version >= 0x04) {
    EEPROM.get(ADDR_CAL_FACTORS, calibration_factors);
    for (int i = 0; i < NUM_SCALES; i++) {
      if (!isfinite(calibration_factors[i]) || calibration_factors[i] <= 0.0f) {
        calibration_factors[i] = DEFAULT_CALIBRATION_FACTOR;
      }
    }
  }
  if (version >= CURRENT_EEPROM_VERSION) {
    uint8_t sc = 0;
    EEPROM.get(ADDR_ACTIVE_SCALE_COUNT, sc);
    activeScaleCount = (sc >= 1 && sc <= NUM_SCALES) ? sc : 2;
    EEPROM.get(ADDR_MATERIAL_NAMES, materialNames);
    strncpy(materialName, materialNames[0], 31);
    materialName[31] = '\0';
  } else {
    // Upgraded from v4: migrate to v5
    version = CURRENT_EEPROM_VERSION;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
  }
  if (seqCounter == 0xFFFFFFFF) seqCounter = 0; // Handle uninitialized EEPROM
  for (int i = 0; i < NUM_SCALES; i++) {
    if (isnan(lastStableWeight[i]) || lastStableWeight[i] < 0) lastStableWeight[i] = 0;
  }
}

void saveStateToEEPROM() {
  uint8_t sc = (uint8_t)activeScaleCount;
  uint8_t version = CURRENT_EEPROM_VERSION;
  EEPROM.put(ADDR_IS_PAIRED, isPaired);
  EEPROM.put(ADDR_IS_TARED, isTared);
  EEPROM.put(ADDR_ACTIVE_SCALE_COUNT, sc);
  EEPROM.put(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.put(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.put(ADDR_SEQ_COUNTER, seqCounter);
  EEPROM.put(ADDR_CAL_FACTORS, calibration_factors);
  EEPROM.put(ADDR_MATERIAL_NAMES, materialNames);
  EEPROM.put(ADDR_EEPROM_VERSION, version);
  EEPROM.commit();
}

uint32_t nextSeq() {
  return ++seqCounter;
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
