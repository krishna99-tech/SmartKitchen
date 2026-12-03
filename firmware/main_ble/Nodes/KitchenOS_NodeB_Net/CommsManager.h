#ifndef COMMS_MANAGER_B_H
#define COMMS_MANAGER_B_H

#include <Arduino.h>

void TaskCommsB(void *pvParameters);

// Utility to send commands to Node A
void sendCommandToNodeA(const String& cmd, const String& action = "", int sensorId = -1, const String& id = "");

#endif
