#ifndef CONFIG_H
#define CONFIG_H

#include <Arduino.h>

extern const char* AWS_IOT_ENDPOINT;
extern String DEVICE_ID;

extern const char* TOPIC_DATA;
extern const char* TOPIC_COMMAND;

#define NUM_SCALES 1
// constexpr int NUM_SCALES = 3; // removed duplicate definition; macro is used throughout
const int LOADCELL_DT1_PIN = 4;
//const int LOADCELL_DT2_PIN = 16;
//const int LOADCELL_DT3_PIN = 17;
//const int LOADCELL_DT4_PIN = 33;
//const int LOADCELL_DT5_PIN = 13;
//const int LOADCELL_DT6_PIN = 14;
const int LOADCELL_SCK_PIN = 32;
const int RESET_BTN_PIN = 26;

// TFT SPI Pins
#define TFT_MOSI 23
#define TFT_MISO 19
#define TFT_SCK  18

#define TFT_CS   25
#define TFT_DC   22
#define TFT_RST  21

constexpr int EEPROM_SIZE = 512;
constexpr int ADDR_IS_PAIRED = 0;
constexpr int ADDR_IS_TARED = 1;
constexpr int ADDR_TARE_OFFSET = 10;
constexpr int ADDR_LAST_STABLE_WEIGHT = 40;  // Was 24. 6 * 4 bytes = 24 bytes, so tareOffset ends at 34. 
constexpr int ADDR_SEQ_COUNTER = 70;         // Was 40. lastStableWeight ends at 64.
constexpr int ADDR_CAL_FACTORS = 80;         // Was 50.
constexpr int ADDR_EEPROM_VERSION = 510;
constexpr float DEFAULT_CALIBRATION_FACTOR = 197.85;

constexpr float MIN_EVENT_DELTA = 2.0;
constexpr float MAX_REASONABLE_DELTA = 2000.0;
constexpr float STABILITY_THRESHOLD = 5.0;
constexpr int STABILITY_SAMPLES = 8;
constexpr float MIN_WEIGHT_THRESHOLD = 10.0;


extern const char* AWS_ROOT_CA;

extern const char* PROVISIONING_TEMPLATE_NAME;
extern const char* CLAIM_CERT;
extern const char* CLAIM_KEY;


#endif
