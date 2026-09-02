#ifndef COMMS_MANAGER_B_H
#define COMMS_MANAGER_B_H

#include <Arduino.h>

void TaskCommsB(void *pvParameters);

// Utility to send commands to Node A
void sendCommandToNodeA(String cmd, String action = "", int sensorId = -1, String id = "");

#endif
