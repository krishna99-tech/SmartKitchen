#ifndef BUZZER_MANAGER_H
#define BUZZER_MANAGER_H

#include <Arduino.h>
#include "Config.h"

// 3 Curated System Tones:
enum BuzzerTone {
  TONE_STOP          = 0,
  TONE_LONG_ALERT    = 1, // Long Duration Alert (2500Hz, 2.5s) for weight limit & sensor alerts
  TONE_CONFIRM       = 2, // Rising Pitch Confirmation (1500Hz -> 2000Hz -> 2600Hz) for WiFi & Pairing
  TONE_FACTORY_RESET = 3  // Factory Reset Confirmation (1800Hz blips + 2800Hz tone)
};

struct Beep {
  uint16_t frequency;
  uint16_t duration;
  uint16_t pause;
};

// Initializes PWM on BUZZER_PIN (GPIO 12)
void buzzerInit();

// Directly controls buzzer PWM
void buzzerOff();
void buzzerOn(uint16_t frequency);

// Tone sequence playback control (Tones 1 to 3)
void startTone(int id);
void stopTone();
void buzzerUpdate();
void handleBuzzerSerial();
bool isBuzzerPlaying();

#endif // BUZZER_MANAGER_H
