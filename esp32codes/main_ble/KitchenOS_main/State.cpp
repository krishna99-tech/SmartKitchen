#include "State.h"
#include "Config.h"

WiFiClientSecure wifiClient;
PubSubClient mqttClient(wifiClient);
HX711 scale;
Adafruit_ILI9341 tft = Adafruit_ILI9341(TFT_CS, TFT_DC, TFT_RST);

SemaphoreHandle_t stateMutex;
SemaphoreHandle_t displayMutex;
QueueHandle_t eventQueue;

char materialName[32] = "Sensor";
char materialNames[6][32]; 
float dailyLimit = 25.0;
float dailyLimits[6]; 
float currentWeight = 0.0;
float lastStableWeight = 0.0;
long tareOffset = 0;
bool isPaired = false;
bool isTared = false;
uint32_t seqCounter = 0;

float oledLastConsumedWeight = 0.0;
float lastConsumedWeights[6] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0};
char oledLastConsumedDay[10] = "--";
char oledLastConsumedTime[10] = "--:--";

float weightHistory[8];
int historyIndex = 0;
bool scaleIsStable = false;

UIState currentUIState = UI_NORMAL;
unsigned long uiStateTimeout = 0;

bool displayOn = true;
float lastWeight = 0;
unsigned long lastActivityTime = 0;
float calibration_factor = 197.85; // 308.5;  // calibartion factor - can change based on the cell mounting.
