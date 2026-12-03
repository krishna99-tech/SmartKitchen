// =============================================================================
// DISPLAY SPECIFICATIONS & HARDWARE CONFIGURATION
// Display Controller  : ILI9341 (SPI TFT LCD)
// Physical Screen Size: 2.8" (or 2.4") Diagonal
// Resolution          : 320 x 240 Pixels (Landscape)
// Coordinate Range    : X: [0 to 319], Y: [0 to 239]
// =============================================================================

#ifndef DISPLAYMANAGER_H
#define DISPLAYMANAGER_H
#include "State.h"
#include <freertos/FreeRTOS.h>
#include <freertos/queue.h>

struct DisplayData {
    UIState state;
    char name[32];
    float weight;
    float lastConsumed;
    char day[10];
    char timeStr[10];
    char alertMessage[64];
    // limit removed — backend-only
};

extern QueueHandle_t displayQueue;
extern QueueHandle_t uiCommandQueue;

enum UiCommandType {
    UI_CMD_DRAW_DASHBOARD,
    UI_CMD_DRAW_CALIBRATING,
    UI_CMD_DRAW_CALIB_DONE,
    UI_CMD_DRAW_CLOUD_ALERT,
    UI_CMD_DRAW_PAIRING,
    UI_CMD_DRAW_TARE_COMPLETE,
    UI_CMD_DRAW_TARE_PROMPT,
    UI_CMD_DRAW_BLE_PROVISION
};

struct UiCommand {
    UiCommandType type;
    int   scaleIdx;    // for calibrating / done screens
    float factor;      // calibration factor for DONE
    char  message[64]; // for cloud alert
};

bool enqueueUiCommand(const UiCommand &cmd);

void drawLogoFullScreen();
void drawBootLoadingScreen(const char* statusText = nullptr);
void drawPairingMode();
void drawPairingConfirm(char allNames[6][32]);
void drawTareComplete(const char* mName);
void drawTarePrompt(int sIdx);
void drawMainDashboard(const char* name, float weight, float lastConsumed, const char* day, const char* timeStr);
void drawDashboardGrid(char names[6][32], float weights[6], const char* dayStr, const char* timeStr, bool fullRedraw = true);
void drawInventoryAlert(const char* title, const char* message);
void drawAppAlert(const char* title, const char* message);
void drawSystemAlert(const char* message);
void drawWifiConnectedScreen(const char* ssid);
void drawConsumptionScreen(const char* mName, float consumedGrams, float remainingGrams, int scaleIdx);
void drawCloudSyncScreen(const char* statusText = nullptr);
void queueAlert(const char* title, const char* message, unsigned long durationMs = 6000, bool soundBuzzer = true);
void queueConsumption(int scaleIdx, const char* name, float deltaGrams, float remainingGrams);
void TaskDisplay(void* pvParameters);
void drawWiFiSymbol(bool connected, int x, int y, uint16_t bgColor = 0x0315);
void setUIState(UIState s, unsigned long durationMs = 0);
#endif
