#ifndef STORAGEMANAGER_H
#define STORAGEMANAGER_H
#include <stdint.h>
void loadConfigFromSPIFFS();
void saveConfigToSPIFFS();
void loadStateFromEEPROM();
void saveStateToEEPROM();
uint32_t nextSeq();
#endif
