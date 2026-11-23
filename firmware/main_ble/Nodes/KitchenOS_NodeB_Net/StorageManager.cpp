#include "StorageManager.h"
#include "State.h"
#include "Config.h"
#include <SPIFFS.h>
#include <EEPROM.h>
#include <ArduinoJson.h>

void loadConfigFromSPIFFS() {
  if (!SPIFFS.begin(true)) {
    strcpy(materialName, "Material1");
    isPaired = true;
    return;
  }
  File file = SPIFFS.open("/config.json", "r");
  if (!file) {
    strcpy(materialName, "Material1");
    isPaired = true;
    return;
  }
  StaticJsonDocument<1024> doc;
  DeserializationError error = deserializeJson(doc, file);
  file.close();
  if (!error) {
    strcpy(materialName, doc["name"] | "Material1");
    isPaired = doc["paired"] | true;
    int sc = doc["scaleCount"] | 0;
    activeScaleCount = (sc >= 1 && sc <= NUM_SCALES) ? sc : 2; // Default 2 scales

    if (doc.containsKey("materials") && doc["materials"].is<JsonArray>()) {
      JsonArray matArr = doc["materials"].as<JsonArray>();
      for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
        int sIdx = matArr[i]["sensorIndex"] | (int)i;
        const char* rawName = matArr[i]["name"];
        char defaultName[32];
        snprintf(defaultName, sizeof(defaultName), "Material%d", (int)i + 1);
        const char* mName = (rawName && strlen(rawName) > 0) ? rawName : defaultName;
        if (sIdx >= 0 && sIdx < NUM_SCALES) {
          strncpy(materialNames[sIdx], mName, 31);
          materialNames[sIdx][31] = '\0';
        }
      }
    } else {
      for (int i = 0; i < NUM_SCALES; i++) {
        snprintf(materialNames[i], sizeof(materialNames[i]), "Material%d", i + 1);
      }
    }
  } else {
    strcpy(materialName, "Material1");
    isPaired = true;
    activeScaleCount = 2;
  }
}

void saveConfigToSPIFFS() {
  if (!SPIFFS.begin(true)) return;
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;

  StaticJsonDocument<1024> doc;
  doc["name"] = materialName;
  doc["paired"] = isPaired;
  doc["scaleCount"] = activeScaleCount;

  JsonArray matArr = doc.createNestedArray("materials");
  for (int i = 0; i < activeScaleCount && i < NUM_SCALES; i++) {
    JsonObject obj = matArr.createNestedObject();
    obj["sensorIndex"] = i;
    obj["name"] = materialNames[i];
  }

  serializeJson(doc, file);
  file.close();
  Serial.printf("[STORAGE] Node B config persisted to SPIFFS (scaleCount: %d).\n", activeScaleCount);
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);

  uint8_t version = 0;
  EEPROM.get(ADDR_EEPROM_VERSION, version);

  if (version != 0x02 && version != 0x03 && version != 0x04 && version != CURRENT_EEPROM_VERSION) {
    // Layout changed or corrupted: reset state to safe defaults
    isPaired = true;
    activeScaleCount = 2;
    for (int i = 0; i < NUM_SCALES; i++) {
      isTared[i] = true;
      tareOffset[i] = 0;
      lastStableWeight[i] = 0.0;
      snprintf(materialNames[i], sizeof(materialNames[i]), "Material%d", i + 1);
    }
    seqCounter = 0;
    
    // Save new layout and mark as current version.
    version = CURRENT_EEPROM_VERSION;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
    Serial.println("[STORAGE] EEPROM layout upgraded/reset. Default 2 scales initialized.");
    return;
  }

  EEPROM.get(ADDR_IS_PAIRED, isPaired);
  isPaired = true; // Always operational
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
    for (int i = 0; i < NUM_SCALES; i++) {
      if (strlen(materialNames[i]) == 0 || strncmp(materialNames[i], "Sensor ", 7) == 0) {
        snprintf(materialNames[i], sizeof(materialNames[i]), "Material%d", i + 1);
      }
    }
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
