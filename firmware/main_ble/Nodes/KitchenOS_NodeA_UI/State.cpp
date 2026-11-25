#include "State.h"
#include "Config.h"

MultiHX711 multiScale;
// Use Hardware SPI (much faster and more reliable) instead of Software SPI
Adafruit_ILI9341 tft = Adafruit_ILI9341(TFT_CS, TFT_DC, TFT_RST);

SemaphoreHandle_t stateMutex;
SemaphoreHandle_t displayMutex;
SemaphoreHandle_t commsMutex = NULL;
SemaphoreHandle_t pirPresenceSem = NULL;
bool isHumanPresent = false;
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

float oledLastConsumedWeight = 0.0;
float lastConsumedWeights[NUM_SCALES] = {0.0};
float minConsumptionThresholds[NUM_SCALES] = {1.5f, 1.5f, 1.5f, 1.5f, 1.5f, 1.5f};
char oledLastConsumedDay[10] = "--";
char oledLastConsumedTime[10] = "--:--";

float weightHistory[NUM_SCALES][8];
int historyIndex[NUM_SCALES] = {0};
bool scaleIsStable[NUM_SCALES] = {false};

char lastTaredMaterial[32] = "Container";
char cloudAlertTitle[32] = "CLOUD ALERT";
char cloudAlertMessage[128] = "";
char sensorAlertMessage[NUM_SCALES][128] = {""};
bool hasSensorAlert[NUM_SCALES] = {false};

QueueHandle_t consumptionQueue = NULL;
QueueHandle_t alertQueue = NULL;
ConsumptionEvent currentConsumptionDisplay = {0, "Material", 0.0f, 0.0f, 0};
bool awaitingConsumptionConfirm[NUM_SCALES] = {false};
unsigned long consumptionConfirmTimestamp[NUM_SCALES] = {0};

UIState currentUIState = UI_BOOT_LOADING;
bool isCloudSynced = false;
unsigned long uiStateTimeout = 0;
char provisionedSSID[34] = "";
char bootLoadingStatus[64] = "Starting KitchenOS...";
bool bootSyncCompleted = false;

volatile bool displayOn = true;
volatile bool isWifiConnected = false;
volatile bool forceRedraw = false;
unsigned long lastActivityTime = 0; // MUST be set to millis() in setup()
float calibration_factors[NUM_SCALES] = {198.60}; // per‑scale factors
bool calibrationActive[NUM_SCALES] = {false};
int calibratingScaleIndex = -1;
int taringScaleIndex = -1;

long calibration_raw_zero[NUM_SCALES] = {0};
bool preCalibWasTared[NUM_SCALES] = {false};
long preCalibTareOffset[NUM_SCALES] = {0};
