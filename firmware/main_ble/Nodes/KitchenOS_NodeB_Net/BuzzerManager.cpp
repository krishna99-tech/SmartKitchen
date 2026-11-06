#include "BuzzerManager.h"
#include <Arduino.h>

#if __has_include("esp_arduino_version.h")
  #include "esp_arduino_version.h"
#endif

#if defined(ESP_ARDUINO_VERSION_MAJOR) && (ESP_ARDUINO_VERSION_MAJOR >= 3)
  #define USE_LEDC_CORE3 1
#else
  #define USE_LEDC_CORE3 0
  static const uint8_t BUZZER_CHANNEL = 0;
#endif

// 3 Selected Tones:
// 1: Long Duration Alert (2500Hz for 2.5s)
// 2: Success / Confirmation (Rising pitch: 1500Hz -> 2000Hz -> 2600Hz)
// 3: Factory Reset Confirmation (1800Hz blips + 2800Hz long tone)
const Beep patterns[3][8] = {
  // 1: Long Duration Alert
  {{2500, 2500, 0}},

  // 2: Success / Confirmation (Rising pitch)
  {{1500, 130, 60}, {2000, 130, 60}, {2600, 130, 0}},

  // 3: Factory Reset Confirmation
  {{1800, 100, 100}, {1800, 100, 100}, {2800, 600, 0}}
};

const uint8_t patternLength[3] = {
  1, 3, 3
};

static int currentTone = 0;
static int stepIndex = 0;
static bool playing = false;
static bool inPause = false;
static unsigned long stepStarted = 0;

void buzzerInit() {
#if USE_LEDC_CORE3
  ledcAttach(BUZZER_PIN, 2500, 8);
#else
  ledcSetup(BUZZER_CHANNEL, 2500, 8);
  ledcAttachPin(BUZZER_PIN, BUZZER_CHANNEL);
#endif
  buzzerOff();
  Serial.println("[Buzzer] Initialized Passive Buzzer PWM on GPIO 12 (3 Tones)");
}

void buzzerOff() {
#if USE_LEDC_CORE3
  ledcWrite(BUZZER_PIN, 0);
#else
  ledcWrite(BUZZER_CHANNEL, 0);
#endif
}

void buzzerOn(uint16_t frequency) {
  if (frequency == 0) {
    buzzerOff();
    return;
  }
#if USE_LEDC_CORE3
  ledcWriteTone(BUZZER_PIN, frequency);
  ledcWrite(BUZZER_PIN, 255); // Full duty cycle
#else
  ledcWriteTone(BUZZER_CHANNEL, frequency);
  ledcWrite(BUZZER_CHANNEL, 255);
#endif
}

void stopTone() {
  playing = false;
  currentTone = 0;
  stepIndex = 0;
  inPause = false;
  buzzerOff();
  Serial.println("[Buzzer] BUZZER STOPPED");
}

void startTone(int id) {
  if (id < 1 || id > 3) return;

  currentTone = id;
  stepIndex = 0;
  playing = true;
  inPause = false;
  stepStarted = millis();

  buzzerOn(patterns[id - 1][0].frequency);

  Serial.print("[Buzzer] PLAYING TONE: ");
  Serial.println(id);
}

bool isBuzzerPlaying() {
  return playing;
}

void buzzerUpdate() {
  if (!playing) return;

  unsigned long now = millis();
  Beep b = patterns[currentTone - 1][stepIndex];

  if (!inPause && (now - stepStarted >= b.duration)) {
    buzzerOff();
    inPause = true;
    stepStarted = now;
  }

  if (inPause && (now - stepStarted >= b.pause)) {
    stepIndex++;
    inPause = false;
    stepStarted = now;

    if (stepIndex >= patternLength[currentTone - 1]) {
      stopTone();
      return;
    }

    buzzerOn(patterns[currentTone - 1][stepIndex].frequency);
  }
}

void handleBuzzerSerial() {
  if (Serial.available()) {
    String cmd = Serial.readStringUntil('\n');
    cmd.trim();

    int id = cmd.toInt();
    if (id == 0 && cmd == "0") {
      stopTone();
    } else if (id >= 1 && id <= 3) {
      startTone(id);
    } else if (cmd.length() > 0) {
      Serial.println("[Buzzer] Invalid command! Enter 1-3 to play tone, or 0 to stop");
    }
  }
}
