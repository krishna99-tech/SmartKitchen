#ifndef CONFIG_H
#define CONFIG_H

#include <Arduino.h>

#define PIR_PIN 33

extern const char* AWS_IOT_ENDPOINT;
extern String DEVICE_ID;

extern const char* TOPIC_DATA;
extern const char* TOPIC_COMMAND;

const int RESET_BTN_PIN = 27;
constexpr int NUM_SCALES = 6;
const int BUZZER_PIN = 12;


constexpr int EEPROM_SIZE = 512;
constexpr int ADDR_IS_PAIRED = 0;
constexpr int ADDR_IS_TARED = 1;
constexpr int ADDR_ACTIVE_SCALE_COUNT = 7;
constexpr int ADDR_TARE_OFFSET = 10;
constexpr int ADDR_LAST_STABLE_WEIGHT = 40;  // Was 24. 6 * 4 bytes = 24 bytes, so tareOffset ends at 34. 
constexpr int ADDR_SEQ_COUNTER = 70;         // Was 40. lastStableWeight ends at 64.
constexpr int ADDR_CAL_FACTORS = 80;         // Was 50.
constexpr int ADDR_MATERIAL_NAMES = 110;     // 6 * 32 bytes = 192 bytes (110..301)
constexpr int ADDR_EEPROM_VERSION = 510;
constexpr uint8_t CURRENT_EEPROM_VERSION = 0x05;
constexpr float DEFAULT_CALIBRATION_FACTOR = 197.85f;



extern const char* AWS_ROOT_CA;

extern const char* PROVISIONING_TEMPLATE_NAME;
extern const char* CLAIM_CERT;
extern const char* CLAIM_KEY;


#endif
