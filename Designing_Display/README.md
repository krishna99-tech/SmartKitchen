# KitchenOS — Display Design & Screen Simulator Suite

This directory contains standalone, production-accurate firmware sketches for designing, previewing, and scrolling all **13 KitchenOS UI screens** on the 2.8" SPI TFT LCD (ILI9341).

---

## Directory Structure

```text
Designing_Display/
├── NodeA_Display_Design/
│   └── NodeA_Display_Design.ino     <-- ESP32 Node A (Displays all 15 screens with dummy data)
├── NodeB_Button_Controller/
│   └── NodeB_Button_Controller.ino  <-- ESP32 Node B (Dual push buttons to scroll screens via Serial2)
├── display_screens_preview.html     <-- Interactive Browser Simulator (Preview all 15 screens in HTML)
└── README.md                        <-- Hardware wiring, screen guide & instructions
```

---

## 1. Complete Catalog of Exact Production Screens (0 to 14)

All screens use the exact functions, colors, fonts, and icons directly from [`firmware/main_ble/Nodes/KitchenOS_NodeA_UI/DisplayManager.cpp`](file:///c:/Users/vakav/flutterapps/newsmartkitchen/firmware/main_ble/Nodes/KitchenOS_NodeA_UI/DisplayManager.cpp):

| # | Screen Function | Title / Header | Description & Native Icons |
| :-: | :--- | :--- | :--- |
| **0** | `drawLogoFullScreen()` | *(Full Screen)* | Official Padmi 160×116 RGB565 logo scaled 2× from `padmi_logo.h`. |
| **1** | `drawBleProvision()` | **WIFI SETUP** | BLE prompt with `"Connect via BLE:"` and `DEVICE_ID`. |
| **2** | `drawPairingMode()` | **PAIRING MODE** | `"DEVICE ID"`, bold Device ID, `"Scan in app to pair"`, offline Wi-Fi icon. |
| **3** | `drawPairingConfirm()` | **PAIRED!** | Active scale list with green checkmark circles and `"S1"`, `"S2"` slot badges. |
| **4** | `drawWaitingTare()` | **WAITING TARE** | Lists scales needing taring: `"S1: Turmeric"` in red, tare hint at bottom. |
| **5** | `drawDashboardGrid()` | **SMART KITCHEN** | 2-row × 3-column cards (`drawUsageCard`) with spice names, weights, last used, and footer. |
| **6** | `drawConsumptionScreen()` | **CONSUMPTION** | Slot pill, spice name, big 24pt green weight (`25.0 g`), `"CONSUMED"`, `"Remaining"`. |
| **7** | `drawTarePrompt()` | **TARING** | `"Empty the container"`, `"Taring waiting for: [Material]"`, `"Tap Tare in App when empty"`. |
| **8** | `drawTareComplete()` | **TARE COMPLETE** | `"[Material] successfully zeroed!"`, `"Syncing with cloud..."`. |
| **9** | `drawCalibrating()` | **CALIBRATION** | Material name, step instructions (`"Follow app instructions"`), two-tone progress bar. |
| **10** | `drawCalibrationDone()` | **CALIBRATION DONE** | `"Scale 1 factor = 198.42"` with green checkmark lines. |
| **11** | `drawWifiConnectedScreen()` | **WIFI CONNECTED** | Big green check circle, connected SSID banner, `"Internet & Cloud Online"`. |
| **12** | `drawInventoryAlert()` | **LIMIT EXCEEDED** | Red header, white exclamation circle icon, wrapped message text. |
| **13** | `drawAppAlert()` | **RECIPE ALERT** | Slate blue header, blue `'i'` info circle icon, wrapped alert message. |
| **14** | `drawSystemAlert()` | **FACTORY RESET** | Dark slate card, amber restore cycle circle with arrow, `"Clearing Storage..."`. |

---

## 2. Hardware Wiring Diagram

### A. Node A $\leftrightarrow$ 2.8" SPI TFT LCD (ILI9341 320x240)

| ILI9341 Pin | ESP32 Node A Pin | Function |
| :--- | :--- | :--- |
| **VCC** | `5V` or `3.3V` | Display Power |
| **GND** | `GND` | Ground |
| **CS** | `GPIO 25` | Chip Select |
| **RESET** | `GPIO 21` | Hardware Reset |
| **DC** (Data/Command) | `GPIO 22` | Register Select |
| **MOSI** (SDI) | `GPIO 23` | VSPI MOSI |
| **SCK** (CLK) | `GPIO 18` | VSPI SCK |
| **LED** (Backlight) | `3.3V` (via 100Ω) | Backlight Anode |
| **MISO** (SDO) | `GPIO 19` | VSPI MISO |

---

### B. Inter-ESP Serial2 UART (Node B $\rightarrow$ Node A)

| Node B (Controller) Pin | Node A (Display) Pin | Purpose |
| :--- | :--- | :--- |
| **GPIO 17 (TX2)** | **GPIO 16 (RX2)** | Transmits screen change commands |
| **GPIO 16 (RX2)** | **GPIO 17 (TX2)** | Receives acknowledgments |
| **GND** | **GND** | **Common Ground (MANDATORY)** |

---

### C. Node B $\leftrightarrow$ Dual Push Buttons

| Component | Node B Pin | Connection Details |
| :--- | :--- | :--- |
| **Next Button** | `GPIO 26` | Push Button between `GPIO 26` and `GND` (Internal pull-up enabled) |
| **Prev Button** | `GPIO 27` | Push Button between `GPIO 27` and `GND` (Internal pull-up enabled) |

---

## 3. How to Compile & Flash in Arduino IDE

### Required Arduino Libraries:
Ensure you have these libraries installed via the **Library Manager** (`Ctrl + Shift + I`):
1. `Adafruit GFX Library`
2. `Adafruit ILI9341`
3. `ArduinoJson` (v6 or v7)

### Upload Steps:
1. **Flash Node A:**
   - Open [`NodeA_Display_Design/NodeA_Display_Design.ino`](file:///c:/Users/vakav/flutterapps/newsmartkitchen/Designing_Display/NodeA_Display_Design/NodeA_Display_Design.ino).
   - Select Board: **ESP32 Dev Module**.
   - Connect Node A via USB and click **Upload**.
2. **Flash Node B:**
   - Open [`NodeB_Button_Controller/NodeB_Button_Controller.ino`](file:///c:/Users/vakav/flutterapps/newsmartkitchen/Designing_Display/NodeB_Button_Controller/NodeB_Button_Controller.ino).
   - Connect Node B via USB and click **Upload**.

---

## 4. Standalone Testing Without Node B

You can test all 13 screens on Node A immediately without connecting Node B by using the **Arduino Serial Monitor** at **115200 baud**:
* Type **`n`** $\rightarrow$ Advances to Next Screen.
* Type **`p`** $\rightarrow$ Moves to Previous Screen.
* Type **`a`** $\rightarrow$ Toggles **Auto-Slideshow mode** (cycles through every screen every 4 seconds automatically).
* Type **`0` through `9`** $\rightarrow$ Jumps directly to that screen number.

