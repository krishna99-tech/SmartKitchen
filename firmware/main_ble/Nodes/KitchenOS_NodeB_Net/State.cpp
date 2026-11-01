#include "State.h"
#include "Config.h"

WiFiClientSecure wifiClient;
PubSubClient mqttClient(wifiClient);


SemaphoreHandle_t stateMutex = NULL;
SemaphoreHandle_t displayMutex = NULL;
SemaphoreHandle_t commsMutex = NULL;
QueueHandle_t eventQueue;

char materialName[32] = "Sensor";
char materialNames[6][32]; 
// dailyLimit and dailyLimits removed — limits are managed by the backend only.
float currentWeight[NUM_SCALES] = {0.0};
float lastStableWeight[NUM_SCALES] = {0.0};
long tareOffset[NUM_SCALES] = {0};
bool isPaired = false;
bool isTared[NUM_SCALES] = {false};
int activeScaleCount = NUM_SCALES;
uint32_t seqCounter = 0;
volatile bool isKitchenOccupied = false;

float oledLastConsumedWeight = 0.0;
float lastConsumedWeights[6] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0};
char oledLastConsumedDay[10] = "--";
char oledLastConsumedTime[10] = "--:--";

float weightHistory[NUM_SCALES][8];
int historyIndex[NUM_SCALES] = {0};
bool scaleIsStable[NUM_SCALES] = {false};

char lastTaredMaterial[32] = "Container";
char cloudAlertMessage[128] = "";

UIState currentUIState = UI_NORMAL;
unsigned long uiStateTimeout = 0;

bool displayOn = true;
float lastWeight = 0;
unsigned long lastActivityTime = 0; // MUST be set to millis() in setup()
float calibration_factors[NUM_SCALES] = {197.85f}; // per‑scale factors
bool calibrationActive[NUM_SCALES] = {false};
int calibratingScaleIndex = -1;
long calibration_raw_zero[NUM_SCALES] = {0};
