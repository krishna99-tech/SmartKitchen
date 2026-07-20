#include "DisplayManager.h"

// Definition of the UI queues
QueueHandle_t uiCommandQueue = NULL;
QueueHandle_t displayQueue   = NULL;

bool enqueueUiCommand(const UiCommand &cmd) {
    if (uiCommandQueue == NULL) return false;
    return xQueueSend(uiCommandQueue, &cmd, 0) == pdPASS;
}
#include "State.h"
#include "Config.h"
#include <WiFi.h>
#include "padmi_logo.h"

// Custom Fonts
#include <Fonts/FreeSans9pt7b.h>
#include <Fonts/FreeSans12pt7b.h>
#include <Fonts/FreeSansBold12pt7b.h>
#include <Fonts/FreeSansBold18pt7b.h>
#include <Fonts/FreeSansBold24pt7b.h>

// ---------- Color definitions (must be before any drawing functions) ----------
#define COLOR_BG      0x012B // Very Dark Blue
#define COLOR_HEADER  0x0315 // Bright Teal/Blue
#define COLOR_FOOTER  0x010B // Darkest Blue
#define COLOR_TEXT    0xFFFF // White
#define COLOR_ACCENT  0xFD20 // Orange/Amber
#define COLOR_SUCCESS 0x07E0 // Green
#define COLOR_ERROR   0xF800 // Red

// ---------- Forward declarations ----------
void drawHeader(const char* title, const char* subtitle);
void drawWiFiSymbol(bool connected, int x, int y);

// ---------- New Calibration UI ----------

void drawCalibrating(int scaleIdx, const char* step) {
  // Full-screen dark background
  tft.fillScreen(COLOR_BG);
  // Header with scale number
  char header[32];
  snprintf(header, sizeof(header), "CALIBRATING SCALE %d", scaleIdx + 1);
  drawHeader(header, NULL);

  // Instruction text, centered
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  int y = 120;
  int len = strlen(step);
  // Rough centering – assume ~10px per char for this font
  int x = (320 - len * 9) / 2;
  if (x < 10) x = 10;
  tft.setCursor(x, y);
  tft.print(step);

  // Simple progress bar (step 1 of 3 as example)
  int barW = 260;
  int barH = 12;
  int barX = (320 - barW) / 2;
  int barY = 180;
  tft.fillRoundRect(barX, barY, barW, barH, 6, tft.color565(50, 50, 70)); // background dark track
  // Filled portion – we will animate later; for now show 33%
  int fillW = barW / 3; // step 1 of 3
  tft.fillRoundRect(barX, barY, fillW, barH, 6, COLOR_ACCENT);

  // Wi‑Fi icon at top right (re‑used helper)
  drawWiFiSymbol(WiFi.status() == WL_CONNECTED, 290, 20);
}

void drawCalibrationDone(int scaleIdx, float factor) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CALIBRATION DONE", NULL);

  // Show scale index and factor
  char line[48];
  snprintf(line, sizeof(line), "Scale %d factor = %.2f", scaleIdx + 1, factor);
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  int y = 130;
  int len = strlen(line);
  int x = (320 - len * 12) / 2;
  if (x < 10) x = 10;
  tft.setCursor(x, y);
  tft.print(line);
  // Small check‑mark visual – draw a green tick
  int tickX = 150, tickY = 180;
  tft.drawLine(tickX, tickY, tickX + 10, tickY + 12, COLOR_SUCCESS);
  tft.drawLine(tickX + 10, tickY + 12, tickX + 30, tickY - 8, COLOR_SUCCESS);

  // Return after 5 s – UI logic will handle timeout
  drawWiFiSymbol(WiFi.status() == WL_CONNECTED, 290, 20);
}

// (Color defines are above — no duplicates needed here)

const uint16_t CARD_COLORS[6] = {
  tft.color565(210, 230, 255), // Salt
  tft.color565(255, 220, 225), // Sugar
  tft.color565(255, 245, 190), // Oil
  tft.color565(220, 255, 210), // Rice
  tft.color565(235, 220, 255), // Flour
  tft.color565(255, 225, 205)  // Dal
};

const uint16_t ACCENT_COLORS[6] = {
  ILI9341_BLUE,
  ILI9341_RED,
  0xFD20, // Orange
  0x05E0, // Dark Green
  ILI9341_MAGENTA,
  0xFD20  // Orange
};

void setUIState(UIState s, unsigned long durationMs) {
  xSemaphoreTake(stateMutex, portMAX_DELAY);
  currentUIState = s;
  if (durationMs > 0) {
    uiStateTimeout = millis() + durationMs;
  } else {
    uiStateTimeout = 0;
  }
  xSemaphoreGive(stateMutex);
}

void drawWiFiSymbol(bool connected, int x, int y) {
  uint16_t symbolColor = connected ? COLOR_SUCCESS : tft.color565(150, 150, 150);
  
  tft.fillRect(x - 16, y - 14, 32, 32, COLOR_HEADER);
  
  int cy = y + 4;
  
  tft.drawCircle(x, cy, 14, symbolColor);
  tft.drawCircle(x, cy, 13, symbolColor);
  tft.drawCircle(x, cy, 9, symbolColor);
  tft.drawCircle(x, cy, 8, symbolColor);
  tft.drawCircle(x, cy, 4, symbolColor);
  tft.drawCircle(x, cy, 3, symbolColor);
  
  tft.fillRect(x - 16, cy, 32, 16, COLOR_HEADER);
  tft.fillTriangle(x, cy, x - 16, cy, x - 16, cy - 16, COLOR_HEADER);
  tft.fillTriangle(x, cy, x + 16, cy, x + 16, cy - 16, COLOR_HEADER);
  
  tft.fillCircle(x, cy - 2, 2, symbolColor);
  
  if (!connected) {
    uint16_t slashColor = COLOR_ERROR;
    tft.drawLine(x - 10, y + 6, x + 10, y - 14, slashColor);
    tft.drawLine(x - 10, y + 5, x + 9,  y - 14, slashColor);
    tft.drawLine(x - 9,  y + 6, x + 10, y - 13, slashColor);
  }
}

void drawLogoFullScreen() {
  tft.fillScreen(COLOR_BG);
  int scale = 2;
  int startX = (320 - (padmi_logo_width * scale)) / 2;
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
  tft.setTextColor(COLOR_TEXT);
  tft.setCursor(55, 26); // Moved left to avoid Wi-Fi icon erasing the 'N'
  tft.print(title);
  
  if (subtitle) {
    tft.setFont(&FreeSans9pt7b);
    tft.setTextColor(0x07FF); // Cyan
    tft.setCursor(110, 40); // Too low? Let's just not print subtitle for space, or put it below.
    // wait, FreeSans12pt is about 18px high. 25 + 15 = 40. But header is 38 high.
    // We will just skip subtitle in this function, or draw it on the background.
  }
}

void drawUsageCard(int x, int y, int w, int h, const char* name, float usedGrams, uint16_t accentColor, uint16_t cardColor) {
  // Shadow
  tft.fillRoundRect(x + 2, y + 2, w, h, 7, tft.color565(4, 7, 12));
  
  // Card BG
  tft.fillRoundRect(x, y, w, h, 7, cardColor);
  
  // Border
  tft.drawRoundRect(x, y, w, h, 7, accentColor);
  tft.drawRoundRect(x + 1, y + 1, w - 2, h - 2, 6, accentColor);
  
  // Name
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(accentColor);
  // Center roughly: font width is ~10px per char
  int nLen = strlen(name);
  int nx = x + (w - (nLen * 9)) / 2;
  tft.setCursor(nx > x ? nx : x+5, y + 20);
  tft.print(name);
  
  // Value
  char valBuf[16];
  sprintf(valBuf, "%.1fg", usedGrams);
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_BLACK);
  int vLen = strlen(valBuf);
  int vx = x + (w - (vLen * 12)) / 2;
  tft.setCursor(vx > x ? vx : x+5, y + 50);
  tft.print(valBuf);
  
  // Label
  tft.setFont(); // Revert to standard 5x7 font so it fits inside the card!
  tft.setTextSize(1);
  tft.setTextColor(accentColor);
  tft.setCursor(x + 20, y + 68);
  tft.print("LAST USED");
}

void drawFooter(const char* timeStr, const char* dateStr) {
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont(); // Revert to standard tiny font for footer to save space
  tft.setTextSize(1);
  tft.setTextColor(ILI9341_WHITE);
  
  tft.setCursor(10, 225);
  tft.print(timeStr);
  
  tft.setCursor(80, 225);
  tft.print("Today's kitchen consumption");
  
  tft.setCursor(250, 225);
  tft.print(dateStr);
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

void drawPairingConfirm(const char* name, float limit) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CONFIRM PAIR", NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.setCursor(10, 90);
  tft.print("Name: "); tft.print(name);
  
  tft.setTextColor(COLOR_ACCENT);
  tft.setCursor(10, 140);
  tft.print("Tap CONFIRM in App");
}

void drawTareComplete(const char* mName) {
  tft.fillScreen(COLOR_BG);
  drawHeader("TARE COMPLETE", NULL);
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  tft.setCursor(10, 90);
  tft.print(mName);
  tft.print(" zeroed!");
  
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
  
  tft.fillRoundRect(10, 60, 300, 140, 8, COLOR_ERROR); // Red alert box
  tft.drawRoundRect(10, 60, 300, 140, 8, ILI9341_WHITE);
  
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  
  String msg = String(message);
  int charsPerLine = 18; // Safe estimate for FreeSans12pt
  int yPos = 100;
  
  for (unsigned int i = 0; i < msg.length(); i += charsPerLine) {
    tft.setCursor(20, yPos);
    tft.print(msg.substring(i, i + charsPerLine));
    yPos += 25; // Line height
  }
}

void drawDashboardGrid(char names[6][32], float weights[6], const char* dayStr, const char* timeStr) {
  tft.fillScreen(COLOR_BG);
  drawHeader("SMART KITCHEN", NULL);
  
  // Coordinate arrays for the 6 grid slots
  int cx[6] = {6, 110, 214, 6, 110, 214};
  int cy[6] = {44, 44, 44, 132, 132, 132};
  
  for (int i=0; i<6; i++) {
    // Only draw the card if it has a custom configured name
    String nStr = String(names[i]);
    String defStr = "Sensor " + String(i);
    if (nStr != defStr && nStr != "Sensor" && nStr != "") {
      drawUsageCard(cx[i], cy[i], 100, 84, names[i], weights[i], ACCENT_COLORS[i], CARD_COLORS[i]);
    }
  }
  
  drawFooter(timeStr, dayStr);
}


void TaskDisplay(void* pvParameters) {
  static UIState lastUI = (UIState)-1;
  static wl_status_t lastWifi = (wl_status_t)255;
  static float oldWeights[6] = {-1,-1,-1,-1,-1,-1};
  static char oldTime[10] = "";

  while (true) {
    xSemaphoreTake(stateMutex, portMAX_DELAY);
    bool paired = isPaired;
    bool tared = true; // Placeholder: assume tared status
    
    char names[6][32];
    float weights[6];
    for(int i=0; i<6; i++) {
      strcpy(names[i], materialNames[i]);
      weights[i] = lastConsumedWeights[i];
    }
    
    char dayStr[10]; strcpy(dayStr, oledLastConsumedDay);
    char timeStr[10]; strcpy(timeStr, oledLastConsumedTime);
    float limit = dailyLimit;
    char nameBuf[32]; strcpy(nameBuf, materialName);
    UIState ui = currentUIState;
    unsigned long uiTimeout = uiStateTimeout;
    xSemaphoreGive(stateMutex);

    xSemaphoreTake(displayMutex, portMAX_DELAY);
    
    // Always keep display on if not paired
    if (!paired && !displayOn) {
      displayOn = true;
      lastUI = (UIState)-1;
    }

    // Inactivity timeout: 5 minutes (300,000 ms)
    if (paired && displayOn && (millis() - lastActivityTime > 300000)) {
      displayOn = false;
      tft.fillScreen(ILI9341_BLACK);
    } else if (!displayOn && (millis() - lastActivityTime <= 300000)) {
      displayOn = true;
      lastUI = (UIState)-1; // Force redraw
    }

    if (!displayOn) {
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(1000));
      continue;
    }

    if (uiTimeout > 0 && millis() > uiTimeout) {
      xSemaphoreTake(stateMutex, portMAX_DELAY);
      currentUIState = UI_NORMAL;
      uiStateTimeout = 0;
      xSemaphoreGive(stateMutex);
      ui = UI_NORMAL;
    }

    bool uiChanged = (ui != lastUI);
    if (uiChanged) {
      lastUI = ui;
      lastWifi = (wl_status_t)255;
      for(int i=0; i<6; i++) oldWeights[i] = -1;
      oldTime[0] = '\0';
    }

    if (ui == UI_PAIR_CONFIRM) {
      if (uiChanged) drawPairingConfirm(nameBuf, limit);
    } 
    else if (ui == UI_TARE_COMPLETE) {
      if (uiChanged) drawTareComplete(lastTaredMaterial);
    }
    else if (ui == UI_BLE_PROVISION) {
      if (uiChanged) drawBleProvision();
    }
    else if (ui == UI_CLOUD_ALERT) {
      if (uiChanged) drawCloudAlert(cloudAlertMessage);
    }
    else {
      if (!paired) {
        if (uiChanged) drawPairingMode();
      }
      else if (!tared) {
        if (uiChanged) {
          tft.fillScreen(COLOR_BG);
          drawHeader("WAITING", NULL);
          tft.setFont(&FreeSans12pt7b);
          tft.setTextColor(COLOR_ACCENT);
          tft.setCursor(10, 120);
          tft.print("Please Tare in App");
        }
      }
      else {
        // Redraw whole dashboard if ANY value changes (prevents artifacting with FreeSans)
        bool needsRedraw = uiChanged || (strcmp(timeStr, oldTime) != 0);
        for(int i=0; i<6; i++) {
          if (weights[i] != oldWeights[i]) needsRedraw = true;
        }
        
        if (needsRedraw) {
           drawDashboardGrid(names, weights, dayStr, timeStr);
           for(int i=0; i<6; i++) oldWeights[i] = weights[i];
           strcpy(oldTime, timeStr);
           
           // Force Wi-Fi icon to redraw since drawDashboardGrid clears the screen
           lastWifi = (wl_status_t)255;
        }
      }
    }

    wl_status_t currentWifi = WiFi.status();
    if (currentWifi != lastWifi || uiChanged) {
      lastWifi = currentWifi;
      drawWiFiSymbol(currentWifi == WL_CONNECTED, 290, 20); // Top right inside Header
    }

    xSemaphoreGive(displayMutex);
    vTaskDelay(pdMS_TO_TICKS(1000));
  }
}
