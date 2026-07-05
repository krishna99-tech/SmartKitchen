#ifndef NETWORKMANAGER_H
#define NETWORKMANAGER_H
#include <Arduino.h>



void mqttCallback(char* topic, uint8_t* payload, unsigned int length);
void TaskNetwork(void* pvParameters);
#endif
