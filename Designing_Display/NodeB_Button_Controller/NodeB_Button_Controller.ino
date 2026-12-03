/*
 =========================================================================================
  KitchenOS — Node B Dual Push-Button Controller
  Target Board: ESP32 (Node B - Gateway Node)
  
  Features:
  - Uses Two Push Buttons to cycle forward / backward through Node A's UI screens.
  - Software debouncing to prevent multi-triggering.
  - Inter-ESP Serial2 communication (TX: GPIO 17 -> Node A RX: GPIO 16).
  - Relays keyboard commands from USB Serial Monitor to Node A.
 =========================================================================================
*/

#include <Arduino.h>
#include <ArduinoJson.h>

// =============================================================================
// HARDWARE PIN DEFINITIONS (Node B)
// =============================================================================
// Two Push Buttons (Internal Pull-Up enabled -> Connect other leg of button to GND)
const int BTN_NEXT_PIN = 26; // Button 1: Next Screen
const int BTN_PREV_PIN = 27; // Button 2: Previous Screen

// Inter-ESP Serial2 UART (Pins 16/17 match the physical KitchenOS PCB interconnect)
const int RX2_PIN      = 16;
const int TX2_PIN      = 17;

// =============================================================================
// BUTTON DEBOUNCE STATE
// =============================================================================
const unsigned long DEBOUNCE_DELAY_MS = 50; // 50ms debounce window

int lastNextBtnReading = HIGH;
int nextBtnState       = HIGH;
unsigned long lastNextDebounceTime = 0;

int lastPrevBtnReading = HIGH;
int prevBtnState       = HIGH;
unsigned long lastPrevDebounceTime = 0;

int currentScreenIndex = 5; // Start aligned with Screen 5 (Dashboard Grid)
const int TOTAL_SCREENS = 15;

// =============================================================================
// SEND COMMAND TO NODE A
// =============================================================================
void sendScreenCommand(const char* action, int targetScreen = -1) {
  StaticJsonDocument<256> doc;
  doc["type"]   = "ui_scroll";
  doc["action"] = action;
  if (targetScreen >= 0) {
    doc["screen"] = targetScreen;
  }
  
  String payload;
  serializeJson(doc, payload);
  
  // Transmit over Serial2 to Node A
  Serial2.println(payload);
  
  // Also print to USB Serial Monitor for debugging
  Serial.println("---------------------------------------------------------");
  Serial.printf("[Node B] Transmitted to Node A -> %s\n", payload.c_str());
  if (strcmp(action, "next_screen") == 0) {
    currentScreenIndex = (currentScreenIndex + 1) % TOTAL_SCREENS;
    Serial.printf("[Node B] Action: NEXT SCREEN -> Now on Screen #%d\n", currentScreenIndex);
  } else if (strcmp(action, "prev_screen") == 0) {
    currentScreenIndex = (currentScreenIndex - 1 + TOTAL_SCREENS) % TOTAL_SCREENS;
    Serial.printf("[Node B] Action: PREVIOUS SCREEN -> Now on Screen #%d\n", currentScreenIndex);
  } else if (targetScreen >= 0) {
    currentScreenIndex = targetScreen;
    Serial.printf("[Node B] Action: DIRECT JUMP -> Now on Screen #%d\n", currentScreenIndex);
  }
  Serial.println("---------------------------------------------------------");
}

// =============================================================================
// SETUP
// =============================================================================
void setup() {
  Serial.begin(115200);
  delay(1000);

  // Initialize Hardware Buttons with internal pull-ups (Active LOW)
  pinMode(BTN_NEXT_PIN, INPUT_PULLUP);
  pinMode(BTN_PREV_PIN, INPUT_PULLUP);

  // Initialize Serial2 for Inter-ESP communication with Node A
  Serial2.begin(115200, SERIAL_8N1, RX2_PIN, TX2_PIN);

  Serial.println("\n*********************************************************");
  Serial.println("   KitchenOS — Node B Dual Push-Button Controller        ");
  Serial.println("*********************************************************");
  Serial.println("Hardware Wiring:");
  Serial.printf(" - Next Button:     GPIO %d -> Button -> GND\n", BTN_NEXT_PIN);
  Serial.printf(" - Previous Button: GPIO %d -> Button -> GND\n", BTN_PREV_PIN);
  Serial.printf(" - Serial2 TX:      GPIO %d -> Connect to Node A Pin 16 (RX)\n", TX2_PIN);
  Serial.printf(" - Serial2 RX:      GPIO %d -> Connect to Node A Pin 17 (TX)\n", RX2_PIN);
  Serial.println(" - Common GND:      Connect GND of Node B to GND of Node A");
  Serial.println("*********************************************************");
  Serial.println("Ready! Press either button to scroll the display on Node A.");
  Serial.println("Or type 'n' / 'p' / '0'-'9' in this Serial Monitor.\n");
}

// =============================================================================
// MAIN LOOP
// =============================================================================
void loop() {
  // ---------------------------------------------------------------------------
  // 1. Debounce and Read NEXT Button (BTN_NEXT_PIN)
  // ---------------------------------------------------------------------------
  int readingNext = digitalRead(BTN_NEXT_PIN);
  if (readingNext != lastNextBtnReading) {
    lastNextDebounceTime = millis();
  }

  if ((millis() - lastNextDebounceTime) > DEBOUNCE_DELAY_MS) {
    if (readingNext != nextBtnState) {
      nextBtnState = readingNext;

      // Button is pressed (Transition to LOW)
      if (nextBtnState == LOW) {
        Serial.printf("\n[Node B] >>> NEXT BUTTON PRESSED (GPIO %d) <<<\n", BTN_NEXT_PIN);
        sendScreenCommand("next_screen");
      }
    }
  }
  lastNextBtnReading = readingNext;

  // ---------------------------------------------------------------------------
  // 2. Debounce and Read PREVIOUS Button (BTN_PREV_PIN)
  // ---------------------------------------------------------------------------
  int readingPrev = digitalRead(BTN_PREV_PIN);
  if (readingPrev != lastPrevBtnReading) {
    lastPrevDebounceTime = millis();
  }

  if ((millis() - lastPrevDebounceTime) > DEBOUNCE_DELAY_MS) {
    if (readingPrev != prevBtnState) {
      prevBtnState = readingPrev;

      // Button is pressed (Transition to LOW)
      if (prevBtnState == LOW) {
        Serial.printf("\n[Node B] <<< PREVIOUS BUTTON PRESSED (GPIO %d) <<<\n", BTN_PREV_PIN);
        sendScreenCommand("prev_screen");
      }
    }
  }
  lastPrevBtnReading = readingPrev;

  // ---------------------------------------------------------------------------
  // 3. Optional: Pass-Through Commands from USB Serial Monitor
  // ---------------------------------------------------------------------------
  if (Serial.available()) {
    char c = Serial.read();
    if (c == 'n' || c == 'N') {
      Serial.println("[Console] Triggering NEXT via Serial Monitor");
      sendScreenCommand("next_screen");
    } else if (c == 'p' || c == 'P') {
      Serial.println("[Console] Triggering PREV via Serial Monitor");
      sendScreenCommand("prev_screen");
    } else if (c >= '0' && c <= '9') {
      int screenNum = c - '0';
      Serial.printf("[Console] Jumping directly to Screen #%d\n", screenNum);
      sendScreenCommand("jump_screen", screenNum);
    }
  }

  // ---------------------------------------------------------------------------
  // 4. Echo any responses from Node A
  // ---------------------------------------------------------------------------
  if (Serial2.available()) {
    String resp = Serial2.readStringUntil('\n');
    resp.trim();
    if (resp.length() > 0) {
      Serial.printf("[From Node A] %s\n", resp.c_str());
    }
  }

  delay(10);
}
