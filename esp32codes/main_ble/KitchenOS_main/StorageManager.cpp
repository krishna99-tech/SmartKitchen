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
  StaticJsonDocument<256> doc;
  DeserializationError error = deserializeJson(doc, file);
  file.close();
  if (!error) {
    strcpy(materialName, doc["name"] | "Sensor");
    dailyLimit = doc["limit"] | 25.0;
    isPaired = doc["paired"] | false;
    
    for (int i=0; i<6; i++) {
      String kName = "d" + String(i) + "_name";
      String kLimit = "d" + String(i) + "_limit";
      String defName = "Sensor " + String(i);
      String parsedName = doc[kName] | defName;
      strcpy(materialNames[i], parsedName.c_str());
      dailyLimits[i] = doc[kLimit] | 0.0;
    }
  } else {
    strcpy(materialName, "Sensor");
    isPaired = false;
  }
}

void saveConfigToSPIFFS() {
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;
  StaticJsonDocument<256> doc;
  doc["name"] = materialName;
  doc["limit"] = dailyLimit;
  doc["paired"] = isPaired;
    
  for (int i=0; i<6; i++) {
    String kName = "d" + String(i) + "_name";
    String kLimit = "d" + String(i) + "_limit";
    doc[kName] = materialNames[i];
    doc[kLimit] = dailyLimits[i];
  }
    
  serializeJson(doc, file);
  file.close();
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);
  EEPROM.get(ADDR_IS_TARED, isTared);
  EEPROM.get(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.get(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.get(ADDR_SEQ_COUNTER, seqCounter);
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
  EEPROM.commit();
}

uint32_t nextSeq() {
  seqCounter++;
  saveStateToEEPROM();
  return seqCounter;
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
