// =============================================================================
// DISPLAY SPECIFICATIONS & HARDWARE CONFIGURATION
// Display Controller  : ILI9341 (SPI TFT LCD)
// Physical Screen Size: 2.8" (or 2.4") Diagonal
// Resolution          : 320 x 240 Pixels (Landscape)
// Orientation         : Rotation 1 / 3 (Width = 320px, Height = 240px)
// Coordinate Range    : X: [0 to 319], Y: [0 to 239]
// Header Area         : (X: 2..318, Y: 2..40)   - H: 38px
// Main Content Area   : (X: 0..319, Y: 42..218) - H: 176px
// Footer Area         : (X: 2..318, Y: 220..238)- H: 18px
// =============================================================================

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
  lastActivityTime = millis();
  if (!displayOn) {
    displayOn = true;
    forceRedraw = true;
  }
  xSemaphoreGive(stateMutex);
}

// =============================================================================
// Helper drawing functions
// =============================================================================

static int lastDrawnWifi = -1;

void drawWiFiSymbol(bool connected, int x, int y, uint16_t bgColor) {
  uint16_t col = connected ? COLOR_SUCCESS : tft.color565(150, 150, 150);
  tft.fillRect(x - 16, y - 14, 32, 32, bgColor);
  int cy = y + 4;
  tft.drawCircle(x, cy, 14, col); tft.drawCircle(x, cy, 13, col);
  tft.drawCircle(x, cy,  9, col); tft.drawCircle(x, cy,  8, col);
  tft.drawCircle(x, cy,  4, col); tft.drawCircle(x, cy,  3, col);
  tft.fillRect(x - 16, cy, 32, 16, bgColor);
  tft.fillTriangle(x, cy, x - 16, cy, x - 16, cy - 16, bgColor);
  tft.fillTriangle(x, cy, x + 16, cy, x + 16, cy - 16, bgColor);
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

  // Draw Wi-Fi status symbol on the right (Green if connected, Red slash if disconnected)
  drawWiFiSymbol(isWifiConnected, 290, 20, COLOR_HEADER);
  lastDrawnWifi = (int)isWifiConnected;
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
  tft.setCursor(6, 225); 
  if (strlen(timeStr) > 0 && strcmp(timeStr, "--:--") != 0) {
    tft.print("Last:");
    tft.print(timeStr);
  } else {
    tft.print("Last:--:--");
  }
  
  tft.setTextColor(ILI9341_YELLOW);
  tft.setCursor(85, 225); 
  tft.print("Smart Kitchen Shelf");
  
  tft.setTextColor(ILI9341_WHITE);
  tft.setCursor(248, 225); 
  tft.print(dateStr);
}

// =============================================================================
// Screen draw functions
// =============================================================================

void drawCalibrating(int scaleIdx, const char* step) {
  tft.fillScreen(COLOR_BG);
  
  drawHeader("CALIBRATION", NULL);
  
  int16_t x1, y1; uint16_t w, h;
  
  // Display material name prominently
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_ACCENT);
  tft.getTextBounds(materialNames[scaleIdx], 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 100);
  tft.print(materialNames[scaleIdx]);
  
  // Display instruction step
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.getTextBounds(step, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 140);
  tft.print(step);
  
  // Progress Bar
  int barW = 260, barH = 12;
  int barX = (320 - barW) / 2, barY = 180;
  tft.fillRoundRect(barX, barY, barW, barH, 6, tft.color565(50, 50, 70));
  tft.fillRoundRect(barX, barY, barW / 3, barH, 6, COLOR_ACCENT);
}

void drawTarePrompt(int scaleIdx) {
  tft.fillScreen(COLOR_BG);
  
  drawHeader("TARING", NULL);
  
  int16_t x1, y1; uint16_t w, h;
  
  // "Empty the container" instruction
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  const char* step = "Empty the container";
  tft.getTextBounds(step, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 75);
  tft.print(step);
  
  // "Taring waiting for" text
  const char* line1 = "Taring waiting for:";
  tft.getTextBounds(line1, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 115);
  tft.print(line1);
  
  // Display material name prominently
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_ACCENT);
  tft.getTextBounds(materialNames[scaleIdx], 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 155);
  tft.print(materialNames[scaleIdx]);
  
  // Sub-instruction at the bottom
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(150, 150, 150));
  const char* sub = "Tap Tare in App when empty";
  tft.getTextBounds(sub, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 200);
  tft.print(sub);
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
}

void drawPairingMode() {
  tft.fillScreen(COLOR_BG);
  drawHeader("PAIRING MODE", NULL);
  
  int16_t x1, y1; uint16_t w, h;
  
  // Row 1: Label
  const char* label = "DEVICE ID";
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.getTextBounds(label, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 100);
  tft.print(label);
  
  // Row 2: Actual ID
  tft.setFont(&FreeSansBold12pt7b); // Reduced from 18pt to prevent overflow
  tft.setTextColor(COLOR_ACCENT);
  tft.getTextBounds(DEVICE_ID.c_str(), 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 150);
  tft.print(DEVICE_ID.c_str());
  
  // Row 3: Subtitle
  const char* sub = "Scan in app to pair";
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(150, 150, 150));
  tft.getTextBounds(sub, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 200);
  tft.print(sub);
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
  
  int16_t x1, y1; uint16_t w, h;
  
  // Material name (e.g. Flour)
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  tft.getTextBounds(mName, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 110);
  tft.print(mName);
  
  // Successfully zeroed message
  const char* msg2 = "successfully zeroed!";
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(COLOR_TEXT);
  tft.getTextBounds(msg2, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 150);
  tft.print(msg2);
  
  // Syncing status
  const char* syncMsg = "Syncing with cloud...";
  tft.setTextColor(tft.color565(150, 150, 150));
  tft.getTextBounds(syncMsg, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 190);
  tft.print(syncMsg);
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

void drawWrappedText(const char* message, int startX, int startY, int maxWidth, int lineHeight) {
  String msg = String(message);
  int yPos = startY;
  String currentLine = "";
  String word = "";
  
  for (unsigned int i = 0; i <= msg.length(); i++) {
    char c = (i < msg.length()) ? msg[i] : ' ';
    if (c == ' ' || i == msg.length()) {
      if (word.length() > 0) {
        String testLine = currentLine + (currentLine.length() > 0 ? " " : "") + word;
        int16_t x1, y1;
        uint16_t w, h;
        tft.getTextBounds(testLine.c_str(), startX, yPos, &x1, &y1, &w, &h);
        
        if (w > maxWidth && currentLine.length() > 0) {
          tft.setCursor(startX, yPos);
          tft.print(currentLine);
          yPos += lineHeight;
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
  if (currentLine.length() > 0) {
    tft.setCursor(startX, yPos);
    tft.print(currentLine);
  }
}

void drawInventoryAlert(const char* title, const char* message) {
  tft.fillScreen(COLOR_BG);
  drawHeader("HEALTH ALERT", NULL);

  // Replace any legacy "INVENTORY ALERT" with the proper "LIMIT EXCEEDED" page
  const char* finalTitle = (title && strlen(title) > 0 && strcmp(title, "INVENTORY ALERT") != 0) ? title : "LIMIT EXCEEDED";
  uint16_t cardBg     = tft.color565(16, 24, 36);
  uint16_t cardBorder = tft.color565(160, 45, 55);
  uint16_t insetBg    = tft.color565(28, 14, 18);

  // Main Alert Card
  tft.fillRoundRect(10, 44, 300, 170, 10, cardBg);
  tft.drawRoundRect(10, 44, 300, 170, 10, cardBorder);
  tft.fillRoundRect(11, 45, 298, 4, 2, COLOR_ERROR);

  // Warning Triangle Icon (cx=160, cy=72)
  tft.fillTriangle(160, 54, 138, 90, 182, 90, COLOR_ERROR);
  tft.fillRect(159, 64, 3, 13, ILI9341_WHITE);
  tft.fillRect(159, 80, 3, 4, ILI9341_WHITE);

  // Title: LIMIT EXCEEDED
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  int16_t x1, y1; uint16_t w, h;
  tft.getTextBounds(finalTitle, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 114);
  tft.print(finalTitle);

  // Subtle divider
  tft.drawFastHLine(22, 124, 276, tft.color565(65, 32, 38));

  // Inset Message Box
  tft.fillRoundRect(20, 134, 280, 68, 8, insetBg);
  tft.drawRoundRect(20, 134, 280, 68, 8, tft.color565(100, 35, 42));

  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(255, 210, 210));
  const char* finalMsg = (message && strlen(message) > 0) ? message : "Weekly limit exceeded!";
  drawWrappedText(finalMsg, 30, 158, 260, 22);

  // Footer strip
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(tft.color565(255, 160, 160));
  tft.setCursor(82, 225);
  tft.print("Returning to dashboard...");
}

void drawAppAlert(const char* title, const char* message) {
  tft.fillScreen(COLOR_BG);
  
  // Full-bleed Top Header in deep Slate Blue
  uint16_t slate = tft.color565(30, 60, 100);
  uint16_t border = tft.color565(60, 150, 255);
  tft.fillRect(0, 0, 320, 80, slate);
  tft.drawLine(0, 80, 320, 80, border);
  tft.drawLine(0, 81, 320, 81, border);
  
  // 'i' Info icon
  tft.fillCircle(160, 25, 12, border);
  tft.fillCircle(160, 25, 10, slate);
  tft.fillRect(158, 17, 4, 4, border);
  tft.fillRect(158, 23, 4, 10, border);
  
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE); 
  
  int16_t x1, y1; uint16_t w, h;
  tft.getTextBounds(title, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 65);
  tft.print(title);
  
  tft.setFont(&FreeSans12pt7b);
  tft.setTextColor(COLOR_TEXT);
  drawWrappedText(message, 20, 120, 280, 28);
}

void drawSystemAlert(const char* message) {
  tft.fillScreen(COLOR_BG); 
  
  // Sleek, professional rounded card in dark slate with amber top accent bar
  uint16_t cardBg = tft.color565(18, 24, 34);
  uint16_t cardBorder = tft.color565(55, 75, 105);
  uint16_t accentCol = tft.color565(245, 165, 45); // Amber Gold
  uint16_t badgeBg = tft.color565(45, 32, 12);
  tft.fillRoundRect(12, 14, 296, 212, 14, cardBg);
  tft.drawRoundRect(12, 14, 296, 212, 14, cardBorder);
  tft.fillRoundRect(13, 15, 294, 4, 2, accentCol);
  
  // Reset / Restore Icon: 270° open circular arrow + center exclamation
  int icx = 160, icy = 46;
  tft.fillCircle(icx, icy, 22, badgeBg);
  tft.drawCircle(icx, icy, 22, tft.color565(110, 75, 20));
  tft.drawCircle(icx, icy, 14, accentCol);
  tft.drawCircle(icx, icy, 13, accentCol);
  // Cut 90-degree gap in top-right quadrant so arc looks like a true reset arrow
  tft.fillTriangle(icx, icy, icx + 16, icy - 16, icx + 16, icy + 2, badgeBg);
  // Crisp arrowhead at top of gap
  tft.fillTriangle(icx + 9, icy - 16, icx + 15, icy - 10, icx + 5, icy - 8, accentCol);
  // Center '!' indicator
  tft.fillRect(icx - 1, icy - 7, 3, 9, accentCol);
  tft.fillRect(icx - 1, icy + 4, 3, 3, accentCol);

  // Title: FACTORY RESET
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  const char* title = "FACTORY RESET";
  int16_t x1, y1; uint16_t w, h;
  tft.getTextBounds(title, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 90);
  tft.print(title);
  
  // Description Line 1
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(175, 190, 210));
  const char* desc1 = "Erasing network & pairing data...";
  tft.getTextBounds(desc1, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 118);
  tft.print(desc1);

  // Description Line 2
  const char* desc2 = "Restoring original factory settings.";
  tft.getTextBounds(desc2, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 140);
  tft.print(desc2);

  // Status Pill Badge in Amber
  tft.fillRoundRect(74, 156, 172, 24, 12, badgeBg);
  tft.drawRoundRect(74, 156, 172, 24, 12, accentCol);
  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(accentCol);
  const char* sub = "Clearing Storage...";
  tft.getTextBounds(sub, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 173);
  tft.print(sub);

  // Bottom Restart Hint
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(130, 145, 165));
  const char* hint = "Device will restart in 2s";
  tft.getTextBounds(hint, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 206);
  tft.print(hint);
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
    if (i >= activeScaleCount) continue;
    String nStr   = String(names[i]);
    String defStr = "Sensor " + String(i);
    String dName = (nStr != defStr && nStr != "Sensor" && nStr.length() > 0) ? nStr : ("Scale " + String(i + 1));
    if (dName.length() > 10) dName = dName.substring(0, 9) + ".";
    drawUsageCard(cx[i], cy[i], 100, 84,
                  dName.c_str(), weights[i],
                  ACCENT_COLORS[i], CARD_COLORS[i]);
  }
  drawFooter(timeStr, dayStr);
}

void drawWifiConnectedScreen(const char* ssid) {
  tft.fillScreen(COLOR_BG);
  drawHeader("WIFI CONNECTED", NULL);

  int16_t x1, y1; uint16_t w, h;

  // Center confirmation card
  uint16_t cardBg = tft.color565(18, 26, 36);
  uint16_t cardBorder = tft.color565(40, 60, 80);
  tft.fillRoundRect(16, 44, 288, 168, 12, cardBg);
  tft.drawRoundRect(16, 44, 288, 168, 12, cardBorder);

  // Big Green Check Circle
  tft.fillCircle(160, 78, 20, COLOR_SUCCESS);
  tft.drawLine(150, 78, 157, 86, ILI9341_WHITE);
  tft.drawLine(151, 78, 158, 86, ILI9341_WHITE);
  tft.drawLine(157, 86, 171, 71, ILI9341_WHITE);
  tft.drawLine(158, 86, 172, 71, ILI9341_WHITE);

  // Subtitle: "Connected to Network:"
  const char* sub = "Connected to Network:";
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(160, 175, 195));
  tft.getTextBounds(sub, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 120);
  tft.print(sub);

  // Large Bold SSID
  String sName = (ssid && strlen(ssid) > 0) ? String(ssid) : "Wi-Fi Network";
  if (sName.length() > 20) sName = sName.substring(0, 19) + "...";
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(COLOR_ACCENT);
  tft.getTextBounds(sName.c_str(), 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 150);
  tft.print(sName.c_str());

  // Status tag: "Internet & Cloud Online"
  const char* statusStr = "Internet & Cloud Online";
  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  tft.getTextBounds(statusStr, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 184);
  tft.print(statusStr);

  // Footer bar: auto-reverting
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(ILI9341_YELLOW);
  tft.setCursor(95, 225);
  tft.print("Ready to pair & use!");

  drawWiFiSymbol(true, 290, 20);
}

void drawConsumptionScreen(const char* mName, float consumedGrams, float remainingGrams, int scaleIdx) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CONSUMPTION", NULL);

  int16_t x1, y1; uint16_t w, h;
  uint16_t slotCol    = ACCENT_COLORS[scaleIdx % 6];
  uint16_t cardBg     = tft.color565(16, 24, 36);
  uint16_t cardBorder = tft.color565(42, 56, 76);
  uint16_t insetBg    = tft.color565(10, 15, 24);

  // Main Hero Card
  tft.fillRoundRect(10, 44, 300, 170, 10, cardBg);
  tft.drawRoundRect(10, 44, 300, 170, 10, cardBorder);
  // Top colored accent bar inside card
  tft.fillRoundRect(11, 45, 298, 4, 2, slotCol);

  // Top Row: Slot Badge (left) + Material Name
  tft.fillRoundRect(22, 55, 36, 22, 5, tft.color565(26, 36, 52));
  tft.drawRoundRect(22, 55, 36, 22, 5, slotCol);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(slotCol);
  tft.setCursor(32, 62);
  tft.printf("S%d", scaleIdx + 1);

  String dispName = (mName && strlen(mName) > 0) ? String(mName) : ("Scale " + String(scaleIdx + 1));
  if (dispName.length() > 16) dispName = dispName.substring(0, 15) + ".";
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  tft.setCursor(68, 73);
  tft.print(dispName.c_str());

  // Subtle horizontal divider
  tft.drawFastHLine(22, 84, 276, tft.color565(34, 46, 64));

  // Hero Consumed Amount: "25.0 g"
  char valBuf[32];
  snprintf(valBuf, sizeof(valBuf), "%.1f g", consumedGrams);
  tft.setFont(&FreeSansBold24pt7b);
  tft.setTextColor(COLOR_SUCCESS);
  tft.getTextBounds(valBuf, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 129);
  tft.print(valBuf);

  // "CONSUMED" Pill Badge
  tft.fillRoundRect(116, 139, 88, 18, 9, tft.color565(14, 52, 32));
  tft.drawRoundRect(116, 139, 88, 18, 9, COLOR_SUCCESS);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_SUCCESS);
  tft.setCursor(136, 144);
  tft.print("CONSUMED");

  // Bottom Inset Strip: Remaining Weight
  tft.fillRoundRect(20, 166, 280, 36, 8, insetBg);
  tft.drawRoundRect(20, 166, 280, 36, 8, tft.color565(32, 44, 62));

  tft.setFont(&FreeSans9pt7b);
  tft.setTextColor(tft.color565(150, 165, 185));
  tft.setCursor(32, 189);
  tft.print("Remaining");

  char remBuf[24];
  snprintf(remBuf, sizeof(remBuf), "%.1f g", max(0.0f, remainingGrams));
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  tft.getTextBounds(remBuf, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(288 - (int)w, 191);
  tft.print(remBuf);

  // Footer strip
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(ILI9341_YELLOW);
  tft.setCursor(65, 225);
  tft.print("Returning to dashboard in 3s...");
}

void drawCloudSyncScreen(const char* statusText) {
  tft.fillScreen(COLOR_BG);
  drawHeader("CLOUD SYNC", NULL);

  uint16_t cardBg     = tft.color565(16, 24, 36);
  uint16_t cardBorder = tft.color565(42, 56, 76);
  uint16_t cloudFill  = tft.color565(38, 125, 225);
  uint16_t cloudInner = tft.color565(22, 42, 72);

  // Centered Card
  tft.fillRoundRect(14, 46, 292, 166, 10, cardBg);
  tft.drawRoundRect(14, 46, 292, 166, 10, cardBorder);
  tft.fillRoundRect(15, 47, 290, 4, 2, COLOR_ACCENT);

  // Clean Solid Cloud + Corner Sync Badge
  int cx = 156;
  int cy = 96;
  tft.fillRoundRect(cx - 36, cy, 72, 24, 12, cloudFill);
  tft.fillCircle(cx - 17, cy - 2, 16, cloudFill);
  tft.fillCircle(cx + 3,  cy - 11, 21, cloudFill);
  tft.fillCircle(cx + 21, cy + 1,  14, cloudFill);

  // Corner Sync Badge overlapping bottom-right of cloud
  int bx = cx + 24;
  int by = cy + 15;
  tft.fillCircle(bx, by, 14, cardBg);
  tft.fillCircle(bx, by, 12, cloudInner);
  tft.drawCircle(bx, by, 12, COLOR_ACCENT);
  // Up / Down arrows inside corner badge
  tft.fillRect(bx - 5, by - 2, 2, 7, COLOR_ACCENT);
  tft.fillTriangle(bx - 4, by - 6, bx - 8, by - 1, bx, by - 1, COLOR_ACCENT);
  tft.fillRect(bx + 3, by - 5, 2, 7, ILI9341_WHITE);
  tft.fillTriangle(bx + 4, by + 6, bx, by + 1, bx + 8, by + 1, ILI9341_WHITE);

  // Status Title
  const char* msg = (statusText && strlen(statusText) > 0) ? statusText : "Syncing with Cloud...";
  int16_t x1, y1; uint16_t w, h;
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(ILI9341_WHITE);
  tft.getTextBounds(msg, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(20, (320 - (int)w) / 2), 154);
  tft.print(msg);

  // Subtitle
  const char* sub = "Updating containers & profile";
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(tft.color565(150, 170, 195));
  tft.setCursor(max(20, (320 - (int)(strlen(sub) * 6)) / 2), 170);
  tft.print(sub);

  // Clean 3-dot sync indicator
  tft.fillCircle(cx - 14, 194, 3, tft.color565(60, 90, 130));
  tft.fillCircle(cx,      194, 4, COLOR_ACCENT);
  tft.fillCircle(cx + 14, 194, 3, tft.color565(60, 90, 130));

  // Bottom footer with device ID
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(tft.color565(140, 165, 195));
  char devBuf[64];
  snprintf(devBuf, sizeof(devBuf), "Device: %s", DEVICE_ID.c_str());
  tft.setCursor(max(8, (320 - (int)(strlen(devBuf) * 6)) / 2), 225);
  tft.print(devBuf);
}

void drawBootLoadingScreen(const char* statusText) {
  tft.fillScreen(COLOR_BG);

  drawHeader("SMART KITCHEN", NULL);

  int cx = 160;
  int cy = 95;

  // Modern Animated/Glowing Loading Rings
  uint16_t primary = COLOR_ACCENT;
  uint16_t secondary = tft.color565(40, 110, 200);
  tft.drawCircle(cx, cy, 32, secondary);
  tft.drawCircle(cx, cy, 31, secondary);
  tft.drawCircle(cx, cy, 26, primary);
  tft.drawCircle(cx, cy, 25, primary);

  // Center pulse dot
  tft.fillCircle(cx, cy, 8, primary);

  // Status message in clear bold font
  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_TEXT);
  const char* msg = (statusText && strlen(statusText) > 0) ? statusText : "Starting KitchenOS...";
  int16_t x1, y1; uint16_t w, h;
  tft.getTextBounds(msg, 0, 0, &x1, &y1, &w, &h);
  tft.setCursor(max(10, (320 - (int)w) / 2), 175);
  tft.print(msg);

  // Subtitle
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(tft.color565(140, 170, 210));
  const char* sub = "Initializing hardware, please wait...";
  tft.setCursor(max(10, (320 - (int)(strlen(sub) * 6)) / 2), 198);
  tft.print(sub);

  // Bottom footer with device ID
  tft.fillRoundRect(2, 220, 316, 18, 5, COLOR_FOOTER);
  tft.setCursor(10, 225);
  tft.setTextColor(tft.color565(120, 150, 180));
  char devBuf[64];
  snprintf(devBuf, sizeof(devBuf), "Device: %s", DEVICE_ID.c_str());
  tft.print(devBuf);
}

void queueAlert(const char* title, const char* message, unsigned long durationMs, bool soundBuzzer) {
  AlertItem item;
  strncpy(item.title, title ? title : "ALERT", sizeof(item.title) - 1);
  item.title[sizeof(item.title) - 1] = '\0';
  strncpy(item.message, message ? message : "", sizeof(item.message) - 1);
  item.message[sizeof(item.message) - 1] = '\0';
  item.durationMs = durationMs > 0 ? durationMs : 6000;
  item.soundBuzzer = soundBuzzer;

  if (soundBuzzer) {
    if (commsMutex != NULL && xSemaphoreTake(commsMutex, pdMS_TO_TICKS(50)) == pdTRUE) {
      Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
      xSemaphoreGive(commsMutex);
    } else {
      Serial2.println("{\"type\":\"trigger_buzzer\",\"tone\":1}");
    }
  }

  if (alertQueue != NULL) {
    xQueueSend(alertQueue, &item, 0); // Non-blocking send
  }
}

void queueConsumption(int scaleIdx, const char* name, float deltaGrams, float remainingGrams) {
  if (scaleIdx < 0 || scaleIdx >= NUM_SCALES || deltaGrams <= 0.0f) return;
  ConsumptionEvent ev;
  ev.scaleIdx = scaleIdx;
  String nStr = (name && strlen(name) > 0) ? String(name) : "";
  String defStr = "Sensor " + String(scaleIdx);
  String dName = (nStr != defStr && nStr != "Sensor" && nStr.length() > 0) ? nStr : ("Scale " + String(scaleIdx + 1));
  strncpy(ev.materialName, dName.c_str(), sizeof(ev.materialName) - 1);
  ev.materialName[sizeof(ev.materialName) - 1] = '\0';
  ev.deltaGrams = deltaGrams;
  ev.remainingGrams = remainingGrams;
  ev.timestampMs = millis();

  if (consumptionQueue != NULL) {
    // Flush any stale/duplicate consumption events so only the latest valid event is queued
    ConsumptionEvent dummy;
    while (xQueueReceive(consumptionQueue, &dummy, 0) == pdPASS) {}
    xQueueSend(consumptionQueue, &ev, 0); // Non-blocking send
  }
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
  static UIState     lastDrawnUI = (UIState)-1;
  static wl_status_t lastWifi    = (wl_status_t)255;
  static float       oldWeights[6] = {-1,-1,-1,-1,-1,-1};
  static char        oldTime[10]   = "";
  static bool        oldTared[NUM_SCALES] = {false};
  static bool        oldCalibrated[NUM_SCALES] = {false};

  while (true) {

    // ═══════════════════════════════════════════════════════════════════════
    // STEP 1 — Snapshot shared state (mutex held as briefly as possible)
    // ═══════════════════════════════════════════════════════════════════════
    xSemaphoreTake(stateMutex, portMAX_DELAY);

    bool paired = isPaired;
    bool wifiConn = isWifiConnected;
    bool localForceRedraw = forceRedraw;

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

    // True only when ALL active sensors have been calibrated and tared
    bool tared = true;
    bool localTared[NUM_SCALES];
    bool localCalibrated[NUM_SCALES];
    int enabledScales = activeScaleCount;
    for (int i = 0; i < NUM_SCALES; i++) {
      localTared[i] = isTared[i];
      localCalibrated[i] = isCalibrated[i];
      if (i >= enabledScales) continue;
      if (!isTared[i] || !isCalibrated[i]) { 
        tared = false; 
      }
    }

    UIState       ui        = currentUIState;
    unsigned long uiTimeout = uiStateTimeout;

    xSemaphoreGive(stateMutex);   // ← release BEFORE any drawing

    // Detect if any tare or calibration status changed since last draw
    bool taredChanged = false;
    for (int i = 0; i < NUM_SCALES; i++) {
      if (localTared[i] != oldTared[i] || localCalibrated[i] != oldCalibrated[i]) { taredChanged = true; break; }
    }
    if (taredChanged) {
      for (int i = 0; i < NUM_SCALES; i++) {
        oldTared[i] = localTared[i];
        oldCalibrated[i] = localCalibrated[i];
      }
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

    // Inactivity sleep logic: sleep after 90 seconds of inactivity
    unsigned long inactivityTimeout = 90000UL;
    if (paired && tared && displayOn && (millis() - lastActivityTime > inactivityTimeout)) {
      displayOn = false;
      lastUI = (UIState)-1;  // Force full redraw on next wake
      tft.fillScreen(ILI9341_BLACK);
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(100));
      continue;  // skip drawing after blanking
    }

    if (!displayOn) {
      xSemaphoreGive(displayMutex);
      vTaskDelay(pdMS_TO_TICKS(100));
      continue;
    }

    // ═══════════════════════════════════════════════════════════════════════
    // Priority Dispatcher: Check Queues (Alerts have highest priority)
    // ═══════════════════════════════════════════════════════════════════════
    AlertItem nextAlert;
    if (ui != UI_INVENTORY_ALERT && ui != UI_SYSTEM_ALERT && ui != UI_APP_ALERT && ui != UI_CONSUMPTION) {
      if (alertQueue != NULL && xQueueReceive(alertQueue, &nextAlert, 0) == pdPASS) {
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        strncpy(cloudAlertTitle, nextAlert.title, sizeof(cloudAlertTitle) - 1);
        cloudAlertTitle[sizeof(cloudAlertTitle) - 1] = '\0';
        strncpy(cloudAlertMessage, nextAlert.message, sizeof(cloudAlertMessage) - 1);
        cloudAlertMessage[sizeof(cloudAlertMessage) - 1] = '\0';
        currentUIState = UI_INVENTORY_ALERT;
        uiStateTimeout = millis() + nextAlert.durationMs;
        displayOn = true;
        lastActivityTime = millis();
        forceRedraw = true;
        xSemaphoreGive(stateMutex);
        ui = UI_INVENTORY_ALERT;
        uiTimeout = uiStateTimeout;
      }
    }

    // When in UI_NORMAL or UI_CONSUMPTION (and paired & tared), check consumptionQueue
    if ((ui == UI_NORMAL || ui == UI_CONSUMPTION) && paired && tared) {
      ConsumptionEvent cEvt;
      if (consumptionQueue != NULL && xQueueReceive(consumptionQueue, &cEvt, 0) == pdPASS) {
        // Flush any trailing duplicates so only the latest preview event is shown
        ConsumptionEvent dummy;
        while (consumptionQueue != NULL && xQueueReceive(consumptionQueue, &dummy, 0) == pdPASS) {
          cEvt = dummy;
        }

        xSemaphoreTake(stateMutex, portMAX_DELAY);
        currentConsumptionDisplay = cEvt;
        currentUIState = UI_CONSUMPTION;
        uiStateTimeout = millis() + 3000UL; // 3 seconds per user requirement
        displayOn = true;
        lastActivityTime = millis();
        forceRedraw = true;
        xSemaphoreGive(stateMutex);
        lastDrawnUI = UI_NORMAL; // Ensure drawConsumptionScreen() redraws even if already in UI_CONSUMPTION
        ui = UI_CONSUMPTION;
        uiTimeout = uiStateTimeout;
      }
    }

    // Revert or chain timed states when timer expires
    if (uiTimeout > 0 && millis() > uiTimeout) {
      if (ui == UI_CONSUMPTION) {
        // Ensure queue is empty, then return directly to normal main screen
        ConsumptionEvent dummy;
        while (consumptionQueue != NULL && xQueueReceive(consumptionQueue, &dummy, 0) == pdPASS) {}

        xSemaphoreTake(stateMutex, portMAX_DELAY);
        currentUIState = UI_NORMAL;
        uiStateTimeout = 0;
        forceRedraw = true;
        for (int i = 0; i < NUM_SCALES; i++) {
          weights[i] = lastConsumedWeights[i];
        }
        xSemaphoreGive(stateMutex);
        ui = UI_NORMAL;
        uiTimeout = 0;
      } else if (ui == UI_INVENTORY_ALERT || ui == UI_APP_ALERT) {
        // Check if another alert is queued
        AlertItem queuedAlert;
        if (alertQueue != NULL && xQueueReceive(alertQueue, &queuedAlert, 0) == pdPASS) {
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          strncpy(cloudAlertTitle, queuedAlert.title, sizeof(cloudAlertTitle) - 1);
          cloudAlertTitle[sizeof(cloudAlertTitle) - 1] = '\0';
          strncpy(cloudAlertMessage, queuedAlert.message, sizeof(cloudAlertMessage) - 1);
          cloudAlertMessage[sizeof(cloudAlertMessage) - 1] = '\0';
          uiStateTimeout = millis() + queuedAlert.durationMs;
          forceRedraw = true;
          xSemaphoreGive(stateMutex);
          uiTimeout = uiStateTimeout;
        } else {
          xSemaphoreTake(stateMutex, portMAX_DELAY);
          currentUIState = UI_NORMAL;
          uiStateTimeout = 0;
          forceRedraw = true;
          xSemaphoreGive(stateMutex);
          ui = UI_NORMAL;
          uiTimeout = 0;
        }
      } else if (ui == UI_WIFI_CONFIRMED) {
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        currentUIState = UI_NORMAL;
        uiStateTimeout = 0;
        forceRedraw = true;
        for (int i = 0; i < NUM_SCALES; i++) {
          weights[i] = lastConsumedWeights[i];
        }
        xSemaphoreGive(stateMutex);
        ui = UI_NORMAL;
        uiTimeout = 0;
      } else {
        // Standard reversion for other timed screens (e.g. Tare Complete)
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        currentUIState = UI_NORMAL;
        uiStateTimeout = 0;
        forceRedraw = true;
        for (int i = 0; i < NUM_SCALES; i++) {
          weights[i] = lastConsumedWeights[i];
        }
        xSemaphoreGive(stateMutex);
        ui = UI_NORMAL;
        uiTimeout = 0;
      }
    }

    // ── Change detection ──
    bool uiChanged = (ui != lastUI) || taredChanged || localForceRedraw;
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
    if (ui == UI_BOOT_LOADING) {
      if (uiChanged) {
        char statusCopy[64];
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        strncpy(statusCopy, bootLoadingStatus, sizeof(statusCopy) - 1);
        statusCopy[sizeof(statusCopy) - 1] = '\0';
        xSemaphoreGive(stateMutex);
        drawBootLoadingScreen(statusCopy);
      }

    } else if (ui == UI_PAIR_CONFIRM) {
      // List every configured sensor name so the user can verify pairing
      if (uiChanged) drawPairingConfirm(names, enabledScales);

    } else if (ui == UI_TARE_COMPLETE) {
      if (uiChanged) drawTareComplete(lastTaredMaterial);

    } else if (ui == UI_BLE_PROVISION) {
      if (uiChanged) drawBleProvision();

    } else if (ui == UI_INVENTORY_ALERT) {
      if (uiChanged) drawInventoryAlert(cloudAlertTitle, cloudAlertMessage);

    } else if (ui == UI_APP_ALERT) {
      if (uiChanged) drawAppAlert(cloudAlertTitle, cloudAlertMessage);

    } else if (ui == UI_SYSTEM_ALERT) {
      if (uiChanged) drawSystemAlert(cloudAlertMessage);

    } else if (ui == UI_TARE_PROMPT) {
      if (uiChanged) drawTarePrompt(taringScaleIndex);

    } else if (ui == UI_CALIBRATING) {
      if (uiChanged) drawCalibrating(calibratingScaleIndex, "Follow app instructions");

    } else if (ui == UI_CALIBRATION_DONE) {
      if (uiChanged) drawCalibrationDone(calibratingScaleIndex, calibration_factors[calibratingScaleIndex]);

    } else if (ui == UI_CONSUMPTION) {
      if (lastDrawnUI != UI_CONSUMPTION) {
        lastDrawnUI = UI_CONSUMPTION;
        ConsumptionEvent disp;
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        disp = currentConsumptionDisplay;
        xSemaphoreGive(stateMutex);
        drawConsumptionScreen(disp.materialName, disp.deltaGrams, disp.remainingGrams, disp.scaleIdx);
      }

    } else if (ui == UI_WIFI_CONFIRMED) {
      lastDrawnUI = ui;
      if (uiChanged) {
        char sName[34];
        xSemaphoreTake(stateMutex, portMAX_DELAY);
        strncpy(sName, provisionedSSID, sizeof(sName) - 1);
        sName[sizeof(sName) - 1] = '\0';
        xSemaphoreGive(stateMutex);
        drawWifiConnectedScreen(sName);
      }

    } else if (ui == UI_CLOUD_SYNC) {
      if (uiChanged) {
        drawCloudSyncScreen("Syncing with Cloud...");
      }

    } else {
      // UI_NORMAL — pick the appropriate normal screen
      lastDrawnUI = ui;
      if (!paired) {
        if (uiChanged) drawPairingMode();
      } else if (!tared) {
        if (uiChanged || taredChanged) {
          tft.fillScreen(COLOR_BG);
          drawHeader("SETUP SCALES", NULL);
          tft.setFont(&FreeSans12pt7b);
          tft.setTextColor(COLOR_ACCENT);
          tft.setCursor(10, 66);
          tft.print("Pending Setup:");
          tft.setFont(&FreeSans9pt7b);
          int yPos = 90;
          for (int i = 0; i < NUM_SCALES; i++) {
            if (i >= enabledScales) continue;
            String nStr = String(names[i]);
            String defStr = "Sensor " + String(i);
            String displayName = (nStr != defStr && nStr != "Sensor" && nStr.length() > 0) ? nStr : ("Scale " + String(i + 1));
            if (!localCalibrated[i] || !localTared[i]) {
              tft.setCursor(20, yPos);
              tft.setTextColor(COLOR_ACCENT);
              tft.print("S"); tft.print(i + 1); tft.print(": ");
              tft.setTextColor(COLOR_ERROR);
              tft.print(displayName);
              tft.setTextColor(COLOR_TEXT);
              tft.print(!localCalibrated[i] ? (!localTared[i] ? " (Calib+Tare)" : " (Calib)") : " (Tare)");
              yPos += 21;
            }
          }
          tft.setFont();
          tft.setTextSize(1);
          tft.setTextColor(tft.color565(140, 200, 140));
          tft.setCursor(20, 224);
          tft.print("Calibrate & tare each pending sensor in app");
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

    // ── Wi-Fi icon (redrawn whenever status changes or on redraw, across all screens with a header) ──
    bool screenHasHeader = (ui != UI_BLE_PROVISION && ui != UI_INVENTORY_ALERT && 
                            ui != UI_APP_ALERT && ui != UI_SYSTEM_ALERT && ui != UI_CONSUMPTION);
    // Re-read isWifiConnected fresh to avoid stale snapshot when CommsManager updated it mid-loop
    bool freshWifiConn = isWifiConnected;
    if (screenHasHeader && ((int)freshWifiConn != lastDrawnWifi || uiChanged || localForceRedraw)) {
      lastDrawnWifi = (int)freshWifiConn;
      drawWiFiSymbol(freshWifiConn, 290, 20, COLOR_HEADER);
    }

    xSemaphoreGive(displayMutex);

    // Responsive UI loop: 100ms when awake for instant response, 500ms when sleeping
    vTaskDelay(pdMS_TO_TICKS(displayOn ? 100 : 500));
  }
}
