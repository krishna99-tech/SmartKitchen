#include "StorageManager.h"
#include "State.h"
#include "Config.h"
#include <SPIFFS.h>
#include <EEPROM.h>
#include <ArduinoJson.h>

void loadConfigFromSPIFFS() {
  // SPIFFS stores only display-only state: lastConsumedWeights, lastDay, lastTime.
  // Config data (isPaired, activeScaleCount, materialNames) lives exclusively in EEPROM.
  if (!SPIFFS.begin(true)) return;
  File file = SPIFFS.open("/config.json", "r");
  if (!file) return;

  StaticJsonDocument<1024> doc;
  DeserializationError error = deserializeJson(doc, file);
  file.close();
  if (error) return;

  // Read display timestamps
  const char* parsedDay = doc["lastDay"] | "--";
  const char* parsedTime = doc["lastTime"] | "--:--";
  strncpy(oledLastConsumedDay, parsedDay, sizeof(oledLastConsumedDay) - 1);
  oledLastConsumedDay[sizeof(oledLastConsumedDay) - 1] = '\0';
  strncpy(oledLastConsumedTime, parsedTime, sizeof(oledLastConsumedTime) - 1);
  oledLastConsumedTime[sizeof(oledLastConsumedTime) - 1] = '\0';

  // Read lastConsumedWeights - new flat array format, with fallback to old materials[] format
  if (doc.containsKey("lastWeights") && doc["lastWeights"].is<JsonArray>()) {
    JsonArray wArr = doc["lastWeights"].as<JsonArray>();
    for (size_t i = 0; i < wArr.size() && i < NUM_SCALES; i++) {
      lastConsumedWeights[i] = wArr[i].as<float>();
    }
  } else if (doc.containsKey("materials") && doc["materials"].is<JsonArray>()) {
    // Migration: read from old format that stored weights inside materials array
    JsonArray matArr = doc["materials"].as<JsonArray>();
    for (size_t i = 0; i < matArr.size() && i < NUM_SCALES; i++) {
      int sIdx = matArr[i]["sensorIndex"] | (int)i;
      if (sIdx >= 0 && sIdx < NUM_SCALES) {
        lastConsumedWeights[sIdx] = matArr[i]["lastWeight"] | 0.0f;
      }
    }
  }
}

void saveConfigToSPIFFS() {
  // SPIFFS stores only display-only state. Config data lives exclusively in EEPROM.
  if (!SPIFFS.begin(true)) return;
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;

  StaticJsonDocument<512> doc;
  doc["lastDay"] = oledLastConsumedDay;
  doc["lastTime"] = oledLastConsumedTime;

  JsonArray wArr = doc.createNestedArray("lastWeights");
  for (int i = 0; i < NUM_SCALES; i++) {
    wArr.add(lastConsumedWeights[i]);
  }

  serializeJson(doc, file);
  file.close();
  Serial.println("[STORAGE] Node A display state persisted to SPIFFS.");
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);

  uint8_t version = 0;
  EEPROM.get(ADDR_EEPROM_VERSION, version);

  if (version != 0x02 && version != 0x03 && version != 0x04 && version != 0x05 && version != CURRENT_EEPROM_VERSION) {
    // Layout changed or corrupted: reset state to safe defaults
    isPaired = false;
    activeScaleCount = 0;
    for (int i = 0; i < NUM_SCALES; i++) {
      isTared[i] = false;
      isCalibrated[i] = false;
      tareOffset[i] = 0;
      lastStableWeight[i] = 0.0;
      materialNames[i][0] = '\0';
    }
    seqCounter = 0;
    
    // Save new layout and mark as current version.
    version = CURRENT_EEPROM_VERSION;
    EEPROM.put(ADDR_EEPROM_VERSION, version);
    saveStateToEEPROM();
    Serial.println("[STORAGE] EEPROM layout upgraded/reset. Device unconfigured (unpaired).");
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
  if (version >= 0x05) {
    uint8_t sc = 0;
    EEPROM.get(ADDR_ACTIVE_SCALE_COUNT, sc);
    activeScaleCount = (sc >= 1 && sc <= NUM_SCALES) ? sc : 2;
    EEPROM.get(ADDR_MATERIAL_NAMES, materialNames);
    strncpy(materialName, materialNames[0], 31);
    materialName[31] = '\0';
  }
  if (version >= CURRENT_EEPROM_VERSION) {
    EEPROM.get(ADDR_IS_CALIBRATED, isCalibrated);
  } else {
    // Upgraded from v4/v5: preserve already-tared slots as calibrated, migrate to v6
    for (int i = 0; i < NUM_SCALES; i++) {
      isCalibrated[i] = isTared[i];
    }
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
  EEPROM.put(ADDR_IS_CALIBRATED, isCalibrated);
  EEPROM.put(ADDR_EEPROM_VERSION, version);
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
  isPaired = false;
  activeScaleCount = 0;
  materialName[0] = '\0';
  for (int i = 0; i < NUM_SCALES; i++) {
    isTared[i] = false;
    isCalibrated[i] = false;
    tareOffset[i] = 0;
    lastStableWeight[i] = 0.0f;
    materialNames[i][0] = '\0';
  }
}
