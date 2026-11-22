#include "State.h"
#include "Config.h"

WiFiClientSecure wifiClient;
PubSubClient mqttClient(wifiClient);

SemaphoreHandle_t stateMutex = NULL;
SemaphoreHandle_t commsMutex = NULL;
QueueHandle_t eventQueue;

char materialName[32] = "Sensor";
char materialNames[NUM_SCALES][32]; 
// dailyLimit and dailyLimits removed — limits are managed by the backend only.
float currentWeight[NUM_SCALES] = {0.0};
float lastStableWeight[NUM_SCALES] = {0.0};
long tareOffset[NUM_SCALES] = {0};
bool isPaired = false;
bool isTared[NUM_SCALES] = {false};
int activeScaleCount = 0; // Dynamic scale count: 0 = unconfigured / unpaired; set during pairing
uint32_t seqCounter = 0;
volatile bool isKitchenOccupied = false;

float lastConsumedWeights[NUM_SCALES] = {0.0};
float calibration_factors[NUM_SCALES] = {197.85f}; // per-scale factors
