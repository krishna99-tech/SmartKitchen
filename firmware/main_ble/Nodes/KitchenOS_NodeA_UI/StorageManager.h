#ifndef STORAGEMANAGER_H
#define STORAGEMANAGER_H
#include <stdint.h>
#include <Arduino.h>

void loadConfigFromSPIFFS();
void saveConfigToSPIFFS();
void loadStateFromEEPROM();
void saveStateToEEPROM();
uint32_t nextSeq();
void factoryReset();

bool hasPermanentCerts();
void savePermanentCerts(const String& cert, const String& key);
void loadPermanentCerts(String& cert, String& key);

#endif
