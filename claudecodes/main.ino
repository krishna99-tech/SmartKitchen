#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <PubSubClient.h>
#include <HX711.h>
#include <ArduinoJson.h>
#include <EEPROM.h>
#include <SPIFFS.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

// ============================================================
// 1. CONFIGURATION – UPDATE THESE
// ============================================================

const char* WIFI_SSID = "LD207 4G";
const char* WIFI_PASSWORD = "Password";
const char* AWS_IOT_ENDPOINT = "a1sombvdxd9xpr-ats.iot.ap-south-1.amazonaws.com";

const char* DEVICE_ID = "scale_01";

// MQTT Topics (templated with DEVICE_ID at runtime via buildTopic())
const char* TOPIC_DATA = "kitchen/%s/data";
const char* TOPIC_COMMAND = "kitchen/%s/commands";
const char* TOPIC_STATUS = "kitchen/%s/status";

// GPIO Pins
const int LOADCELL_DT_PIN = 4;
const int LOADCELL_SCK_PIN = 5;
const int OLED_SDA = 21;
const int OLED_SCL = 22;
const int RESET_BTN_PIN = 0; // BOOT button for reset

// EEPROM Addresses
const int EEPROM_SIZE = 512;
const int ADDR_IS_PAIRED = 0;
const int ADDR_IS_TARED = 1;
const int ADDR_TARE_OFFSET = 10;
const int ADDR_LAST_STABLE_WEIGHT = 20;
const int ADDR_SEQ_COUNTER = 30; // uint32_t, monotonic across reboots

// Thresholds
const float MIN_EVENT_DELTA = 5.0; // Increased to 5.0 to filter out noise (2.1, 2.0, 2.3)
const float MAX_REASONABLE_DELTA = 2000.0;
const float STABILITY_THRESHOLD = 3.0; // Back to normal for faster locking
const int STABILITY_SAMPLES = 10; // Reduced from 20 to 10 for much faster response

// ============================================================
// 2. AWS CERTIFICATES
// ============================================================

const char* AWS_ROOT_CA = R"EOF(-----BEGIN CERTIFICATE-----
MIIDQTCCAimgAwIBAgITBmyfz5m/jAo54vB4ikPmljZbyjANBgkqhkiG9w0BAQsF
ADA5MQswCQYDVQQGEwJVUzEPMA0GA1UEChMGQW1hem9uMRkwFwYDVQQDExBBbWF6
b24gUm9vdCBDQSAxMB4XDTE1MDUyNjAwMDAwMFoXDTM4MDExNzAwMDAwMFowOTEL
MAkGA1UEBhMCVVMxDzANBgNVBAoTBkFtYXpvbjEZMBcGA1UEAxMQQW1hem9uIFJv
b3QgQ0EgMTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBALJ4gHHKeNXj
ca9HgFB0fW7Y14h29Jlo91ghYPl0hAEvrAIthtOgQ3pOsqTQNroBvo3bSMgHFzZM
9O6II8c+6zf1tRn4SWiw3te5djgdYZ6k/oI2peVKVuRF4fn9tBb6dNqcmzU5L/qw
IFAGbHrQgLKm+a/sRxmPUDgH3KKHOVj4utWp+UhnMJbulHheb4mjUcAwhmahRWa6
VOujw5H5SNz/0egwLX0tdHA114gk957EWW67c4cX8jJGKLhD+rcdqsq08p8kDi1L
93FcXmn/6pUCyziKrlA4b9v7LWIbxcceVOF34GfID5yHI9Y/QCB/IIDEgEw+OyQm
jgSubJrIqg0CAwEAAaNCMEAwDwYDVR0TAQH/BAUwAwEB/zAOBgNVHQ8BAf8EBAMC
AYYwHQYDVR0OBBYEFIQYzIU07LwMlJQuCFmcx7IQTgoIMA0GCSqGSIb3DQEBCwUA
A4IBAQCY8jdaQZChGsV2USggNiMOruYou6r4lK5IpDB/G/wkjUu0yKGX9rbxenDI
U5PMCCjjmCXPI6T53iHTfIUJrU6adTrCC2qJeHZERxhlbI1Bjjt/msv0tadQ1wUs
N+gDS63pYaACbvXy8MWy7Vu33PqUXHeeE6V/Uq2V8viTO96LXFvKWlJbYK8U90vv
o/ufQJVtMVT8QtPHRh8jrdkPSHCa2XV4cdFyQzR1bldZwgJcJmApzyMZFo6IQ6XU
5MsI+yMRQ+hDKXJioaldXgjUkK642M4UwtBV8ob2xJNDd2ZhwLnoQdeXeGADbkpy
rqXRfboQnoZsG4q5WTP468SQvvG5
-----END CERTIFICATE-----)EOF";

const char* DEVICE_CERT = R"EOF(-----BEGIN CERTIFICATE-----
MIIDWTCCAkGgAwIBAgIUTYrRwSOW8qFYaRexB7DnDfW4OmYwDQYJKoZIhvcNAQEL
BQAwTTFLMEkGA1UECwxCQW1hem9uIFdlYiBTZXJ2aWNlcyBPPUFtYXpvbi5jb20g
SW5jLiBMPVNlYXR0bGUgU1Q9V2FzaGluZ3RvbiBDPVVTMB4XDTI2MDYyMDEyMTE0
MFoXDTQ5MTIzMTIzNTk1OVowHjEcMBoGA1UEAwwTQVdTIElvVCBDZXJ0aWZpY2F0
ZTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAOnk3EK+bqdXsMaYk7CD
4ytdvUa+gLcLPQdE7c3CQrC4vvpGKg58wfChAyuyRLdCsjjMMFyFqeHid9QnBAz2
j4vjoaxgXpZ/cCZO+GYnTcTYVpOB6Tl0cDEh9RVX4yKAFy5yuF4XhBQGlsaCra64
jyBJKT2RYRLg4di1NcsUpWXpmZV+DmYDpBBEi0UTDBk0BBc25ytp9bk8li+YlgRU
5bkzEApDbdGdMo1SFQnrLnZpDNDVe7vcO19UiKkC5zvndqVYXYAEa94xuBIIf4ex
CcMxmG/7//dmIxAnRF7sbnlOw5mpVCVn3jJrMax69l2DXFQvBNWfitVoca9RiVs8
B3MCAwEAAaNgMF4wHwYDVR0jBBgwFoAUgqo7xU40TwpoAx9jP3beI5eUp7kwHQYD
VR0OBBYEFEu2PDBq+gJYKh9vtRdr/PYL/JmMMAwGA1UdEwEB/wQCMAAwDgYDVR0P
AQH/BAQDAgeAMA0GCSqGSIb3DQEBCwUAA4IBAQDLm/6qln0DeNW3++0P0j11cMzG
P1HDL8j2C7IpTqN3BUFDbCJ0hfjA7MZY47WHw9GmEmpxLX7tKnOQn7ZxABL+Jf6N
ceYg7Cezl4fKeii7Qm5mfubWWUBwQjRS0wH1waUhvxYEoqbz5cVzNfVIdqm+FcRm
fdLsU3ttiGrqAOmJDYMleZ3hHFL94xNc/LeF8shEWAFy2jvYNr7C/ZlYNzic/ppM
1leXLdqgPaTSY3TIVlkOxDgU468oR6Yhy9lVgtZ79npYr/KBZhYUolIfkrAxo8Zw
b7SkxNr/8KLu/MSLhxrvqZ2PRSW0ufOvjBc2ev8P3sG7SPD9cOa5tGJk//Eg
-----END CERTIFICATE-----)EOF";

const char* DEVICE_KEY = R"EOF(-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEA6eTcQr5up1ewxpiTsIPjK129Rr6Atws9B0TtzcJCsLi++kYq
DnzB8KEDK7JEt0KyOMwwXIWp4eJ31CcEDPaPi+OhrGBeln9wJk74ZidNxNhWk4Hp
OXRwMSH1FVfjIoAXLnK4XheEFAaWxoKtrriPIEkpPZFhEuDh2LU1yxSlZemZlX4O
ZgOkEESLRRMMGTQEFzbnK2n1uTyWL5iWBFTluTMQCkNt0Z0yjVIVCesudmkM0NV7
u9w7X1SIqQLnO+d2pVhdgARr3jG4Egh/h7EJwzGYb/v/92YjECdEXuxueU7DmalU
JWfeMmsxrHr2XYNcVC8E1Z+K1Whxr1GJWzwHcwIDAQABAoIBAE5MOdvyCfLlLR1e
aFp33C1hRQKQtWARWA296mmt9UtZnT0FDgEpjHb0P656D/zVS/otiKcAa91dRcX0
haudQnKO8klVPXTeFnoMh6US1TrnPRxGKf/81a3s8zGA6V1cSeZXqxZ8gs99YS31
AxVxXSBuvWqJ51g9hf1YtDhWogPaKoakaG0LSxse3fGknRyRzIZbUu/Aj1HB/15O
Q6ltfjRDMxEKOtLvSz/BXGCo/BQUptoH3b7tnXAL85FIPbB3SR1Xt3BBgqfixlXy
DgfRYB6DS1CKiBYKRr3VI8Z9lAdv4HDzpokSjS+1BgUgl/mbEzNKTRgzWnJiuCmH
tV9JiuECgYEA/lvjkjRKdcIjLm/yvMHLwXpCjsgIvIAjdZfOlucsfp/sAEAhg703
iPzVo7jtKtEKOsWms2bv0AAnptXrQdIAkCCEeyc8fsP9Jx+ioBVI/HFdlJyeW+YU
s7jqbsvzTtmTvSfC3mrh+W/Kv3ZrKK0KdvIVTSH4inTQu7EwXGsIJNECgYEA62cr
qqFlccTWJTOo3y35AnHsCKGyVPqtsSQ29ZuEPWXI31CfZr8P+hD5k5BWZWra3Bga
clLygZfMj7WGrKDcpge6tKQIeoLMd4wd+HFZ/fELAvnK7DtkKm+LgmRjMqHSA5OQ
O+nQuNkNM6dGsSI35FEsypxkMMVBt712i4ZkSQMCgYEAxndsWefzMW8JhHJVNHMC
STTcOgxaxLo28MpCp/w4+5RM0OU5QVGiw4CEMftZEs+I69LM/66R7/ou9j50EieJ
yOuWc4Fp8n96R8ynV8FD8bWDDzIlXg9ol9LxGQKKFjwuyqj7pBBBwh84U6xScKqU
P7skY8rd4yrCs7DNy064TAECgYAynRUzc85G/uZ4Szo0+kJ+9xWj6XhZcyijXMEA
X/a36Mme0kvjoJMD1mCDDNa2qZnzFq+hAxqnKIdQItyZA2FNxX2sV1SHWtYxogvT
njOWORyAAEtULZTk1uTtHT6C5W4tXK33Y9d/1xNSltXJQi04RwfVbHjST6dIpVD2
wOeRFwKBgQDH6eQDd//5ylHvFrvuH1oEp84xRPHJQRUmJD2NhmOlt1UQNDojedjF
8NND+I+R9Iw6FOfWAf/CHJJdlyC4LrRZDs4Lpc5rQl2xrgoThbG9xWiyGEpeTH2v
1ciC1VTf91h7rOA3mYTMarHf4Ajf2L46+0b1Xx4AmNfNh4qhIsfeUA==
-----END RSA PRIVATE KEY-----)EOF";

// ============================================================
// 3. GLOBAL OBJECTS & FREERTOS PRIMITIVES
// ============================================================

WiFiClientSecure wifiClient;
PubSubClient mqttClient(wifiClient);
HX711 scale;

// Calibration
float calibration_factor = 308.5;

// Auto Display Sleep
bool displayOn = true;
float lastWeight = 0;
unsigned long lastActivityTime = 0;

Adafruit_SSD1306 display(128, 64, &Wire, -1);

SemaphoreHandle_t stateMutex;
SemaphoreHandle_t displayMutex;
QueueHandle_t eventQueue;

struct UpdateMessage {
  uint8_t sensorIndex;
  float weight;
  time_t timestamp;
  bool isTare;
  bool isBootSync;    // true = "device just woke up, here's current state" —
                       // NOT a real consumption/refill event. Backend must
                       // not log this to the Activity table as inventory
                       // movement, only use it to refresh last-known-state.
  uint32_t seq;        // Monotonic per-device sequence number, survives retries
};

// ============================================================
// 4. STATE VARIABLES (Protected by stateMutex)
// ============================================================

char materialName[32] = "Sensor";
char materialNames[6][32]; // Added for multi-sensor support
float dailyLimit = 25.0;
float dailyLimits[6]; // Added for multi-sensor support
float currentWeight = 0.0;
float lastStableWeight = 0.0;
float tareOffset = 0.0;
bool isPaired = false;
bool isTared = false;
uint32_t seqCounter = 0; // Persisted; incremented once per enqueued event, never reused

// OLED Data from Cloud
float oledLastConsumedWeight = 0.0;
char oledLastConsumedDay[10] = "--";
char oledLastConsumedTime[10] = "--:--";

// Stability tracking (RAM only, reset on boot)
float weightHistory[STABILITY_SAMPLES];
int historyIndex = 0;
bool scaleIsStable = false;

// UI State overrides
enum UIState { UI_NORMAL, UI_PAIR_CONFIRM, UI_TARE_COMPLETE, UI_EVENT };
UIState currentUIState = UI_NORMAL;
unsigned long uiStateTimeout = 0;

// Safely builds a topic string like "kitchen/scale_a1b2c3d4e5f6/data" into
// the caller's buffer, using snprintf (bounds-checked) instead of sprintf.
// Returns the buffer for convenient inline use.
char* buildTopic(char* outBuf, size_t outBufSize, const char* fmt) {
  snprintf(outBuf, outBufSize, fmt, DEVICE_ID);
  return outBuf;
}

// ============================================================
// 5. STORAGE HELPERS (Must be called with Mutex OR in Setup)
// ============================================================

void loadConfigFromSPIFFS() {
  if (!SPIFFS.begin(true)) {
    strcpy(materialName, "Sensor");
    isPaired = false;
    return;
  }
  File file = SPIFFS.open("/config.json", "r");
  if (!file) {
    strcpy(materialName, "Sensor");
    isPaired = false;
    return;
  }
  StaticJsonDocument<256> doc;
  DeserializationError error = deserializeJson(doc, file);
  file.close();
  if (!error) {
    strcpy(materialName, doc["name"] | "Sensor");
    dailyLimit = doc["limit"] | 25.0;
    isPaired = doc["paired"] | false;
  } else {
    strcpy(materialName, "Sensor");
    isPaired = false;
  }
}

void saveConfigToSPIFFS() {
  File file = SPIFFS.open("/config.json", "w");
  if (!file) return;
  StaticJsonDocument<256> doc;
  doc["name"] = materialName;
  doc["limit"] = dailyLimit;
  doc["paired"] = isPaired;
  serializeJson(doc, file);
  file.close();
}

void loadStateFromEEPROM() {
  EEPROM.begin(EEPROM_SIZE);
  EEPROM.get(ADDR_IS_TARED, isTared);
  EEPROM.get(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.get(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.get(ADDR_SEQ_COUNTER, seqCounter);

  if (isnan(lastStableWeight) || lastStableWeight < 0) lastStableWeight = 0;
  if (seqCounter == 0xFFFFFFFF) seqCounter = 0; // Uninitialized EEPROM reads as 0xFF bytes
}

void saveStateToEEPROM() {
  EEPROM.put(ADDR_IS_TARED, isTared);
  EEPROM.put(ADDR_TARE_OFFSET, tareOffset);
  EEPROM.put(ADDR_LAST_STABLE_WEIGHT, lastStableWeight);
  EEPROM.put(ADDR_SEQ_COUNTER, seqCounter);
  EEPROM.commit();
}

// Returns the next sequence number, persisting it immediately so a crash or
// power loss right after enqueueing can't cause the number to be reused.
// Caller must hold stateMutex.
uint32_t nextSeq() {
  seqCounter++;
  saveStateToEEPROM();
  return seqCounter;
}

// ============================================================
// 6. OLED RENDER HELPERS (Called by TaskDisplay)
// ============================================================

void drawPairingMode() {
  display.setCursor(0, 0);
  display.println("=== PAIRING MODE ===");
  display.setCursor(0, 18);
  display.println("Scan QR with App");
  display.setCursor(0, 36);
  display.print("ID: "); display.println(DEVICE_ID);
}

void drawPairingConfirm(const char* name, float limit) {
  display.setCursor(0, 0);
  display.print("Name: "); display.println(name);
  display.setCursor(0, 20);
  display.print("Limit: "); display.print(limit, 0); display.println("g");
  display.setCursor(0, 40);
  display.println("Tap CONFIRM in App");
}

void drawTareComplete() {
  display.setCursor(0, 0);
  display.println("=== TARE COMPLETE ===");
  display.setCursor(0, 20);
  display.println("Container zeroed!");
  display.setCursor(0, 40);
  display.println("Syncing...");
}



void drawMainDashboard(const char* name, float weight, float lastConsumed, const char* day, const char* timeStr) {
  display.setTextSize(1);
  display.setCursor(0, 0);
  if (weight < -5.0) {
    display.print("CONTAINER REMOVED");
  } else {
    display.print("LAST CONSUMED:");
  }
  
  display.setTextSize(4);
  display.setCursor(0, 18);
  display.print(lastConsumed, 0);
  display.setTextSize(2);
  display.print("g");
  
  display.setTextSize(1);
  display.setCursor(0, 54);
  display.print("Time: "); display.print(day); display.print(" "); display.print(timeStr);
}

// ============================================================
// 7. MQTT CALLBACK (Network Task context)
// ============================================================

void setUIState(UIState s, unsigned long durationMs = 0) {
  xSemaphoreTake(stateMutex, portMAX_DELAY);
  currentUIState = s;
  if (durationMs > 0) {
    uiStateTimeout = millis() + durationMs;
  } else {
    uiStateTimeout = 0;
  }
  xSemaphoreGive(stateMutex);
}

void mqttCallback(char* topic, byte* payload, unsigned int length) {
  String message = String((char*)payload).substring(0, length);
  Serial.printf("Command: %s\n", message.c_str());

  StaticJsonDocument<512> doc;
  if (deserializeJson(doc, message)) return;

  String action = doc["action"] | "";

  if (action == "pair_confirm") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    String name = doc["d0_name"] | "Sensor";
    name.toCharArray(materialName, 32);
    dailyLimit = doc["d0_limit"] | 25.0;
    
    // Parse configurations for all 6 sensors
    for (int i=0; i<6; i++) {
      String kName = "d" + String(i) + "_name";
      String kLimit = "d" + String(i) + "_limit";
      String sn = doc[kName] | ("Sensor " + String(i));
      sn.toCharArray(materialNames[i], 32);
      dailyLimits[i] = doc[kLimit] | 0.0;
    }

    isPaired = true;
    saveConfigToSPIFFS();
    saveStateToEEPROM();
    xSemaphoreGive(stateMutex);

    setUIState(UI_PAIR_CONFIRM, 5000); // show for 5s then fallback to tare

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "paired";
    char topicBuf[100];
    buildTopic(topicBuf, sizeof(topicBuf), TOPIC_COMMAND);
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "tare") {
    // We must tare the scale. 
    // Mutex is needed to protect scale since SensorTask reads it.
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    scale.tare();
    tareOffset = scale.get_offset();
    currentWeight = 0.0;
    lastStableWeight = 0.0;
    oledLastConsumedWeight = 0.0;
    strcpy(oledLastConsumedDay, "--");
    strcpy(oledLastConsumedTime, "--:--");
    for (int i = 0; i < STABILITY_SAMPLES; i++) weightHistory[i] = 0.0;
    historyIndex = 0;
    isTared = true;
    saveStateToEEPROM();
    
    // Dispatch tare event to Lambda
    UpdateMessage msg;
    msg.seq = nextSeq();
    msg.weight = 0.0;
    time_t now; time(&now);
    msg.timestamp = now;
    msg.isTare = true;
    msg.isBootSync = false;
    xQueueSend(eventQueue, &msg, portMAX_DELAY);
    
    xSemaphoreGive(stateMutex);

    setUIState(UI_TARE_COMPLETE, 5000);

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "tared";
    char topicBuf[100];
    buildTopic(topicBuf, sizeof(topicBuf), TOPIC_COMMAND);
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "sync") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    saveConfigToSPIFFS();
    saveStateToEEPROM();
    xSemaphoreGive(stateMutex);

    setUIState(UI_NORMAL);

    StaticJsonDocument<200> confirmDoc;
    confirmDoc["status"] = "synced";
    char topicBuf[100];
    buildTopic(topicBuf, sizeof(topicBuf), TOPIC_COMMAND);
    char buf[256]; serializeJson(confirmDoc, buf);
    mqttClient.publish(topicBuf, buf);
  }
  else if (action == "update_dashboard") {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    String matName = doc["materialName"] | "Sensor";
    matName.toCharArray(materialName, 32);
    oledLastConsumedWeight = doc["lastConsumedWeight"] | 0.0;
    String day = doc["lastConsumedDay"] | "--";
    String timeStr = doc["lastConsumedTime"] | "--:--";
    day.toCharArray(oledLastConsumedDay, 10);
    timeStr.toCharArray(oledLastConsumedTime, 10);
    xSemaphoreGive(stateMutex);
  }
}

// ============================================================
// 8. RTOS TASKS
// ============================================================

// TaskNetwork: Handles WiFi, MQTT, and Queue publishing (Pinned to Core 0)
void TaskNetwork(void* pvParameters) {
  unsigned long lastWifiAttempt = 0;
  bool timeSynced = false;

  while (true) {
    if (WiFi.status() != WL_CONNECTED) {
      if (millis() - lastWifiAttempt > 10000 || lastWifiAttempt == 0) {
        Serial.println("WiFi connecting...");
        WiFi.disconnect();
        WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
        lastWifiAttempt = millis();
        timeSynced = false;
      }
    } else {
      if (!timeSynced) {
        Serial.print("Syncing time via NTP");
        // Use IST offset (19800 seconds = 5.5 hours)
        configTime(19800, 0, "pool.ntp.org", "time.nist.gov");
        time_t now = time(nullptr);
        while (now < 1600000000) { // Wait until year > 2020
          vTaskDelay(pdMS_TO_TICKS(500));
          Serial.print(".");
          now = time(nullptr);
        }
        Serial.println("\nTime synced!");

        wifiClient.setCACert(AWS_ROOT_CA);
        wifiClient.setCertificate(DEVICE_CERT);
        wifiClient.setPrivateKey(DEVICE_KEY);
        mqttClient.setServer(AWS_IOT_ENDPOINT, 8883);
        mqttClient.setCallback(mqttCallback);
        
        timeSynced = true;
      }

      if (!mqttClient.connected()) {
        char statusTopic[40];
        buildTopic(statusTopic, sizeof(statusTopic), TOPIC_STATUS);

        // LWT: if this device drops off ungracefully (power loss, crash,
        // WiFi blackout) the broker publishes this retained message on our
        // behalf. Without this, the backend's Connections/Devices table has
        // no way to learn the device went offline except a connect timeout.
        bool connected = mqttClient.connect(
          DEVICE_ID,
          statusTopic,   // willTopic
          1,             // willQos
          true,          // willRetain
          "offline"      // willMessage
        );

        if (connected) {
          char topicBuf[100];
          buildTopic(topicBuf, sizeof(topicBuf), TOPIC_COMMAND);
          mqttClient.subscribe(topicBuf);

          // Explicit "online" retained status, mirroring the LWT topic, so
          // the backend can tell connected vs. ungracefully-dropped apart
          // from a clean $disconnect.
          mqttClient.publish(statusTopic, "online", true);

          Serial.println("MQTT Connected");
        } else {
          Serial.print("MQTT Connect failed, state=");
          Serial.print(mqttClient.state());
          Serial.println(". Retrying in 5 seconds...");
          vTaskDelay(pdMS_TO_TICKS(5000));
        }
      } else {
        mqttClient.loop();
        
        // --- LIVE WEIGHT PUBLISHING LOOP ---
        static unsigned long lastLivePublish = 0;
        if (millis() - lastLivePublish >= 250) {
           lastLivePublish = millis();
           xSemaphoreTake(stateMutex, portMAX_DELAY);
           // Publish live weights for all configured sensors
           StaticJsonDocument<256> liveDoc;
           liveDoc["m0"] = currentWeight; // Base logic for 1st sensor
           
           // For a full multi-sensor board, you would populate m1..m5 here:
           // liveDoc["m1"] = sensor1Weight;
           // liveDoc["m2"] = sensor2Weight;
           // etc...
           
           char liveBuf[256];
           serializeJson(liveDoc, liveBuf);
           char liveTopic[100];
           buildTopic(liveTopic, sizeof(liveTopic), "live");
           mqttClient.publish(liveTopic, liveBuf);
           xSemaphoreGive(stateMutex);
        }
        
        // Process any outgoing telemetry events in the queue.
        //
        // IMPORTANT: we PEEK first, publish, and only RECEIVE (i.e. remove
        // from the queue) if the publish actually succeeded. Previously this
        // used xQueueReceive up front, which removed the message regardless
        // of whether publish() succeeded — any failed publish (e.g. MQTT
        // buffer full, mid-publish disconnect) silently lost that
        // consumption/tare event forever, with no retry and no trace.
        //
        // We only attempt one publish per loop iteration here so a stuck
        // connection can't spin-loop; mqttClient.loop() and the outer 50ms
        // task delay still run every iteration regardless.
        UpdateMessage msg;
        if (xQueuePeek(eventQueue, &msg, 0) == pdPASS) {
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          char nameBuf[32]; strcpy(nameBuf, materialName);
          xSemaphoreGive(stateMutex);

          StaticJsonDocument<200> doc;
          doc["device"] = DEVICE_ID;
          doc["sensorIndex"] = msg.sensorIndex; // Include which sensor triggered the event
          doc["weight"] = msg.weight;
          doc["seq"] = msg.seq; // lets the backend dedupe a retried/replayed publish

          long ts = (long)msg.timestamp;
          if (ts < 1600000000) { // If time was not synced when event was queued
            time_t now = time(nullptr);
            ts = (long)now;
          }
          doc["timestamp"] = ts;

          if (msg.isTare) {
            doc["event"] = "tare";
          } else if (msg.isBootSync) {
            // Distinguishes "device just woke up, here's current state" from
            // a real consumption/refill event — backend must not log this
            // as inventory movement, only refresh last-known-state with it.
            doc["event"] = "boot_sync";
          }

          char jsonBuffer[256];
          serializeJson(doc, jsonBuffer);
          char topicBuf[100];
          buildTopic(topicBuf, sizeof(topicBuf), TOPIC_DATA);

          if (mqttClient.publish(topicBuf, jsonBuffer)) {
            // Confirmed sent — now safe to drop from the queue.
            xQueueReceive(eventQueue, &msg, 0);
          } else {
            Serial.printf("Publish failed for seq=%lu, will retry next loop\n",
                          (unsigned long)msg.seq);
            // Leave it in the queue. mqttClient.loop() above may also detect
            // the underlying connection as dead on the next iteration, which
            // routes us back into the reconnect branch above.
          }
        }
      }
    }
    vTaskDelay(pdMS_TO_TICKS(50)); // Yield to IDLE task
  }
}

// TaskSensor: Reads HX711 and handles event logic (Pinned to Core 1)
void TaskSensor(void* pvParameters) {
  TickType_t xLastWakeTime = xTaskGetTickCount();
  const TickType_t xFrequency = pdMS_TO_TICKS(100); // 10Hz polling for ultra-fast response

  unsigned long stableTimestamp = 0;
  bool eventSentForCurrentStability = false;
  const unsigned long DEBOUNCE_TIME = 500; // Wait just 0.5s to settle
  
  float unstableMin = 9999.0;
  float unstableMax = -9999.0;
  float weightBeforeUnstable = 0.0;

  while (true) {
    vTaskDelayUntil(&xLastWakeTime, xFrequency);

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared = isTared;
    xSemaphoreGive(stateMutex);

    if (!paired || !tared) continue;

    xSemaphoreTake(stateMutex, portMAX_DELAY);
    float raw = scale.get_units(1); // Non-blocking if properly timed
    weightHistory[historyIndex] = raw;
    historyIndex = (historyIndex + 1) % STABILITY_SAMPLES;

    float sum = 0; int count = 0;
    float minVal = 9999.0, maxVal = -9999.0;
    for (int i = 0; i < STABILITY_SAMPLES; i++) {
      sum += weightHistory[i]; count++; 
      if (weightHistory[i] < minVal) minVal = weightHistory[i];
      if (weightHistory[i] > maxVal) maxVal = weightHistory[i];
    }
    float rawAvg = (count > 0) ? (sum / count) : raw;
    const float HYSTERESIS = 1.5;
    if (abs(rawAvg - currentWeight) > HYSTERESIS) {
      currentWeight = rawAvg;
    }
    // Let currentWeight be negative to detect container removal

    bool stableNow = (count > 0) && ((maxVal - minVal) < STABILITY_THRESHOLD);

    if (!stableNow) {
      if (raw < unstableMin) unstableMin = raw;
      if (raw > unstableMax) unstableMax = raw;
    }

    // Event detection
    if (stableNow && !scaleIsStable) {
      stableTimestamp = millis();
      eventSentForCurrentStability = false;
    } else if (!stableNow && scaleIsStable) {
      weightBeforeUnstable = currentWeight;
    }

    // Periodically sync slow drift to backend without triggering false events
    if (stableNow && scaleIsStable && (millis() - stableTimestamp > 60000)) { // Every 1 minute of stability
      if (currentWeight >= 5.0) {
        float actualWeight = currentWeight < 0 ? 0 : currentWeight;
        float totalDelta = lastStableWeight - actualWeight;
        if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
          UpdateMessage msg;
          msg.weight = actualWeight;
          time_t now;
          time(&now);
          msg.timestamp = now;
          msg.isTare = false;
          msg.isBootSync = true; // Sync silently
          
          lastStableWeight = actualWeight;
          msg.seq = nextSeq();
          xQueueSend(eventQueue, &msg, portMAX_DELAY);
        }
      }
      stableTimestamp = millis(); // Reset timer
    }

    if (stableNow && !eventSentForCurrentStability && (millis() - stableTimestamp > DEBOUNCE_TIME)) {
      eventSentForCurrentStability = true;
      
      // User prefers taring the scale empty. When the container is removed, the weight drops to ~0g.
      // Therefore, any weight below 5.0g means the scale is empty (container is off).
      if (currentWeight < 5.0) {
        // Container was removed from scale. Do nothing yet!
        unstableMin = 9999.0;
        unstableMax = -9999.0;
      } else {
        float actualWeight = currentWeight < 0 ? 0 : currentWeight;
        float totalDelta = lastStableWeight - actualWeight;
        float bumpDelta = weightBeforeUnstable - actualWeight;
        
        if (abs(bumpDelta) < MIN_EVENT_DELTA) {
          // Weight didn't change much during the unstable period (likely just a bump).
          // If there is accumulated drift, sync it silently to the backend.
          if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
            UpdateMessage msg;
            msg.weight = actualWeight;
            time_t now;
            time(&now);
            msg.timestamp = now;
            msg.isTare = false;
            msg.isBootSync = true; // Sync silently
            
            lastStableWeight = actualWeight;
            msg.seq = nextSeq(); 
            xQueueSend(eventQueue, &msg, portMAX_DELAY);
          } else {
            lastStableWeight = actualWeight; // Small drift, just update locally
          }
        } else if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
          // Real consumption or refill event
          UpdateMessage msg;
          msg.weight = actualWeight;
          time_t now;
          time(&now);
          msg.timestamp = now;
          msg.isTare = false;
          msg.isBootSync = false;
          
          lastStableWeight = actualWeight;
          msg.seq = nextSeq(); // also persists lastStableWeight via saveStateToEEPROM()
          
          // Send to Network Task
          xQueueSend(eventQueue, &msg, portMAX_DELAY);
        }
        
        unstableMin = 9999.0;
        unstableMax = -9999.0;
      }
    }
    scaleIsStable = stableNow;
    xSemaphoreGive(stateMutex);
  }
}

// TaskDisplay: Updates OLED (Pinned to Core 1)
void TaskDisplay(void* pvParameters) {
  while (true) {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared = isTared;
    float weight = currentWeight;
    float lastConsumed = oledLastConsumedWeight;
    char dayStr[10]; strcpy(dayStr, oledLastConsumedDay);
    char timeStr[10]; strcpy(timeStr, oledLastConsumedTime);
    float limit = dailyLimit;
    char nameBuf[32]; strcpy(nameBuf, materialName);
    UIState ui = currentUIState;
    unsigned long uiTimeout = uiStateTimeout;
    xSemaphoreGive(stateMutex);

    xSemaphoreTake(displayMutex, portMAX_DELAY);
    if (abs(weight - lastWeight) > 5.0 || ui != UI_NORMAL) {
      lastActivityTime = millis();
      lastWeight = weight;
      if (!displayOn) {
        display.ssd1306_command(SSD1306_DISPLAYON);
        displayOn = true;
      }
    }

    if (displayOn && ui == UI_NORMAL && (millis() - lastActivityTime > 30000)) {
      display.ssd1306_command(SSD1306_DISPLAYOFF);
      displayOn = false;
    }

    if (!displayOn) {
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(1000));
      continue;
    }

    display.clearDisplay();
    display.setTextSize(1);

    if (uiTimeout > 0 && millis() > uiTimeout) {
      xSemaphoreTake(stateMutex, portMAX_DELAY);
      currentUIState = UI_NORMAL;
      uiStateTimeout = 0;
      xSemaphoreGive(stateMutex);
      ui = UI_NORMAL;
    }

    if (ui == UI_PAIR_CONFIRM) {
      drawPairingConfirm(nameBuf, limit);
    } 
    else if (ui == UI_TARE_COMPLETE) {
      drawTareComplete();
    }
    else if (ui == UI_EVENT) {
      drawMainDashboard(nameBuf, weight, lastConsumed, dayStr, timeStr);
    }
    else {
      if (!paired) drawPairingMode();
      else if (!tared) {
        display.setCursor(0, 0);
        display.println("=== WAITING ===");
        display.setCursor(0, 20);
        display.println("Please Tare in App");
      }
      else drawMainDashboard(nameBuf, weight, lastConsumed, dayStr, timeStr);
    }

    display.display();
    xSemaphoreGive(displayMutex);

    vTaskDelay(pdMS_TO_TICKS(1000)); // Update OLED every 1 sec
  }
}

// TaskButton: Monitors the BOOT button for a long press to erase config
void TaskButton(void* pvParameters) {
  pinMode(RESET_BTN_PIN, INPUT_PULLUP);
  unsigned long pressTime = 0;
  bool isPressed = false;

  while (true) {
    if (digitalRead(RESET_BTN_PIN) == LOW) {
      if (!isPressed) {
        isPressed = true;
        pressTime = millis();
      } else if (millis() - pressTime > 3000) {
        // Held for 3 seconds -> Erase
        Serial.println("Reset button held! Erasing config and resetting...");
        
        xSemaphoreTake(displayMutex, portMAX_DELAY);
        display.clearDisplay();
        display.setCursor(0, 0);
        display.setTextSize(2);
        display.println("RESETTING");
        display.setTextSize(1);
        display.setCursor(0, 24);
        display.println("Erasing config...");
        display.display();
        
        SPIFFS.begin(true);
        SPIFFS.remove("/config.json");
        
        EEPROM.begin(EEPROM_SIZE);
        for (int i = 0; i < EEPROM_SIZE; i++) {
          EEPROM.write(i, 0);
        }
        EEPROM.commit();
        
        vTaskDelay(pdMS_TO_TICKS(1500));
        ESP.restart();
      }
    } else {
      isPressed = false;
    }
    vTaskDelay(pdMS_TO_TICKS(100)); // Check 10 times a second
  }
}

// ============================================================
// 9. SETUP & LOOP
// ============================================================

void setup() {
  Serial.begin(115200);

  // Must run before anything else: every other subsystem (pairing display,
  // MQTT topics/client ID, EEPROM/SPIFFS scoping) depends on DEVICE_ID.
  Serial.print("Device ID: ");
  Serial.println(DEVICE_ID);

  // Initialize FreeRTOS Primitives
  stateMutex = xSemaphoreCreateMutex();
  displayMutex = xSemaphoreCreateMutex();
  eventQueue = xQueueCreate(10, sizeof(UpdateMessage));

  loadConfigFromSPIFFS();
  loadStateFromEEPROM();

  scale.begin(LOADCELL_DT_PIN, LOADCELL_SCK_PIN);
  scale.set_scale(calibration_factor); 
  
  if (isTared) {
    scale.set_offset((long)tareOffset);
  } else {
    scale.tare();
  }

  delay(500);
  currentWeight = scale.get_units(5);

  if (isPaired && isTared && currentWeight >= -5.0) {
    float actualWeight = currentWeight < 0 ? 0 : currentWeight;

    // NOTE: we intentionally do NOT compare actualWeight against
    // lastStableWeight here and do NOT update lastStableWeight on boot.
    // Doing so previously made a brownout/reboot indistinguishable from a
    // real consumption/refill event on the backend, since both produced an
    // identical event with isTare=false. A boot is not an inventory event —
    // it's a state report. lastStableWeight (the system's source of truth
    // for "what was the scale reading the last time something real
    // happened") is only ever updated by the debounced sensor-task path or
    // an explicit tare, never by simply waking up.
    UpdateMessage msg;
    msg.weight = actualWeight;
    time_t now; time(&now);
    msg.timestamp = now;
    msg.isTare = false;
    msg.isBootSync = true;
    msg.seq = nextSeq();
    xQueueSend(eventQueue, &msg, portMAX_DELAY);
  } else if (lastStableWeight == 0.0 && currentWeight >= -5.0) {
    float actualWeight = currentWeight < 0 ? 0 : currentWeight;
    lastStableWeight = actualWeight;
    saveStateToEEPROM();
  }

  Wire.begin(OLED_SDA, OLED_SCL);
  display.begin(SSD1306_SWITCHCAPVCC, 0x3C);
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.display();

  // Create Tasks (Pin all to Core 1 to avoid starving Core 0 WiFi drivers)
  xTaskCreatePinnedToCore(TaskNetwork, "Network", 8192, NULL, 1, NULL, 1);
  xTaskCreatePinnedToCore(TaskSensor,  "Sensor",  4096, NULL, 2, NULL, 1);
  xTaskCreatePinnedToCore(TaskDisplay, "Display", 4096, NULL, 1, NULL, 1);
  xTaskCreatePinnedToCore(TaskButton,  "Button",  2048, NULL, 1, NULL, 1);
}

void loop() {
  // Loop is handled by FreeRTOS tasks. We just yield.
  vTaskDelete(NULL);
}