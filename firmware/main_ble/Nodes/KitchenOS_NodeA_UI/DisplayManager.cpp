#include "DisplayManager.h"
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include "padmi_logo.h"

// Custom Fonts
#include <Fonts/FreeSans9pt7b.h>
#include <Fonts/FreeSansBold9pt7b.h>
#include <Fonts/FreeSans12pt7b.h>
#include <Fonts/FreeSansBold12pt7b.h>
#include <Fonts/FreeSansBold18pt7b.h>
#include <Fonts/FreeSansBold24pt7b.h>

// ---------- Color definitions ----------
#define COLOR_BG      0x012B // Very Dark Blue
#define COLOR_HEADER  0x0315 // Bright Teal/Blue
#define COLOR_FOOTER  0x010B // Darkest Blue
#define COLOR_TEXT    0xFFFF // White
#define COLOR_ACCENT  0xFD20 // Orange/Amber
#define COLOR_SUCCESS 0x07E0 // Green
#define COLOR_ERROR   0xF800 // Red

// UiCommand queue stub (kept for CalibrationManager compatibility)
QueueHandle_t uiCommandQueue = NULL;
QueueHandle_t displayQueue   = NULL;

bool enqueueUiCommand(const UiCommand& cmd) {
    if (uiCommandQueue == NULL) return false;
    return xQueueSend(uiCommandQueue, &cmd, 0) == pdPASS;
}

// ---------- Forward declarations ----------
void drawHeader(const char* title, const char* subtitle);
void drawWiFiSymbol(bool connected, int x, int y);

// ---------- Per-slot card/accent colors ----------
const uint16_t CARD_COLORS[6] = {
  tft.color565(210, 230, 255), // slot 0
  tft.color565(255, 220, 225), // slot 1
  tft.color565(255, 245, 190), // slot 2
  tft.color565(220, 255, 210), // slot 3
  tft.color565(235, 220, 255), // slot 4
  tft.color565(255, 225, 205)  // slot 5
};

const uint16_t ACCENT_COLORS[6] = {
  ILI9341_BLUE,
  ILI9341_RED,
  0xFD20, // Orange
  0x05E0, // Dark Green
  ILI9341_MAGENTA,
  0xFD20  // Orange
};

// =============================================================================
// setUIState — call from any task to switch screens
// =============================================================================
void setUIState(UIState s, unsigned long durationMs) {
  xSemaphoreTake(stateMutex, portMAX_DELAY);
  currentUIState = s;
  uiStateTimeout = (durationMs > 0) ? (millis() + durationMs) : 0;
  xSemaphoreGive(stateMutex);
}

// =============================================================================
// Helper drawing functions
// =============================================================================

void drawWiFiSymbol(bool connected, int x, int y) {
  uint16_t col = connected ? COLOR_SUCCESS : tft.color565(150, 150, 150);
  tft.fillRect(x - 16, y - 14, 32, 32, COLOR_HEADER);
  int cy = y + 4;
  tft.drawCircle(x, cy, 14, col); tft.drawCircle(x, cy, 13, col);
  tft.drawCircle(x, cy,  9, col); tft.drawCircle(x, cy,  8, col);
  tft.drawCircle(x, cy,  4, col); tft.drawCircle(x, cy,  3, col);
  tft.fillRect(x - 16, cy, 32, 16, COLOR_HEADER);
  tft.fillTriangle(x, cy, x - 16, cy, x - 16, cy - 16, COLOR_HEADER);
  tft.fillTriangle(x, cy, x + 16, cy, x + 16, cy - 16, COLOR_HEADER);
  tft.fillCircle(x, cy - 2, 2, col);
  if (!connected) {
    tft.drawLine(x - 10, y + 6, x + 10, y - 14, COLOR_ERROR);
    tft.drawLine(x - 10, y + 5, x +  9, y - 14, COLOR_ERROR);
    tft.drawLine(x -  9, y + 6, x + 10, y - 13, COLOR_ERROR);
  }
}

void drawLogoFullScreen() {
  tft.fillScreen(COLOR_BG);
  int scale  = 2;
  int startX = (320 - (padmi_logo_width  * scale)) / 2;
  int startY = (240 - (padmi_logo_height * scale)) / 2;
  for (int y = 0; y < padmi_logo_height; y++) {
    for (int x = 0; x < padmi_logo_width; x++) {
      uint16_t color = pgm_read_word(&padmi_logo[y * padmi_logo_width + x]);
      tft.fillRect(startX + (x * scale), startY + (y * scale), scale, scale, color);
    }
  }
}

void drawHeader(const char* title, const char* subtitle) {
  tft.fillRoundRect(2, 2, 316, 38, 5, COLOR_HEADER);
  
  tft.setFont(&FreeSansBold12pt7b);
  int16_t x1, y1;
  uint16_t w, h;
  tft.getTextBounds(title, 0, 26, &x1, &y1, &w, &h);
  
  // Available width is up to x=265 (Wi-Fi symbol is at x=290)
  if (w > 250) {
    tft.setFont(&FreeSansBold9pt7b);
    tft.getTextBounds(title, 0, 26, &x1, &y1, &w, &h);
  }
  
  tft.setTextColor(COLOR_TEXT);
  int startX = max(10, (265 - (int)w) / 2);
  tft.setCursor(startX, 26);
  tft.print(title);
  (void)subtitle; // reserved for future use
}

void drawUsageCard(int x, int y, int w, int h,
                   const char* name, float usedGrams,
                   uint16_t accentColor, uint16_t cardColor) {
  // Shadow
  tft.fillRoundRect(x + 2, y + 2, w, h, 7, tft.color565(4, 7, 12));
  // Card BG + border
  tft.fillRoundRect(x, y, w, h, 7, cardColor);
  tft.drawRoundRect(x,     y,     w,     h,     7, accentColor);
  tft.drawRoundRect(x + 1, y + 1, w - 2, h - 2, 6, accentColor);
  // Name
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(accentColor);
  int nLen = strlen(name);
  int nx = x + (w - (nLen * 9)) / 2;
  tft.setCursor(nx > x ? nx : x + 5, y + 20);
  tft.print(name);
  // Value
  char valBuf[16];
  sprintf(valBuf, "%.1fg", usedGrams);
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_BLACK);
  int vLen = strlen(valBuf);
  int vx = x + (w - (vLen * 12)) / 2;
  tft.setCursor(vx > x ? vx : x + 5, y + 50);
  tft.print(valBuf);
  // Label
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(accentColor);
  tft.setCursor(x + 20, y + 68);
  tft.print("LAST USED");
}

void drawFooter(const char* timeStr, const char* dateStr) {
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont();
  tft.setTextSize(1);
  
  tft.setTextColor(ILI9341_WHITE);
  tft.setCursor(10,  225); 
  tft.print(timeStr); 
  
  tft.setTextColor(ILI9341_YELLOW);
  tft.setCursor(75, 225); 
  tft.print("Welcome to Smart Kitchen!");
  
  tft.setTextColor(ILI9341_WHITE);
  tft.setCursor(250, 225); 
  tft.print(dateStr);
}

// =============================================================================
// Screen draw functions
// =============================================================================

void drawCalibrating(int scaleIdx, const char* step) {
  tft.fillScreen(COLOR_BG);
  char header[32];
  snprintf(header, sizeof(header), "CALIBRATING SCALE %d", scaleIdx + 1);
  drawHeader(header, NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  int len = strlen(step);
  int x = max(10, (320 - len * 9) / 2);
  tft.setCursor(x, 120);
  tft.print(step);
  int barW = 260, barH = 12;
  int barX = (320 - barW) / 2, barY = 180;
  tft.fillRoundRect(barX, barY, barW, barH, 6, tft.color565(50, 50, 70));
  tft.fillRoundRect(barX, barY, barW / 3, barH, 6, COLOR_ACCENT);
  drawWiFiSymbol(WiFi.status() == WL_CONNECTED, 290, 20);
}

void drawTarePrompt(int scaleIdx) {
  tft.fillScreen(COLOR_BG);
  char header[32];
  snprintf(header, sizeof(header), "TARING SCALE %d", scaleIdx + 1);
  drawHeader(header, NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  const char* step = "Empty the container";
  int len = strlen(step);
  int x = max(10, (320 - len * 9) / 2);
  tft.setCursor(x, 100);
  tft.print(step);
  
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(150, 150, 150));
  const char* sub = "Tap Tare in App when empty";
  len = strlen(sub);
  x = max(10, (320 - len * 8) / 2);
  tft.setCursor(x, 140);
  tft.print(sub);
  
  drawWiFiSymbol(WiFi.status() == WL_CONNECTED, 290, 20);
}

void drawCalibrationDone(int scaleIdx, float factor) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CALIBRATION DONE", NULL);
  char line[48];
  snprintf(line, sizeof(line), "Scale %d factor = %.2f", scaleIdx + 1, factor);
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  int len = strlen(line);
  int x = max(10, (320 - len * 12) / 2);
  tft.setCursor(x, 130);
  tft.print(line);
  tft.drawLine(150, 180, 160, 192, COLOR_SUCCESS);
  tft.drawLine(160, 192, 180, 172, COLOR_SUCCESS);
  drawWiFiSymbol(WiFi.status() == WL_CONNECTED, 290, 20);
}

void drawPairingMode() {
  tft.fillScreen(COLOR_BG);
  drawHeader("PAIRING MODE", NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.setCursor(10, 90);
  tft.print("Scan QR with App");
  tft.setTextColor(COLOR_ACCENT);
  tft.setCursor(10, 140);
  tft.print("ID: ");
  tft.print(DEVICE_ID.c_str());
}

// Shows all configured sensor names on pairing success
void drawPairingConfirm(char allNames[6][32], int scaleCount) {
  tft.fillScreen(COLOR_BG);
  drawHeader("PAIRED!", NULL);

  tft.setFont(&FreeSans9pt7b);
  const int yStart = 40;
  const int rowH   = 26;
  int drawn = 0;

  for (int i = 0; i < scaleCount; i++) {
    String n = String(allNames[i]);
    if (n.length() == 0 || n == "Sensor " + String(i) || n == "Sensor") continue;

    // Green tick circle
    uint16_t green = tft.color565(50, 200, 80);
    int cy = yStart + drawn * rowH + 8;
    tft.fillCircle(22, cy, 10, green);
    tft.drawLine(16, cy + 1, 20, cy + 6, ILI9341_WHITE);
    tft.drawLine(20, cy + 6, 28, cy - 4, ILI9341_WHITE);

    // Slot badge
    tft.setTextColor(tft.color565(180, 180, 255));
    tft.setCursor(40, yStart + drawn * rowH + 13);
    tft.print("S"); tft.print(i + 1);

    // Material name (truncated to 19 chars)
    char truncated[20];
    strncpy(truncated, allNames[i], 19);
    truncated[19] = '\0';
    tft.setTextColor(ILI9341_WHITE);
    tft.setCursor(65, yStart + drawn * rowH + 13);
    tft.print(truncated);

    drawn++;
  }

  if (drawn == 0) {
    tft.setFont(&FreeSansBold12pt7b);
    tft.setTextColor(COLOR_ACCENT);
    tft.setCursor(10, 80);
    tft.print("Setup Complete!");
    
    tft.setTextColor(ILI9341_WHITE);
    tft.setCursor(10, 120);
    tft.print(scaleCount);
    tft.print(" scales activated.");
    
    tft.setFont(&FreeSans9pt7b);
    tft.setTextColor(tft.color565(180, 180, 180));
    tft.setCursor(10, 160);
    tft.print("Configure labels in the app.");
  } else {
    tft.setFont();
    tft.setTextSize(1);
    tft.setTextColor(COLOR_ACCENT);
    tft.setCursor(20, 210);
    tft.print(drawn); 
    tft.print(" of "); 
    tft.print(scaleCount);
    tft.print(" scales configured successfully!");
  }

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(tft.color565(140, 200, 140));
  tft.setCursor(20, 225);
  tft.print("Ready to tare via app");
}

void drawTareComplete(const char* mName) {
  tft.fillScreen(COLOR_BG);
  drawHeader("TARE COMPLETE", NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  tft.setCursor(10, 90);
  tft.print(mName);
  tft.print("zeroed!");
  tft.setTextColor(COLOR_TEXT);
  tft.setCursor(10, 140);
  tft.print("Syncing...");
}

void drawBleProvision() {
  tft.fillScreen(COLOR_BG);
  drawHeader("WIFI SETUP", NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.setCursor(10, 90);
  tft.print("Connect via BLE:");
  tft.setTextColor(COLOR_ACCENT);
  tft.setCursor(10, 140);
  tft.print(DEVICE_ID.c_str());
}

void drawCloudAlert(const char* message) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CLOUD ALERT", NULL);
  
  // Draw red alert box
  tft.fillRoundRect(10, 60, 300, 140, 8, COLOR_ERROR);
  tft.drawRoundRect(10, 60, 300, 140, 8, ILI9341_WHITE);
  
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  
  String msg = String(message);
  int yPos = 95;
  String currentLine = "";
  String word = "";
  
  // Basic word-wrap based on text pixel width
  for (unsigned int i = 0; i <= msg.length(); i++) {
    char c = (i < msg.length()) ? msg[i] : ' ';
    if (c == ' ' || i == msg.length()) {
      if (word.length() > 0) {
        String testLine = currentLine + (currentLine.length() > 0 ? " " : "") + word;
        int16_t x1, y1;
        uint16_t w, h;
        tft.getTextBounds(testLine.c_str(), 20, yPos, &x1, &y1, &w, &h);
        
        if (w > 260 && currentLine.length() > 0) {
          // Line too long, print currentLine and start new one with the current word
          tft.setCursor(20, yPos);
          tft.print(currentLine);
          yPos += 28; // Line spacing
          currentLine = word;
        } else {
          currentLine = testLine;
        }
        word = "";
      }
    } else {
      word += c;
    }
  }
  
  // Print any remaining text
  if (currentLine.length() > 0) {
    tft.setCursor(20, yPos);
    tft.print(currentLine);
  }
}

void drawDashboardGrid(char names[6][32], float weights[6],
                       const char* dayStr, const char* timeStr,
                       bool fullRedraw) {
  if (fullRedraw) {
    tft.fillScreen(COLOR_BG);
    drawHeader("SMART KITCHEN", NULL);
  }
  // 2-row × 3-col grid positions
  const int cx[6] = {6, 110, 214, 6, 110, 214};
  const int cy[6] = {44, 44, 44, 132, 132, 132};
  for (int i = 0; i < NUM_SCALES; i++) {
    String nStr   = String(names[i]);
    String defStr = "Sensor " + String(i);
    if (nStr != defStr && nStr != "Sensor" && nStr.length() > 0) {
      drawUsageCard(cx[i], cy[i], 100, 84,
                    names[i], weights[i],
                    ACCENT_COLORS[i], CARD_COLORS[i]);
    }
  }
  drawFooter(timeStr, dayStr);
}

// =============================================================================
// TaskDisplay — runs on Core 1, wakes every 1 s
//
// HOW IT WORKS (no queues, no non-blocking tricks needed):
//
//  STEP 1  Lock stateMutex → copy every shared variable into local stack
//          vars → Unlock.  The mutex is held for microseconds only.
//
//  STEP 2  Lock displayMutex → call tft.* draw functions freely → Unlock.
//          The SPI bus is slow (~20 ms for a full redraw), but that is fine
//          because TaskDisplay owns Core 1 and never blocks Core 0's network
//          or Core 1's sensor/button tasks (they run at higher priority).
//
//  STEP 3  Sleep 1 second.  Repeat.
//
// Change detection: we keep "last drawn" copies of each value and only
// call the expensive draw functions when something actually changed.
// =============================================================================
void TaskDisplay(void* pvParameters) {

  // ── "Last drawn" state — used to detect changes and skip redundant redraws ──
  static UIState     lastUI      = (UIState)-1;   // -1 → force first draw
  static wl_status_t lastWifi    = (wl_status_t)255;
  static float       oldWeights[6] = {-1,-1,-1,-1,-1,-1};
  static char        oldTime[10]   = "";
  static bool        oldTared[NUM_SCALES] = {false};

  while (true) {

    // ═══════════════════════════════════════════════════════════════════════
    // STEP 1 — Snapshot shared state (mutex held as briefly as possible)
    // ═══════════════════════════════════════════════════════════════════════
    xSemaphoreTake(stateMutex, portMAX_DELAY);

    bool paired = isPaired;

    // Per-slot: material name + last-consumed grams for the dashboard grid
    char  names[NUM_SCALES][32];
    float weights[NUM_SCALES];
    for (int i = 0; i < NUM_SCALES; i++) {
      strncpy(names[i], materialNames[i], 31);
      names[i][31] = '\0';
      weights[i] = lastConsumedWeights[i];
    }

    // Footer strings - Use backend timestamps because Node A doesn't have Wi-Fi for NTP
    char dayStr[10];
    char timeStr[10];
    strncpy(dayStr, oledLastConsumedDay, 9);
    dayStr[9] = '\0';
    strncpy(timeStr, oledLastConsumedTime, 9);
    timeStr[9] = '\0';

    // True only when ALL active sensors have been tared at least once
    bool tared = true;
    bool localTared[NUM_SCALES];
    int enabledScales = activeScaleCount;
    for (int i = 0; i < NUM_SCALES; i++) {
      localTared[i] = isTared[i];
      if (i >= enabledScales) continue;
      String nStr = String(names[i]);
      String defStr = "Sensor " + String(i);
      bool isActive = (nStr != defStr && nStr != "Sensor" && nStr.length() > 0);
      if (isActive && !isTared[i]) { 
        tared = false; 
      }
    }

    UIState       ui        = currentUIState;
    unsigned long uiTimeout = uiStateTimeout;

    xSemaphoreGive(stateMutex);   // ← release BEFORE any drawing

    // Detect if any tare status changed since last draw
    bool taredChanged = false;
    for (int i = 0; i < NUM_SCALES; i++) {
      if (localTared[i] != oldTared[i]) { taredChanged = true; break; }
    }
    if (taredChanged) {
      for (int i = 0; i < NUM_SCALES; i++) oldTared[i] = localTared[i];
    }

    // ═══════════════════════════════════════════════════════════════════════
    // STEP 2 — Draw (displayMutex guards the SPI bus)
    // ═══════════════════════════════════════════════════════════════════════
    xSemaphoreTake(displayMutex, portMAX_DELAY);

    // Keep display awake while unpaired
    if (!paired && !displayOn) {
      displayOn = true;
      lastUI = (UIState)-1;
    }

    // 5-minute inactivity → hardware deep sleep
    if (paired && displayOn && (millis() - lastActivityTime > 300000UL)) {
      displayOn = false;
      tft.fillScreen(ILI9341_BLACK);
      
      tft.startWrite();
      // tft.writeCommand(0x10); // ILI9341_SLPIN (Sleep In) - commented out to prevent white screen
      tft.endWrite();
      
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(1000));
      continue;  // skip drawing after blanking
    }
    
    // Wake up when load cell activity updates lastActivityTime
    if (paired && !displayOn && (millis() - lastActivityTime <= 300000UL)) {
      displayOn = true;
      
      tft.startWrite();
      // tft.writeCommand(0x11); // ILI9341_SLPOUT (Sleep Out)
      tft.endWrite();
      
      vTaskDelay(pdMS_TO_TICKS(120)); // Required 120ms delay to wake up hardware
      lastUI = (UIState)-1;   // force full redraw on wake
    }

    if (!displayOn) {
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(1000));
      continue;
    }

    // Revert timed states (e.g. "Tare Complete") back to UI_NORMAL
    if (uiTimeout > 0 && millis() > uiTimeout) {
      xSemaphoreTake(stateMutex, portMAX_DELAY);
      currentUIState = UI_NORMAL;
      uiStateTimeout = 0;
      xSemaphoreGive(stateMutex);
      ui = UI_NORMAL;
    }

    // ── Change detection ──
    bool uiChanged = (ui != lastUI) || taredChanged || forceRedraw;
    if (forceRedraw) {
      xSemaphoreTake(stateMutex, portMAX_DELAY);
      forceRedraw = false;
      xSemaphoreGive(stateMutex);
    }
    if (uiChanged) {
      lastUI   = ui;
      lastWifi = (wl_status_t)255;           // force Wi-Fi icon redraw
      for (int i = 0; i < NUM_SCALES; i++) oldWeights[i] = -1.0f;
      oldTime[0] = '\0';
    }

    // ═══════════════════════════════════════════════════════════════════════
    // STEP 3 — Route to the correct screen
    // ═══════════════════════════════════════════════════════════════════════
    if (ui == UI_PAIR_CONFIRM) {
      // List every configured sensor name so the user can verify pairing
      if (uiChanged) drawPairingConfirm(names, enabledScales);

    } else if (ui == UI_TARE_COMPLETE) {
      if (uiChanged) drawTareComplete(lastTaredMaterial);

    } else if (ui == UI_BLE_PROVISION) {
      if (uiChanged) drawBleProvision();

    } else if (ui == UI_CLOUD_ALERT) {
      if (uiChanged) drawCloudAlert(cloudAlertMessage);

    } else if (ui == UI_TARE_PROMPT) {
      if (uiChanged) drawTarePrompt(taringScaleIndex);

    } else if (ui == UI_CALIBRATING) {
      if (uiChanged) drawCalibrating(calibratingScaleIndex, "Follow app instructions");

    } else if (ui == UI_CALIBRATION_DONE) {
      if (uiChanged) drawCalibrationDone(calibratingScaleIndex, calibration_factors[calibratingScaleIndex]);

    } else {
      // UI_NORMAL — pick the appropriate normal screen
      if (!paired) {
        if (uiChanged) drawPairingMode();

      } else if (!tared) {
        // At least one sensor still needs taring
        // Redraw when tare status changes (not just on UI state change)
        if (uiChanged || taredChanged) {
          tft.fillScreen(COLOR_BG);
          drawHeader("WAITING TARE", NULL);
          tft.setFont(&FreeSans12pt7b);
          tft.setTextColor(COLOR_ACCENT);
          tft.setCursor(10, 66);
          tft.print("Tare via App:");

          // List which sensors still need taring
          tft.setFont(&FreeSans9pt7b);
          int yPos = 90;
          for (int i = 0; i < NUM_SCALES; i++) {
            String nStr = String(names[i]);
            String defStr = "Sensor " + String(i);
            bool isActive = (nStr != defStr && nStr != "Sensor" && nStr.length() > 0);
            if (isActive && !localTared[i]) {
              tft.setCursor(20, yPos);
              tft.setTextColor(COLOR_ACCENT);
              tft.print("S"); tft.print(i + 1); tft.print(": ");
              tft.setTextColor(COLOR_ERROR);
              tft.print(names[i]);
              yPos += 21;
            }
          }

          tft.setFont();
          tft.setTextSize(1);
          tft.setTextColor(tft.color565(140, 200, 140));
          tft.setCursor(20, 224);
          tft.print("Open the app and tare each sensor");
        }

      } else {
        // Main dashboard — only redraw when data changed
        bool dataChanged = (strcmp(timeStr, oldTime) != 0);
        for (int i = 0; i < NUM_SCALES; i++) {
          if (weights[i] != oldWeights[i]) dataChanged = true;
        }

        if (uiChanged) {
          // Full redraw: clear screen + header + cards + footer
          drawDashboardGrid(names, weights, dayStr, timeStr, true);
          for (int i = 0; i < NUM_SCALES; i++) oldWeights[i] = weights[i];
          strncpy(oldTime, timeStr, 9); oldTime[9] = '\0';
          lastWifi = (wl_status_t)255;
        } else if (dataChanged) {
          // Partial update: only redraw cards + footer (no fillScreen)
          drawDashboardGrid(names, weights, dayStr, timeStr, false);
          for (int i = 0; i < NUM_SCALES; i++) oldWeights[i] = weights[i];
          strncpy(oldTime, timeStr, 9); oldTime[9] = '\0';
        }
      }
    }

    // ── Wi-Fi icon (only redrawn when status changes) ──
    static bool lastWifiState = false;
    if (isWifiConnected != lastWifiState || uiChanged) {
      lastWifiState = isWifiConnected;
      drawWiFiSymbol(isWifiConnected, 290, 20);
    }

    xSemaphoreGive(displayMutex);

    // Sleep 1 second — no busy-polling, no queues needed
    vTaskDelay(pdMS_TO_TICKS(1000));
  }
}
