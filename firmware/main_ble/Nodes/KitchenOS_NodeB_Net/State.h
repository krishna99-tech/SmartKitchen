#ifndef STATE_H
#define STATE_H

#include <Arduino.h>
#include <WiFiClientSecure.h>
#include <PubSubClient.h>
#include "Config.h"

extern WiFiClientSecure wifiClient;
extern PubSubClient mqttClient;

extern SemaphoreHandle_t stateMutex;
extern SemaphoreHandle_t commsMutex;
extern QueueHandle_t eventQueue;

struct UpdateMessage {
  uint8_t sensorIndex;
  float weight;
  float preLiftWeight;
  float delta;
  char event[16];   // "lift_cycle", "tare", "boot_sync"
  char action[16];  // "consumption", "refill", ""
  time_t timestamp;
  bool isTare;
  bool isBootSync;
  uint32_t seq;
};

extern char materialName[32];
extern char materialNames[NUM_SCALES][32]; 
// dailyLimit / dailyLimits removed — limits live in the backend only.
extern float currentWeight[NUM_SCALES];
extern float lastStableWeight[NUM_SCALES];
extern long tareOffset[NUM_SCALES];
extern bool isPaired;
extern bool isTared[NUM_SCALES];
extern int activeScaleCount;
extern uint32_t seqCounter;
extern volatile bool isKitchenOccupied;

extern float lastConsumedWeights[NUM_SCALES];
extern float calibration_factors[NUM_SCALES]; // per-scale factors

#endif
