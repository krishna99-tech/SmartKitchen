#ifndef CONFIG_H
#define CONFIG_H

#include <Arduino.h>

extern String DEVICE_ID;

#define NUM_SCALES 6

const int LOADCELL_DT1_PIN = 14; // 4
// WARNING: Do NOT use pins 16 and 17 as they are used for Serial2 communication with Node B!
const int LOADCELL_DT2_PIN = 26; // 33 
const int LOADCELL_DT3_PIN = 27; // 13
const int LOADCELL_DT4_PIN = 4; // 14
const int LOADCELL_DT5_PIN = 33; // 26
const int LOADCELL_DT6_PIN = 13; // 27
const int LOADCELL_SCK_PIN = 32; // 32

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
constexpr int ADDR_ACTIVE_SCALE_COUNT = 7;     // Byte 7: active scale count (1..6)
constexpr int ADDR_TARE_OFFSET = 10;
constexpr int ADDR_LAST_STABLE_WEIGHT = 40;  // Was 24. 6 * 4 bytes = 24 bytes, so tareOffset ends at 34. 
constexpr int ADDR_SEQ_COUNTER = 70;         // Was 40. lastStableWeight ends at 64.
constexpr int ADDR_CAL_FACTORS = 80;         // Was 50.
constexpr int ADDR_MATERIAL_NAMES = 110;     // 6 * 32 bytes = 192 bytes (110..301)
constexpr int ADDR_IS_CALIBRATED = 310;      // 6 bytes (310..315)
constexpr int ADDR_EEPROM_VERSION = 510;
constexpr uint8_t CURRENT_EEPROM_VERSION = 0x06;
constexpr float DEFAULT_CALIBRATION_FACTOR = 197.85;

constexpr float ZERO_DEADBAND = 2.0f;
constexpr float MAX_REASONABLE_DELTA = 2000.0f;
constexpr float STABILITY_THRESHOLD = 1.5f;              // Max spread across stability window (1.5g)
constexpr int STABILITY_SAMPLES = 8;                     // 8 samples at 100ms = 800ms stability window
constexpr float MIN_WEIGHT_THRESHOLD = 5.0f;             // Platform empty threshold (< 5.0g = empty/lifted)
constexpr float CONTAINER_MIN_WEIGHT = 5.0f;             // Minimum container resting weight (>= 5.0g)
constexpr unsigned long DEBOUNCE_TIME = 1200;            // Settle rail & load cell upon return (1200ms)
constexpr unsigned long REMOVAL_DEBOUNCE_TIME = 600;     // Debounce for container removal (600ms)





#endif
