#ifndef BUZZER_MANAGER_H
#define BUZZER_MANAGER_H

#include <Arduino.h>
#include "Config.h"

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

// Tone sequence playback control (Tones 1 to 20)
void startTone(int id);
void stopTone();
void buzzerUpdate();
void handleBuzzerSerial();
bool isBuzzerPlaying();

#endif // BUZZER_MANAGER_H
