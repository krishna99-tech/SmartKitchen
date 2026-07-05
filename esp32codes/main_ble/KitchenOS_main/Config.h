#ifndef CONFIG_H
#define CONFIG_H

#include <Arduino.h>

extern const char* AWS_IOT_ENDPOINT;
extern String DEVICE_ID;

extern const char* TOPIC_DATA;
extern const char* TOPIC_COMMAND;

const int LOADCELL_DT_PIN = 4;
const int LOADCELL_SCK_PIN = 5;
const int RESET_BTN_PIN = 0;

// TFT SPI Pins
#define TFT_MOSI 23
#define TFT_MISO 19
#define TFT_SCK  18
#define TFT_CS   14
#define TFT_DC   22
#define TFT_RST  12

const int EEPROM_SIZE = 512;
const int ADDR_IS_PAIRED = 0;
const int ADDR_IS_TARED = 1;
const int ADDR_TARE_OFFSET = 10;
const int ADDR_LAST_STABLE_WEIGHT = 20;

const float MIN_EVENT_DELTA = 2.0;
const float MAX_REASONABLE_DELTA = 2000.0;
const float STABILITY_THRESHOLD = 5.0;
const int STABILITY_SAMPLES = 15;
const float MIN_WEIGHT_THRESHOLD = 30.0;


extern const char* AWS_ROOT_CA;

extern const char* PROVISIONING_TEMPLATE_NAME;
extern const char* CLAIM_CERT;
extern const char* CLAIM_KEY;

#endif
const int ADDR_SEQ_COUNTER = 30;
