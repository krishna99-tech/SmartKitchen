#ifndef STATE_H
#define STATE_H

#include <Arduino.h>
#include "Config.h"
#include "MultiHX711.h"
#include <Adafruit_GFX.h>
#include <Adafruit_ILI9341.h>

extern MultiHX711 multiScale;
extern Adafruit_ILI9341 tft;

extern SemaphoreHandle_t stateMutex;
extern SemaphoreHandle_t displayMutex;
extern SemaphoreHandle_t commsMutex;
extern SemaphoreHandle_t pirPresenceSem;
extern bool isHumanPresent;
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

extern float oledLastConsumedWeight;
extern float lastConsumedWeights[NUM_SCALES];
extern float minConsumptionThresholds[NUM_SCALES];
extern char oledLastConsumedDay[10];
extern char oledLastConsumedTime[10];

extern float weightHistory[NUM_SCALES][8];
extern int historyIndex[NUM_SCALES];
extern bool scaleIsStable[NUM_SCALES];

extern char lastTaredMaterial[32];
extern char cloudAlertTitle[32];
extern char cloudAlertMessage[128];
extern char sensorAlertMessage[NUM_SCALES][128];
extern bool hasSensorAlert[NUM_SCALES];

struct ConsumptionEvent {
  int scaleIdx;
  char materialName[32];
  float deltaGrams;       // amount consumed (positive, e.g. 25.0g)
  float remainingGrams;   // current remaining weight in container
  uint32_t timestampMs;
};

struct AlertItem {
  char title[32];
  char message[128];
  unsigned long durationMs;
  bool soundBuzzer;
};

extern QueueHandle_t consumptionQueue;
extern QueueHandle_t alertQueue;
extern ConsumptionEvent currentConsumptionDisplay;
extern bool awaitingConsumptionConfirm[NUM_SCALES];
extern unsigned long consumptionConfirmTimestamp[NUM_SCALES];

enum UIState { UI_BOOT_LOADING, UI_NORMAL, UI_PAIR_CONFIRM, UI_TARE_COMPLETE, UI_EVENT, UI_BLE_PROVISION, 
    UI_INVENTORY_ALERT, UI_APP_ALERT, UI_SYSTEM_ALERT,
    UI_CALIBRATING,
    UI_CALIBRATION_DONE,
    UI_TARE_PROMPT,
    UI_CONSUMPTION,
    UI_WIFI_CONFIRMED,
    UI_CLOUD_SYNC };
extern UIState currentUIState;
extern bool isCloudSynced;
extern unsigned long uiStateTimeout;
extern char provisionedSSID[34];
extern char bootLoadingStatus[64];
extern bool bootSyncCompleted;

extern volatile bool displayOn;
extern volatile bool isWifiConnected;
extern volatile bool forceRedraw;
extern unsigned long lastActivityTime;
extern float calibration_factors[NUM_SCALES]; // per‑scale factors
extern int calibratingScaleIndex; // -1 = none, otherwise 0..NUM_SCALES‑1
extern int taringScaleIndex;
extern long calibration_raw_zero[NUM_SCALES]; // temporary zero reading during calibration
extern bool calibrationActive[NUM_SCALES];
extern bool preCalibWasTared[NUM_SCALES];
extern long preCalibTareOffset[NUM_SCALES];

#endif
