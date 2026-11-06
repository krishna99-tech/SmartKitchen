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

const Beep patterns[20][8] = {
  // 1: Double sharp beep
  {{2600,100,100},{3200,130,0}},

  // 2: Triple warning
  {{3000,150,70},{3000,150,70},{3000,220,0}},

  // 3: Repeating urgent alert (repeats until stopped)
  {{2200,220,70},{3200,220,70},
   {2200,220,70},{3200,220,250}},

  // 4: Factory reset confirmation
  {{1800,100,100},{1800,100,100},{2800,600,0}},

  // 5: Rapid-fire beeps
  {{3300,70,60},{3300,70,60},{3300,70,60},
   {3300,70,60},{3300,180,0}},

  // 6: High-low siren
  {{3200,250,20},{1800,250,20},
   {3200,250,20},{1800,250,0}},

  // 7: Long alert (Extended long duration sound: 2500ms solid tone)
  {{2500,2500,0}},

  // 8: Four escalating beeps
  {{1600,100,70},{2100,100,70},
   {2600,100,70},{3200,220,0}},

  // 9: Double reminder
  {{2400,180,150},{2400,180,700}},

  // 10: Rising pitch (Success / Paired)
  {{1500,130,60},{2000,130,60},{2600,130,0}},

  // 11: Pulsed alarm
  {{3000,100,80},{3000,100,80},
   {3000,100,250},{2200,350,0}},

  // 12: Rising pitch + long beep
  {{1400,120,50},{1900,120,50},
   {2500,120,50},{3200,650,0}},

  // 13: Five rapid beeps
  {{3400,80,55},{3400,80,55},{3400,80,55},
   {3400,80,55},{3400,180,0}},

  // 14: Alternating siren
  {{2800,300,30},{1600,300,30},
   {2800,300,30},{1600,300,0}},

  // 15: Rising pitch
  {{1400,130,80},{2000,130,80},{2700,130,0}},

  // 16: Long-short-long
  {{2400,450,100},{2400,130,100},{2400,450,0}},

  // 17: Slow double reminder
  {{2200,120,180},{2200,120,900}},

  // 18: Rapid pulses + long beep
  {{3200,60,60},{3200,60,60},{3200,60,60},
   {3200,60,100},{2800,650,0}},

  // 19: Alternating low-high
  {{1200,220,80},{3000,220,80},
   {1200,220,80},{3000,220,0}},

  // 20: Three short + two long
  {{2500,100,90},{2500,100,90},{2500,100,180},
   {2500,400,100},{2500,400,0}}
};

const uint8_t patternLength[20] = {
  2,3,4,3,5,4,1,4,2,3,
  4,4,5,4,3,3,2,5,4,5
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
  Serial.println("[Buzzer] Initialized Passive Buzzer PWM on GPIO 12");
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
  if (id < 1 || id > 20) return;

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
      if (currentTone == 3) {
        // Repeat tone 3 until stopped
        stepIndex = 0;
      } else {
        stopTone();
        return;
      }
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
    } else if (id >= 1 && id <= 20) {
      startTone(id);
    } else if (cmd.length() > 0) {
      Serial.println("[Buzzer] Invalid command! Enter 0-20");
    }
  }
}
