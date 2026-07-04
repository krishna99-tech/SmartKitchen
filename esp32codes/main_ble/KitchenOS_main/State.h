#ifndef STATE_H
#define STATE_H

#include <Arduino.h>
#include <WiFiClientSecure.h>
#include <PubSubClient.h>
#include <HX711.h>
#include <Adafruit_GFX.h>
#include <Adafruit_ILI9341.h>

extern WiFiClientSecure wifiClient;
extern PubSubClient mqttClient;
extern HX711 scale;
extern Adafruit_ILI9341 tft;

extern SemaphoreHandle_t stateMutex;
extern SemaphoreHandle_t displayMutex;
extern QueueHandle_t eventQueue;

struct UpdateMessage {
  uint8_t sensorIndex;
  float weight;
  time_t timestamp;
  bool isTare;
  bool isBootSync;
  uint32_t seq;
};

extern char materialName[32];
extern char materialNames[6][32]; 
extern float dailyLimit;
extern float dailyLimits[6]; 
extern float currentWeight;
extern float lastStableWeight;
extern float tareOffset;
extern bool isPaired;
extern bool isTared;
extern uint32_t seqCounter;

extern float oledLastConsumedWeight;
extern float lastConsumedWeights[6];
extern char oledLastConsumedDay[10];
extern char oledLastConsumedTime[10];

extern float weightHistory[15];
extern int historyIndex;
extern bool scaleIsStable;

enum UIState { UI_NORMAL, UI_PAIR_CONFIRM, UI_TARE_COMPLETE, UI_EVENT, UI_BLE_PROVISION };
extern UIState currentUIState;
extern unsigned long uiStateTimeout;

extern bool displayOn;
extern float lastWeight;
extern unsigned long lastActivityTime;
extern float calibration_factor;

#endif
