#ifndef NETWORKMANAGER_H
#define NETWORKMANAGER_H
#include <Arduino.h>

extern QueueHandle_t mqttPublishQueue;

typedef struct {
    char topic[100];
    char payload[256];
} MqttPublishMsg;

bool enqueueMqttPublish(const char* topic, const char* payload);

void mqttCallback(char* topic, uint8_t* payload, unsigned int length);
void TaskNetwork(void* pvParameters);
#endif
