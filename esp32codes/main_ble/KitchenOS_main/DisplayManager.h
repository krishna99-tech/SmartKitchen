#ifndef DISPLAYMANAGER_H
#define DISPLAYMANAGER_H
#include "State.h"
void drawLogoFullScreen();
void drawPairingMode();
void drawPairingConfirm(const char* name, float limit);
void drawTareComplete();
void drawMainDashboard(const char* name, float weight, float lastConsumed, const char* day, const char* timeStr);
void TaskDisplay(void* pvParameters);
void drawWiFiSymbol(bool connected, int x, int y);
void setUIState(UIState s, unsigned long durationMs = 0);
#endif
