/*
 =========================================================================================
  KitchenOS — Node A Display Design & Screen Simulator (Commercial Production Edition)
  Target Board: ESP32 (Node A - UI Controller)
  
  DISPLAY SPECIFICATIONS:
  - Display Model    : 2.8" (or 2.4") SPI TFT LCD (ILI9341)
  - Resolution       : 320 x 240 Pixels (Landscape mode: Width = 320, Height = 240)
  - Color Depth      : 16-bit RGB565 High Color
  - Coordinate Range : X = 0..319, Y = 0..239
  - Layout Grid Zones:
      * Status Bar Area : (X: 0..320, Y: 0..28)   - Height: 28px
      * Main Content    : (X: 0..320, Y: 29..217) - Height: 188px
      * Footer Ticker   : (X: 0..320, Y: 218..240)- Height: 22px
  
  COMMERCIAL PRODUCTION UI HIGHLIGHTS:
  - Deep Obsidian Slate Palette (#0B0F17 background, #151C28 card surfaces, #263244 borders)
  - Modern 4-bar Wi-Fi signal strength indicator (no jagged pixel circles)
  - Centered modal containers with 8-12px rounded corners and glowing accent badges
  - Emerald Green (#10B981) typography for active measurements & zeroed tare states
  - Symmetrical status bar with left brand indicator, centered title, right Wi-Fi & clock
  - Informative footer ticker with contextual hints and hardware timestamps
  
  Controls:
  - Receives 'next_screen' / 'prev_screen' from Node B push buttons over Serial2 (RX: 16).
  - Can also be controlled via USB Serial Monitor (type 'n' for next, 'p' for prev, or 0-14).
 =========================================================================================
*/

#include <Arduino.h>
#include <SPI.h>
#include <Adafruit_GFX.h>
#include <Adafruit_ILI9341.h>
#include <ArduinoJson.h>
#include "padmi_logo.h"

// Custom GFX Fonts
#include <Fonts/FreeSans9pt7b.h>
#include <Fonts/FreeSansBold9pt7b.h>
#include <Fonts/FreeSans12pt7b.h>
#include <Fonts/FreeSansBold12pt7b.h>
#include <Fonts/FreeSansBold18pt7b.h>
#include <Fonts/FreeSansBold24pt7b.h>

// =============================================================================
// HARDWARE PIN DEFINITIONS (Node A)
// =============================================================================
#define TFT_MOSI 23
#define TFT_MISO 19
#define TFT_SCK  18
#define TFT_CS   25
#define TFT_DC   22
#define TFT_RST  21

#define RX2_PIN  16
#define TX2_PIN  17

Adafruit_ILI9341 tft = Adafruit_ILI9341(TFT_CS, TFT_DC, TFT_RST);

// =============================================================================
// PRODUCTION COLOR DEFINITIONS (Obsidian Slate Palette - RGB565)
// =============================================================================
#define COLOR_BG          0x0863 // #0B0F17 Ultra-deep Obsidian
#define COLOR_CARD        0x10E5 // #151C28 Rich Slate Card Surface
#define COLOR_CARD_BORDER 0x2188 // #263244 Subtle 1px Border
#define COLOR_HEADER_BG   0x10A4 // #101622 Integrated Status Bar
#define COLOR_FOOTER_BG   0x0883 // #0D131D Ticker Footer Bar

#define COLOR_TEXT_WHITE  0xFFFF // #FFFFFF Crisp White
#define COLOR_TEXT_MUTED  0x9537 // #94A3B8 Secondary Text
#define COLOR_TEXT_DARK   0x63B1 // #64748B Subtle Tertiary Hint
#define COLOR_EMERALD     0x15D0 // #10B981 Live Measurements & Success
#define COLOR_AMBER       0xFCE0 // #F59E0B Active Channels & Accents
#define COLOR_CYAN        0x3DFE // #38BDF8 BLE, System & Info
#define COLOR_CRIMSON     0xEA28 // #EF4444 Budget Limits & Warnings

#define NUM_SCALES        6

// 6 Per-Channel Signature Accents
const uint16_t CHANNEL_COLORS[6] = {
  0x3DFE, // CH1: Sky Blue   (#38BDF8)
  0xFB8E, // CH2: Coral Coral (#F87171)
  0xFDE4, // CH3: Amber Gold  (#FBBF24)
  0x3693, // CH4: Mint Green  (#34D399)
  0xC43F, // CH5: Violet      (#C084FC)
  0xFC87  // CH6: Orange      (#FB923C)
};

// =============================================================================
// DUMMY CONFIGURATION & DATA (Matching KitchenOS Production)
// =============================================================================
String DEVICE_ID = "KitchenOS-F07AB00B65F4";
bool isWifiConnected = true;
int activeScaleCount = 6;

char materialNames[6][32] = {
  "Turmeric",
  "Chili Powder",
  "Coriander",
  "Cumin",
  "Mustard",
  "Garam Masala"
};

float dummyWeights[6] = { 142.5, 88.0, 210.5, 45.0, 160.0, 75.5 };
float dummyLastConsumed[6] = { 12.5, 4.0, 25.0, 2.5, 5.0, 8.0 };

// Forward declarations
void drawModernWifi(int x, int y, bool online);
void drawStatusBar(const char* title, bool online = true, const char* timeStr = "14:30");
void drawFooterBar(const char* hintText, const char* rightText = "SUN 08 NOV");
void drawCenteredString(const char* text, int y, const GFXfont* font, uint16_t color);

// =============================================================================
// MODERN GFX UTILITIES & CORE BARS
// =============================================================================

// Modern 4-bar Wi-Fi signal strength indicator
void drawModernWifi(int x, int y, bool online) {
  const int barHeights[4] = {4, 7, 10, 13};
  const int barW = 3;
  const int spacing = 5;

  for (int i = 0; i < 4; i++) {
    int bx = x + (i * spacing);
    int by = y + (13 - barHeights[i]);
    uint16_t col = online ? COLOR_EMERALD : COLOR_TEXT_DARK;
    tft.fillRect(bx, by, barW, barHeights[i], col);
  }

  if (!online) {
    tft.drawLine(x - 2, y + 13, x + 18, y - 1, COLOR_CRIMSON);
    tft.drawLine(x - 2, y + 14, x + 18, y,     COLOR_CRIMSON);
  }
}

// Centered text using GFX Font bounds
void drawCenteredString(const char* text, int y, const GFXfont* font, uint16_t color) {
  tft.setFont(font);
  tft.setTextColor(color);
  int16_t x1, y1;
  uint16_t w, h;
  tft.getTextBounds(text, 0, y, &x1, &y1, &w, &h);
  int x = max(5, (320 - (int)w) / 2);
  tft.setCursor(x, y);
  tft.print(text);
}

// Integrated Symmetrical Status Bar (H: 28px)
void drawStatusBar(const char* title, bool online, const char* timeStr) {
  tft.fillRect(0, 0, 320, 28, COLOR_HEADER_BG);
  tft.drawFastHLine(0, 28, 320, COLOR_CARD_BORDER);

  // Left Brand Pulse Dot + Name
  tft.fillCircle(12, 14, 3, online ? COLOR_EMERALD : COLOR_CRIMSON);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(22, 11);
  tft.print("KitchenOS");

  // Center Title
  if (title && strlen(title) > 0) {
    tft.setFont(&FreeSansBold9pt7b);
    tft.setTextColor(COLOR_AMBER);
    int16_t x1, y1;
    uint16_t w, h;
    tft.getTextBounds(title, 0, 19, &x1, &y1, &w, &h);
    int cx = max(80, (320 - (int)w) / 2);
    tft.setCursor(cx, 19);
    tft.print(title);
  }

  // Right Wi-Fi & Clock
  drawModernWifi(258, 7, online);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor(284, 11);
  tft.print(timeStr);
}

// Symmetrical Bottom Ticker Bar (H: 22px)
void drawFooterBar(const char* hintText, const char* rightText) {
  tft.fillRect(0, 218, 320, 22, COLOR_FOOTER_BG);
  tft.drawFastHLine(0, 218, 320, COLOR_CARD_BORDER);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor(10, 225);
  tft.print(hintText);

  if (rightText && strlen(rightText) > 0) {
    tft.setTextColor(COLOR_TEXT_DARK);
    int rw = strlen(rightText) * 6;
    tft.setCursor(312 - rw, 225);
    tft.print(rightText);
  }
}

// =============================================================================
// SCREEN 0: FULLSCREEN BOOT LOGO SCREEN
// =============================================================================
void drawLogoFullScreen() {
  tft.fillScreen(COLOR_BG);

  // Centered logo enclosure card with amber border
  tft.fillRoundRect(80, 22, 160, 116, 10, COLOR_CARD);
  tft.drawRoundRect(80, 22, 160, 116, 10, COLOR_AMBER);

  // Render 160x116 Padmi Logo from PROGMEM
  for (int y = 0; y < padmi_logo_height; y++) {
    for (int x = 0; x < padmi_logo_width; x++) {
      uint16_t color = pgm_read_word(&padmi_logo[y * padmi_logo_width + x]);
      tft.drawPixel(80 + x, 22 + y, color);
    }
  }

  // Brand Name
  drawCenteredString("KitchenOS", 162, &FreeSansBold12pt7b, COLOR_TEXT_WHITE);

  // Subtitle
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_AMBER);
  const char* sub = "SMART MULTI-SCALE HUB";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 175);
  tft.print(sub);

  // Progress Loader
  tft.fillRoundRect(80, 194, 160, 6, 3, COLOR_CARD_BORDER);
  tft.fillRoundRect(80, 194, 115, 6, 3, COLOR_EMERALD);

  // Version
  tft.setTextColor(COLOR_TEXT_DARK);
  const char* ver = "v1.0.0 (Production)";
  tft.setCursor((320 - strlen(ver) * 6) / 2, 214);
  tft.print(ver);
}

// =============================================================================
// SCREEN 1: BLE ONBOARDING & WI-FI SETUP
// =============================================================================
void drawBleProvision() {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("WIFI ONBOARDING", false);

  // Central Card
  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CARD_BORDER);

  // Status Pill: BLE Discovery
  tft.fillRoundRect(22, 44, 115, 18, 9, COLOR_CARD_BORDER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_CYAN);
  tft.setCursor(30, 49);
  tft.print("* BLE DISCOVERY");

  // Headline
  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(22, 80);
  tft.print("Connect Device in Mobile App");

  // Instruction
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor(22, 98);
  tft.print("Open KitchenOS App -> Add Appliance -> Select Device:");

  // Highlighted Device ID Box
  tft.fillRoundRect(22, 114, 276, 38, 8, COLOR_BG);
  tft.drawRoundRect(22, 114, 276, 38, 8, COLOR_CYAN);

  drawCenteredString(DEVICE_ID.c_str(), 138, &FreeSansBold12pt7b, COLOR_CYAN);

  // Sub hint
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_DARK);
  const char* hint = "Ensure Bluetooth is turned ON on your phone";
  tft.setCursor((320 - strlen(hint) * 6) / 2, 176);
  tft.print(hint);

  drawFooterBar("Ready for provisioning", "BLE Active");
}

// =============================================================================
// SCREEN 2: PAIRING MODE
// =============================================================================
void drawPairingMode() {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("PAIRING MODE", false);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CARD_BORDER);

  // Radar Pulse Rings
  tft.drawCircle(160, 68, 20, COLOR_CYAN);
  tft.drawCircle(160, 68, 12, COLOR_CARD_BORDER);
  tft.fillCircle(160, 68, 5, COLOR_CYAN);

  drawCenteredString("Awaiting App Pairing", 108, &FreeSansBold12pt7b, COLOR_TEXT_WHITE);

  // Device ID Container
  tft.fillRoundRect(35, 122, 250, 36, 8, COLOR_BG);
  tft.drawRoundRect(35, 122, 250, 36, 8, COLOR_AMBER);

  drawCenteredString(DEVICE_ID.c_str(), 146, &FreeSansBold12pt7b, COLOR_AMBER);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* sub = "Scan QR code or select ID in App";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 178);
  tft.print(sub);

  drawFooterBar("Press hardware button to cancel", "Pairing...");
}

// =============================================================================
// SCREEN 3: PAIRING CONFIRMED (2-Column Grid)
// =============================================================================
void drawPairingConfirm(char allNames[6][32], int scaleCount) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("PAIRED SUCCESSFULLY", true);

  const int colX[2] = {12, 164};
  const int rowY[3] = {34, 82, 130};

  for (int i = 0; i < 6; i++) {
    int cx = colX[i % 2];
    int cy = rowY[i / 2];

    tft.fillRoundRect(cx, cy, 144, 44, 8, COLOR_CARD);
    tft.drawRoundRect(cx, cy, 144, 44, 8, COLOR_CARD_BORDER);

    // Green Check Circle
    tft.fillCircle(cx + 16, cy + 22, 9, COLOR_EMERALD);
    tft.drawLine(cx + 12, cy + 22, cx + 15, cy + 25, COLOR_TEXT_WHITE);
    tft.drawLine(cx + 15, cy + 25, cx + 20, cy + 18, COLOR_TEXT_WHITE);

    // Slot Label
    tft.setFont();
    tft.setTextSize(1);
    tft.setTextColor(CHANNEL_COLORS[i]);
    tft.setCursor(cx + 32, cy + 12);
    tft.printf("CH %d", i + 1);

    // Material Name
    tft.setTextColor(COLOR_TEXT_WHITE);
    tft.setCursor(cx + 32, cy + 26);
    char buf[16];
    strncpy(buf, allNames[i], 12);
    buf[12] = '\0';
    tft.print(buf);
  }

  // Bottom Confirmation Pill
  tft.fillRoundRect(12, 182, 296, 28, 6, COLOR_HEADER_BG);
  tft.drawRoundRect(12, 182, 296, 28, 6, COLOR_CYAN);

  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_CYAN);
  drawCenteredString("6 of 6 Scales Activated & Online", 201, &FreeSansBold9pt7b, COLOR_CYAN);

  drawFooterBar("Ready to tare via app", "Paired");
}

// =============================================================================
// SCREEN 4: WAITING TARE (Empty Container Required)
// =============================================================================
void drawWaitingTare() {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("SETUP REQUIRED", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CRIMSON);

  // Warning Badge
  tft.fillCircle(28, 52, 9, COLOR_CRIMSON);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(26, 48);
  tft.print("!");

  tft.setFont(&FreeSansBold9pt7b);
  tft.setCursor(44, 56);
  tft.print("Empty Container Taring Required");

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor(20, 74);
  tft.print("The following scales require zero-offset calibration:");

  // Pending scale rows
  for (int i = 0; i < 4; i++) {
    int y = 92 + (i * 22);
    tft.fillRoundRect(20, y, 280, 19, 5, COLOR_BG);
    tft.drawRoundRect(20, y, 280, 19, 5, 0x3800); // Dark red border

    tft.setFont();
    tft.setTextSize(1);
    tft.setTextColor(COLOR_AMBER);
    tft.setCursor(28, y + 6);
    tft.printf("CH %d", i + 1);

    tft.setTextColor(COLOR_TEXT_WHITE);
    tft.setCursor(65, y + 6);
    tft.print(materialNames[i]);

    tft.setTextColor(COLOR_CRIMSON);
    tft.setCursor(205, y + 6);
    tft.print("PENDING TARE");
  }

  drawFooterBar("Open mobile app and tap 'Tare' for each scale", "Tare Needed");
}

// =============================================================================
// SCREEN 5: MAIN 6-SLOT DASHBOARD GRID
// =============================================================================
void drawDashboardGrid(char names[6][32], float weights[6],
                       const char* dayStr, const char* timeStr,
                       bool fullRedraw) {
  if (fullRedraw) {
    tft.fillScreen(COLOR_BG);
    drawStatusBar("SMART KITCHEN", true, timeStr);
  }

  // 2 rows x 3 columns: Margins: 8px, Gutters: 8px -> W: 96, H: 84
  const int cx[6] = {8, 112, 216, 8, 112, 216};
  const int cy[6] = {34, 34, 34, 124, 124, 124};

  for (int i = 0; i < NUM_SCALES; i++) {
    int x = cx[i];
    int y = cy[i];
    int w = 96;
    int h = 84;

    // Card Surface
    tft.fillRoundRect(x, y, w, h, 8, COLOR_CARD);
    tft.drawRoundRect(x, y, w, h, 8, COLOR_CARD_BORDER);

    // Channel Indicator Pill
    tft.fillRoundRect(x + 6, y + 5, 26, 12, 4, COLOR_CARD_BORDER);
    tft.setFont();
    tft.setTextSize(1);
    tft.setTextColor(CHANNEL_COLORS[i]);
    tft.setCursor(x + 10, y + 7);
    tft.printf("C%d", i + 1);

    // Material Name (Centered)
    tft.setTextColor(COLOR_TEXT_WHITE);
    int nw = strlen(names[i]) * 6;
    tft.setCursor(x + max(4, (w - nw) / 2), y + 23);
    tft.print(names[i]);

    // Live Weight in Large Emerald Typography
    char valBuf[16];
    snprintf(valBuf, sizeof(valBuf), "%.1f", weights[i]);
    tft.setFont(&FreeSansBold12pt7b);
    tft.setTextColor(COLOR_EMERALD);
    int16_t x1, y1; uint16_t tw, th;
    tft.getTextBounds(valBuf, 0, 0, &x1, &y1, &tw, &th);
    tft.setCursor(x + max(4, (w - (int)tw - 12) / 2), y + 54);
    tft.print(valBuf);

    // Unit 'g'
    tft.setFont();
    tft.setTextSize(1);
    tft.setTextColor(0x6EE7); // Mint Green
    tft.setCursor(x + max(4, (w + (int)tw - 8) / 2), y + 46);
    tft.print("g");

    // Subtitle Pill
    tft.fillRoundRect(x + 6, y + 66, w - 12, 13, 3, COLOR_HEADER_BG);
    tft.setTextColor(COLOR_TEXT_MUTED);
    const char* sub = "LAST USED";
    tft.setCursor(x + (w - strlen(sub) * 6) / 2, y + 69);
    tft.print(sub);
  }

  drawFooterBar("* System Ready * Motion Active", dayStr);
}

// =============================================================================
// SCREEN 6: CONSUMPTION EVENT HERO POP-UP
// =============================================================================
void drawConsumptionScreen(const char* mName, float consumedGrams, float remainingGrams, int scaleIdx) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("CONSUMPTION EVENT", true);

  // Hero Card
  tft.fillRoundRect(10, 34, 300, 178, 12, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 12, COLOR_EMERALD);

  // Slot Pill
  tft.fillRoundRect(22, 44, 90, 20, 6, 0x0A67); // Deep Forest Green
  tft.drawRoundRect(22, 44, 90, 20, 6, COLOR_EMERALD);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(0xA7F3);
  tft.setCursor(28, 50);
  tft.printf("SLOT %d * LIVE", scaleIdx + 1);

  // Spice Name
  drawCenteredString(mName, 86, &FreeSansBold12pt7b, COLOR_TEXT_WHITE);

  // Big Consumed Weight
  char valBuf[20];
  snprintf(valBuf, sizeof(valBuf), "%.1f", consumedGrams);
  tft.setFont(&FreeSansBold24pt7b);
  tft.setTextColor(COLOR_EMERALD);
  int16_t x1, y1; uint16_t tw, th;
  tft.getTextBounds(valBuf, 0, 0, &x1, &y1, &tw, &th);
  int vx = (320 - (int)tw - 20) / 2;
  tft.setCursor(vx, 132);
  tft.print(valBuf);

  // Unit 'g'
  tft.setFont(&FreeSansBold12pt7b);
  tft.setTextColor(0x6EE7);
  tft.setCursor(vx + tw + 4, 132);
  tft.print("g");

  // Tag Badge
  tft.fillRoundRect(110, 146, 100, 18, 9, COLOR_CARD_BORDER);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_AMBER);
  const char* tag = "CONSUMED";
  tft.setCursor(110 + (100 - strlen(tag) * 6) / 2, 151);
  tft.print(tag);

  // Remaining weight
  char remBuf[40];
  snprintf(remBuf, sizeof(remBuf), "Container Remaining: %.1fg", remainingGrams);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor((320 - strlen(remBuf) * 6) / 2, 184);
  tft.print(remBuf);

  drawFooterBar("Auto-closing in 3s...", "Returning to Grid");
}

// =============================================================================
// SCREEN 7: TARE PROMPT WIZARD
// =============================================================================
void drawTarePrompt(int scaleIdx) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("TARE WIZARD", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CARD_BORDER);

  drawCenteredString("Place Empty Container on Scale", 62, &FreeSansBold9pt7b, COLOR_TEXT_WHITE);

  // Target Channel Container
  tft.fillRoundRect(35, 76, 250, 48, 8, COLOR_BG);
  tft.drawRoundRect(35, 76, 250, 48, 8, COLOR_AMBER);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_AMBER);
  tft.setCursor(45, 86);
  tft.print("TARGET CHANNEL:");

  char line[32];
  snprintf(line, sizeof(line), "CH %d: %s", scaleIdx + 1, materialNames[scaleIdx]);
  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(45, 112);
  tft.print(line);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* hint = "Ensure container is clean and empty";
  tft.setCursor((320 - strlen(hint) * 6) / 2, 146);
  tft.print(hint);

  // App action button graphic
  tft.fillRoundRect(40, 164, 240, 24, 12, 0x0A67);
  tft.setTextColor(0xA7F3);
  const char* btn = "TAP 'TARE' IN MOBILE APP TO ZERO";
  tft.setCursor((320 - strlen(btn) * 6) / 2, 172);
  tft.print(btn);

  drawFooterBar("Waiting for Tare Trigger...", "Tare Ready");
}

// =============================================================================
// SCREEN 8: TARE COMPLETE
// =============================================================================
void drawTareComplete(const char* mName) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("TARE COMPLETE", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_EMERALD);

  // Double Checkmark Circle
  tft.fillCircle(160, 72, 22, COLOR_EMERALD);
  tft.drawCircle(160, 72, 25, 0x3693);
  tft.drawLine(150, 72, 156, 79, COLOR_TEXT_WHITE);
  tft.drawLine(151, 72, 157, 79, COLOR_TEXT_WHITE);
  tft.drawLine(156, 79, 172, 64, COLOR_TEXT_WHITE);
  tft.drawLine(157, 79, 173, 64, COLOR_TEXT_WHITE);

  char titleBuf[40];
  snprintf(titleBuf, sizeof(titleBuf), "%s Container Zeroed", mName);
  drawCenteredString(titleBuf, 118, &FreeSansBold12pt7b, COLOR_TEXT_WHITE);

  drawCenteredString("Net Weight: 0.0 g", 146, &FreeSansBold12pt7b, COLOR_EMERALD);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* sub = "Offset stored to EEPROM & synced to Cloud";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 174);
  tft.print(sub);

  drawFooterBar("Ready for refilling spice", "Returning in 3s");
}

// =============================================================================
// SCREEN 9: CALIBRATION WIZARD
// =============================================================================
void drawCalibrating(int scaleIdx, const char* step) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("CALIBRATION WIZARD", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CARD_BORDER);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_AMBER);
  tft.setCursor(22, 48);
  tft.printf("SCALE %d * %s", scaleIdx + 1, materialNames[scaleIdx]);

  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(22, 74);
  tft.print("Place 100.0g Test Weight on Scale");

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  tft.setCursor(22, 94);
  tft.print("Acquiring 8 ADC stability samples...");

  // Progress Bar (65%)
  tft.fillRoundRect(22, 116, 276, 16, 8, COLOR_BG);
  tft.drawRoundRect(22, 116, 276, 16, 8, COLOR_CARD_BORDER);
  tft.fillRoundRect(22, 116, 180, 16, 8, COLOR_AMBER);

  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(150, 120);
  tft.print("65%");

  tft.setTextColor(COLOR_TEXT_DARK);
  tft.setCursor(22, 156);
  tft.print("Sampling Raw ADC: 8382912 | Noise: 0.04g");

  drawFooterBar("Keep scale platform still and stable", "Sampling...");
}

// =============================================================================
// SCREEN 10: CALIBRATION DONE
// =============================================================================
void drawCalibrationDone(int scaleIdx, float factor) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("CALIBRATION COMPLETE", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_EMERALD);

  tft.fillCircle(160, 68, 20, COLOR_EMERALD);
  tft.drawLine(152, 68, 157, 74, COLOR_TEXT_WHITE);
  tft.drawLine(153, 68, 158, 74, COLOR_TEXT_WHITE);
  tft.drawLine(157, 74, 170, 61, COLOR_TEXT_WHITE);
  tft.drawLine(158, 74, 171, 61, COLOR_TEXT_WHITE);

  drawCenteredString("Calibration Saved", 110, &FreeSansBold12pt7b, COLOR_TEXT_WHITE);

  char factorBuf[40];
  snprintf(factorBuf, sizeof(factorBuf), "Factor: %.2f (Scale %d)", factor, scaleIdx + 1);
  drawCenteredString(factorBuf, 138, &FreeSansBold12pt7b, COLOR_EMERALD);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* sub = "Permanent Flash EEPROM Updated";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 166);
  tft.print(sub);

  drawFooterBar("Precision calibrated to +/-0.1g", "Saved");
}

// =============================================================================
// SCREEN 11: WI-FI CONNECTED & AWS ONLINE
// =============================================================================
void drawWifiConnectedScreen(const char* ssid) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("NETWORK ONLINE", true);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_CYAN);

  tft.fillCircle(160, 68, 20, COLOR_EMERALD);
  tft.drawLine(152, 68, 157, 74, COLOR_TEXT_WHITE);
  tft.drawLine(157, 74, 170, 61, COLOR_TEXT_WHITE);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* sub = "Connected to Wi-Fi:";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 102);
  tft.print(sub);

  // SSID Box
  tft.fillRoundRect(35, 116, 250, 32, 6, COLOR_BG);
  tft.drawRoundRect(35, 116, 250, 32, 6, COLOR_CYAN);
  drawCenteredString(ssid, 138, &FreeSansBold9pt7b, COLOR_CYAN);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_EMERALD);
  const char* cloud = "* AWS IoT Cloud Online (TLS 1.2)";
  tft.setCursor((320 - strlen(cloud) * 6) / 2, 172);
  tft.print(cloud);

  drawFooterBar("Ready for smart kitchen automation", "Cloud Online");
}

// =============================================================================
// SCREEN 12: BUDGET LIMIT EXCEEDED ALERT
// =============================================================================
void drawInventoryAlert(const char* title, const char* message) {
  tft.fillScreen(COLOR_BG);

  // Crimson Emergency Header (H: 64px)
  tft.fillRect(0, 0, 320, 64, 0x9800); // Dark Crimson
  tft.drawFastHLine(0, 64, 320, COLOR_CRIMSON);

  // Hazard Icon
  tft.fillCircle(160, 22, 11, COLOR_TEXT_WHITE);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(0x9800);
  tft.setCursor(158, 18);
  tft.print("!");

  drawCenteredString("BUDGET LIMIT EXCEEDED", 48, &FreeSansBold9pt7b, COLOR_TEXT_WHITE);

  // Alert Detail Card
  tft.fillRoundRect(10, 72, 300, 140, 10, COLOR_CARD);
  tft.drawRoundRect(10, 72, 300, 140, 10, COLOR_CRIMSON);

  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(0xFB8E); // Coral
  tft.setCursor(22, 96);
  tft.print("CH 1: Turmeric Limit Reached");

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(22, 118);
  tft.print("Current Intake: 142.5 g  (Weekly Budget: 100.0 g)");

  // 142% Over-budget bar
  tft.fillRoundRect(22, 134, 276, 12, 6, COLOR_CARD_BORDER);
  tft.fillRoundRect(22, 134, 276, 12, 6, COLOR_CRIMSON);

  tft.setTextColor(0xFE38);
  tft.setCursor(22, 160);
  tft.print("142.5% OF RECOMMENDED WEEKLY INTAKE");

  drawFooterBar("Alert logged to companion app", "Press to dismiss");
}

// =============================================================================
// SCREEN 13: RECIPE ASSISTANT STEP
// =============================================================================
void drawAppAlert(const char* title, const char* message) {
  tft.fillScreen(COLOR_BG);

  // Deep Cyan Step Header
  tft.fillRect(0, 0, 320, 64, 0x0A6B);
  tft.drawFastHLine(0, 64, 320, COLOR_CYAN);

  tft.fillCircle(160, 22, 11, COLOR_CYAN);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(0x0A6B);
  tft.setCursor(158, 18);
  tft.print("i");

  drawCenteredString("RECIPE ASSISTANT STEP", 48, &FreeSansBold9pt7b, COLOR_TEXT_WHITE);

  tft.fillRoundRect(10, 72, 300, 140, 10, COLOR_CARD);
  tft.drawRoundRect(10, 72, 300, 140, 10, COLOR_CYAN);

  tft.setFont(&FreeSansBold9pt7b);
  tft.setTextColor(COLOR_CYAN);
  tft.setCursor(22, 96);
  tft.print("Butter Chicken Masala * Step 4 of 8");

  tft.setTextColor(COLOR_TEXT_WHITE);
  tft.setCursor(22, 124);
  tft.print("Add 10.0g Cumin to the cooking pot now.");

  // Target Pill
  tft.fillRoundRect(22, 144, 276, 28, 6, COLOR_BG);
  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_EMERALD);
  tft.setCursor(32, 154);
  tft.print("Target: 10.0g  |  Lift Container to Dispense");

  drawFooterBar("Syncing live scale measurements with recipe timer", "Recipe Mode");
}

// =============================================================================
// SCREEN 14: FACTORY RESET SYSTEM ALERT
// =============================================================================
void drawSystemAlert(const char* message) {
  tft.fillScreen(COLOR_BG);
  drawStatusBar("HARDWARE MAINTENANCE", false);

  tft.fillRoundRect(10, 34, 300, 178, 10, COLOR_CARD);
  tft.drawRoundRect(10, 34, 300, 178, 10, COLOR_AMBER);

  // Reset circular arrow icon
  tft.drawCircle(160, 66, 16, COLOR_AMBER);
  tft.drawLine(172, 58, 178, 66, COLOR_AMBER);
  tft.drawLine(178, 66, 170, 68, COLOR_AMBER);

  drawCenteredString("FACTORY RESET INITIATED", 102, &FreeSansBold9pt7b, COLOR_TEXT_WHITE);

  tft.setFont();
  tft.setTextSize(1);
  tft.setTextColor(COLOR_TEXT_MUTED);
  const char* sub = "Erasing NVS network credentials & load cell tare offsets...";
  tft.setCursor((320 - strlen(sub) * 6) / 2, 124);
  tft.print(sub);

  // Status pill
  tft.fillRoundRect(40, 142, 240, 22, 6, 0x2902);
  tft.drawRoundRect(40, 142, 240, 22, 6, COLOR_AMBER);
  tft.setTextColor(COLOR_AMBER);
  const char* clear = "CLEARING STORAGE & FLASH";
  tft.setCursor((320 - strlen(clear) * 6) / 2, 149);
  tft.print(clear);

  tft.setTextColor(COLOR_CRIMSON);
  const char* rst = "Device will restart in 2 seconds";
  tft.setCursor((320 - strlen(rst) * 6) / 2, 184);
  tft.print(rst);

  drawFooterBar("Do not power off device during reset", "Resetting...");
}

// =============================================================================
// SCREEN ENUMERATION & DISPATCHER
// =============================================================================
enum ScreenIndex {
  SCREEN_LOGO = 0,
  SCREEN_BLE_PROVISION,
  SCREEN_PAIRING_MODE,
  SCREEN_PAIRING_CONFIRM,
  SCREEN_WAITING_TARE,
  SCREEN_DASHBOARD_GRID,
  SCREEN_CONSUMPTION,
  SCREEN_TARE_PROMPT,
  SCREEN_TARE_COMPLETE,
  SCREEN_CALIBRATING,
  SCREEN_CALIBRATION_DONE,
  SCREEN_WIFI_CONFIRMED,
  SCREEN_INVENTORY_ALERT,
  SCREEN_APP_ALERT,
  SCREEN_SYSTEM_ALERT,
  TOTAL_SCREENS
};

int currentScreen = SCREEN_DASHBOARD_GRID;

void displayScreen(int index) {
  currentScreen = (index + TOTAL_SCREENS) % TOTAL_SCREENS;
  
  Serial.printf("\n=========================================\n");
  Serial.printf(" [Node A] Displaying Screen %d / %d:\n", currentScreen, TOTAL_SCREENS - 1);
  
  switch (currentScreen) {
    case SCREEN_LOGO:
      Serial.println(" -> drawLogoFullScreen()");
      drawLogoFullScreen();
      break;
    case SCREEN_BLE_PROVISION:
      Serial.println(" -> drawBleProvision()");
      drawBleProvision();
      break;
    case SCREEN_PAIRING_MODE:
      Serial.println(" -> drawPairingMode()");
      drawPairingMode();
      break;
    case SCREEN_PAIRING_CONFIRM:
      Serial.println(" -> drawPairingConfirm()");
      drawPairingConfirm(materialNames, activeScaleCount);
      break;
    case SCREEN_WAITING_TARE:
      Serial.println(" -> drawWaitingTare()");
      drawWaitingTare();
      break;
    case SCREEN_DASHBOARD_GRID:
      Serial.println(" -> drawDashboardGrid()");
      drawDashboardGrid(materialNames, dummyLastConsumed, "08-Nov", "14:30", true);
      break;
    case SCREEN_CONSUMPTION:
      Serial.println(" -> drawConsumptionScreen()");
      drawConsumptionScreen("Turmeric", 12.5, 130.0, 0);
      break;
    case SCREEN_TARE_PROMPT:
      Serial.println(" -> drawTarePrompt()");
      drawTarePrompt(0);
      break;
    case SCREEN_TARE_COMPLETE:
      Serial.println(" -> drawTareComplete()");
      drawTareComplete("Turmeric");
      break;
    case SCREEN_CALIBRATING:
      Serial.println(" -> drawCalibrating()");
      drawCalibrating(0, "Follow app instructions");
      break;
    case SCREEN_CALIBRATION_DONE:
      Serial.println(" -> drawCalibrationDone()");
      drawCalibrationDone(0, 198.42);
      break;
    case SCREEN_WIFI_CONFIRMED:
      Serial.println(" -> drawWifiConnectedScreen()");
      drawWifiConnectedScreen("JioFiber-5G");
      break;
    case SCREEN_INVENTORY_ALERT:
      Serial.println(" -> drawInventoryAlert()");
      drawInventoryAlert("LIMIT EXCEEDED", "Turmeric weekly limit exceeded!");
      break;
    case SCREEN_APP_ALERT:
      Serial.println(" -> drawAppAlert()");
      drawAppAlert("RECIPE ALERT", "Add 10g Cumin to the pot.");
      break;
    case SCREEN_SYSTEM_ALERT:
      Serial.println(" -> drawSystemAlert()");
      drawSystemAlert("Erasing all settings...");
      break;
  }
}

// =============================================================================
// SETUP
// =============================================================================
void setup() {
  Serial.begin(115200);
  delay(1000);

  // Initialize Inter-ESP Serial2 (RX: 16, TX: 17)
  Serial2.begin(115200, SERIAL_8N1, RX2_PIN, TX2_PIN);

  // Initialize TFT Display
  tft.begin();
  tft.setRotation(3); // Landscape (matching KitchenOS production 320x240)
  tft.fillScreen(COLOR_BG);

  Serial.println("\n*********************************************************");
  Serial.println("  KitchenOS — Node A Production Screen Simulator        ");
  Serial.println("  Commercial UI Redesign (Obsidian Slate 320x240)       ");
  Serial.println("*********************************************************");
  Serial.println("Controls:");
  Serial.println(" - Press Button 1 (GPIO 26 on Node B) -> NEXT Screen");
  Serial.println(" - Press Button 2 (GPIO 27 on Node B) -> PREV Screen");
  Serial.println(" - Type 'n' (Next), 'p' (Prev) in Serial Monitor");
  Serial.println(" - Type '0' to '9' for direct screen jump");
  Serial.println("*********************************************************\n");

  // Show Main Dashboard by default
  displayScreen(SCREEN_DASHBOARD_GRID);
}

// =============================================================================
// MAIN LOOP
// =============================================================================
void loop() {
  // 1. Listen for JSON scroll commands from Node B over Serial2
  if (Serial2.available()) {
    String payload = Serial2.readStringUntil('\n');
    payload.trim();
    if (payload.length() > 0) {
      Serial.printf("[Node A] Received Serial2 command: %s\n", payload.c_str());
      
      StaticJsonDocument<256> doc;
      DeserializationError err = deserializeJson(doc, payload);
      if (!err) {
        const char* type   = doc["type"];
        const char* action = doc["action"];
        
        if (type && strcmp(type, "ui_scroll") == 0) {
          if (action && strcmp(action, "next_screen") == 0) {
            displayScreen(currentScreen + 1);
          } else if (action && strcmp(action, "prev_screen") == 0) {
            displayScreen(currentScreen - 1);
          } else if (action && strcmp(action, "jump_screen") == 0) {
            int target = doc["screen"] | 0;
            displayScreen(target);
          }
        }
      }
    }
  }

  // 2. Listen for Serial Monitor keyboard commands
  if (Serial.available()) {
    char c = Serial.read();
    if (c == 'n' || c == 'N') {
      displayScreen(currentScreen + 1);
    } else if (c == 'p' || c == 'P') {
      displayScreen(currentScreen - 1);
    } else if (c >= '0' && c <= '9') {
      displayScreen(c - '0');
    }
  }

  delay(20);
}
