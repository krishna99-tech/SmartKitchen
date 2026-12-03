#ifndef SENSORMANAGER_H
#define SENSORMANAGER_H

#include <Arduino.h>

void TaskSensor(void* pvParameters);
void resetSensorState(int sIdx);

#endif
