#ifndef BLEPROVISIONING_H
#define BLEPROVISIONING_H
#include <Arduino.h>
void setupProvisioning();
void handleProvisionButton();
bool isProvisioning();
void handleProvisioningTasks();
void startProvisioning();
void stopProvisioning();
#endif
