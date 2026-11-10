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
    activeScaleCount = doc["scaleCount"] | NUM_SCALES; // Load dynamic scale count, default to NUM_SCALES

    if (doc.containsKey("materials") && doc["materials"].is<JsonArray>()) {
      JsonArray matArr = doc["materials"].as<JsonArray>();
      for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
        int sIdx = matArr[i]["sensorIndex"] | (int)i;
        const char* rawName = matArr[i]["name"];
        char defaultName[32];
        snprintf(defaultName, sizeof(defaultName), "Sensor %d", (int)i);
        const char* mName = (rawName && strlen(rawName) > 0) ? rawName : defaultName;
        if (sIdx >= 0 && sIdx < NUM_SCALES) {
          strncpy(materialNames[sIdx], mName, 31);
          materialNames[sIdx][31] = '\0';
          lastConsumedWeights[sIdx] = matArr[i]["lastWeight"] | 0.0f;
        }
      }
    } else {
      for (int i = 0; i < NUM_SCALES; i++) {
        snprintf(materialNames[i], sizeof(materialNames[i]), "Sensor %d", i);
        lastConsumedWeights[i] = 0.0f;
      }
    }
    
    const char* parsedDay = doc["lastDay"] | "--";
    const char* parsedTime = doc["lastTime"] | "--:--";
    strncpy(oledLastConsumedDay, parsedDay, sizeof(oledLastConsumedDay) - 1);
    oledLastConsumedDay[sizeof(oledLastConsumedDay) - 1] = '\0';
    strncpy(oledLastConsumedTime, parsedTime, sizeof(oledLastConsumedTime) - 1);
    oledLastConsumedTime[sizeof(oledLastConsumedTime) - 1] = '\0';
  } else {
    strcpy(materialName, "Sensor");
    isPaired = false;
  }
}

void saveConfigToSPIFFS() {
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;
  StaticJsonDocument<1024> doc;
  doc["name"]   = materialNames[0];
  doc["paired"] = isPaired;
  doc["scaleCount"] = activeScaleCount;

  JsonArray matArr = doc.createNestedArray("materials");
  for (int i = 0; i < NUM_SCALES; i++) {
    JsonObject mObj = matArr.createNestedObject();
    mObj["sensorIndex"] = i;
    mObj["name"] = materialNames[i];
    mObj["lastWeight"] = lastConsumedWeights[i];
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
  return ++seqCounter;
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
