# KitchenOS: Dual-ESP32 Modular Edge Firmware

<p align="left">
  <a href="https://www.espressif.com/en/products/socs/esp32"><img src="https://img.shields.io/badge/ESP32-Dual--Core%20240MHz-E7352C?style=for-the-badge&logo=espressif&logoColor=white" alt="ESP32" /></a>
  <a href="https://www.freertos.org/"><img src="https://img.shields.io/badge/FreeRTOS-SMP%20Kernel-00A98F?style=for-the-badge&logo=freertos&logoColor=white" alt="FreeRTOS" /></a>
  <a href="https://github.com/espressif/arduino-esp32"><img src="https://img.shields.io/badge/Framework-Arduino%20ESP32-00979D?style=for-the-badge&logo=arduino&logoColor=white" alt="Arduino" /></a>
  <a href="https://aws.amazon.com/iot-core/"><img src="https://img.shields.io/badge/AWS%20IoT%20Core-MQTT%20mTLS-232F3E?style=for-the-badge&logo=amazonaws&logoColor=white" alt="AWS IoT Core" /></a>
  <a href="https://pubsubclient.knolleary.net/"><img src="https://img.shields.io/badge/Transport-mTLS%20Port%208883-0082FC?style=for-the-badge" alt="mTLS" /></a>
</p>

> [!NOTE]
> **Branch Edition:** `production`  
> This is the **Production** branch for the complete KitchenOS ecosystem. It houses the **Dual-ESP32 Edge Firmware** (`firmware/Nodes/`), **AWS Serverless Cloud Brain** (`aws/`), **Flutter Mobile Client** (`flutterapp/`), **Admin Portal** (`admin_portal/`), **CI/CD Workflows** (`.github/`), and **System Documentation** (`docs/`).

---

## 🏗️ Hardware Architecture & System Topology

KitchenOS distributes embedded responsibilities across two ESP32 microcontrollers communicating over an ultra-low latency, zero-heap UART channel:

```mermaid
flowchart LR
    subgraph NODE_A ["Node A: UI & Sensor Controller"]
        TFT["2.8-inch ILI9341 SPI Display\n(320x240 RGB)"]
        HX["MultiHX711 (6x Load Cells)\nShared Clock SCK: 32"]
        EEPROM["EEPROM Storage\n(Tare Offsets & Cal Factors)"]
        CORE_A0["Core 0: UART TaskCommsA"]
        CORE_A1["Core 1: TaskSensor & TaskDisplay"]
    end

    subgraph INTER_COMM ["Inter-Node Bus"]
        UART["Serial2 UART (115200 8N1)\nRx: 16 | Tx: 17\nFramed JSON Packets"]
    end

    subgraph NODE_B ["Node B: Network & Gateway Controller"]
        BUZZ["Passive PWM Buzzer\nGPIO 12 (LEDC)"]
        RST["Factory Reset Button\nGPIO 27 (Hold 3s)"]
        BTN["Wi-Fi Re-Provision Button\nGPIO 26 (Hold 3s)"]
        BLE["BLE GATT Server\n(Wi-Fi Onboarding)"]
        WIFI["Wi-Fi 802.11 b/g/n\nTLS 1.2 mTLS Client"]
        CORE_B0["Core 0: TaskNetwork & TaskCommsB"]
        CORE_B1["Core 1: TaskButton & Buzzer"]
    end

    NODE_A <==> UART <==> NODE_B
    NODE_B -->|"MQTT over mTLS (Port 8883)"| CLOUD["AWS IoT Core"]
```

---

## 📦 Firmware Directory Layout

The primary, active codebase is located in [`firmware/Nodes/`](firmware/Nodes/):

```
firmware/
└── Nodes/
    ├── KitchenOS_NodeA_UI/               # Node A: Display & Sensor Controller
    │   ├── KitchenOS_NodeA_UI.ino        # Setup and FreeRTOS task spawns
    │   ├── SensorManager.cpp / .h        # MultiHX711 sampling & stability engine
    │   ├── MultiHX711.cpp / .h           # 6-channel synchronized load cell driver
    │   ├── DisplayManager.cpp / .h       # ILI9341 320x240 SPI display renderer
    │   ├── CommsManager.cpp / .h         # Serial2 UART RX/TX with Node B
    │   ├── StorageManager.cpp / .h       # EEPROM (v0x06) & SPIFFS display state
    │   ├── State.cpp / .h                # Global memory state and mutexes
    │   └── Config.h                      # Node A GPIO pins, thresholds & timing
    │
    └── KitchenOS_NodeB_Net/              # Node B: Gateway & Network Controller
        ├── KitchenOS_NodeB_Net.ino       # Setup and gateway tasks
        ├── BuzzerManager.cpp / .h        # PWM passive buzzer driver (GPIO 12)
        ├── NetworkManager.cpp / .h       # Wi-Fi, SNTP time & MQTT over mTLS
        ├── FleetProvisioning.cpp / .h    # AWS IoT automated claim cert onboarding
        ├── BleProvisioning.cpp / .h      # BLE GATT server for Wi-Fi onboarding
        ├── ButtonManager.cpp / .h        # Factory reset hold handler (GPIO 27)
        ├── CommsManager.cpp / .h         # Serial2 UART bridge to Node A
        ├── StorageManager.cpp / .h       # SPIFFS certs & NVS Wi-Fi storage
        ├── State.cpp / .h                # Network & appliance state
        ├── Config.h                      # Node B GPIO pins & EEPROM offsets
        └── secrets.example.h             # Template -> copy to gitignored secrets.h
```

---

## ⚡ Subsystems & Technical Details

### 1. Node A: High-Precision Sensor Bus & Display Subsystem
* **Synchronous Phase-Lock Clocking:** All 6 load cells share a single clock line (`SCK = 32`). `MultiHX711::read_raw()` executes a synchronization window so all active cells complete ADC conversion simultaneously before 24 clock pulses are strobed, preventing cross-channel phase jitter.
* **Tare & Calibration Persistence:** Offsets and calibration factors are stored in EEPROM (`StorageManager`), ensuring scales retain zero baseline after power loss.
* **Core Partitioning:**
  * **Core 0:** `TaskCommsA` (Priority 1) handles inbound UART frames from Node B (`tare`, `calibrate`, `alert`, `update_dashboard`).
  * **Core 1:** `TaskSensor` (Priority 2) reads HX711 ADCs, evaluates container presence, and evaluates stability; `TaskDisplay` (Priority 1) refreshes the 320x240 SPI screen at 100ms intervals.

### 2. Node B: Network Gateway & Multi-Pattern Buzzer
* **Passive PWM Buzzer Engine ([`BuzzerManager.cpp`](firmware/Nodes/KitchenOS_NodeB_Net/BuzzerManager.cpp)):**  
  Uses ESP32 `LEDC` hardware PWM on **GPIO 12** at a 50% duty cycle for maximum acoustic resonance:
  * **`TONE_LONG_ALERT` (Tone 1):** Solid **2800 Hz** tone for **5.0 seconds** (triggered on health limits exceeded or low-stock alerts).
  * **`TONE_CONFIRM` (Tone 2):** Rising triad (**1500 Hz** $\rightarrow$ **2000 Hz** $\rightarrow$ **2600 Hz**, 130ms each) for pairing and Wi-Fi success.
  * **`TONE_FACTORY_RESET` (Tone 3):** Two **1800 Hz** blips followed by a **2800 Hz** long warning tone.
* **Mutual TLS (mTLS) Security:** Device authenticates with AWS IoT Core on port `8883` using unique X.509 client certificates and private keys.
* **Automated Fleet Provisioning:** If unprovisioned, Node B utilizes temporary claim certificates to request a permanent identity and certificate from AWS IoT Core automatically.
* **BLE Provisioning Server:** Enables the KitchenOS mobile app to securely transfer local Wi-Fi SSID and password over Bluetooth Low Energy.

---

## 📌 Pinout & Peripheral Mapping

### Node A (UI & Sensors)
| Peripheral | Function / Line | ESP32 GPIO |
|---|---|---|
| **HX711 Load Cells** | Shared Clock (`SCK`) | **GPIO 32** |
| | Data 1 (`DT1` - Scale 1) | **GPIO 14** |
| | Data 2 (`DT2` - Scale 2) | **GPIO 26** |
| | Data 3 (`DT3` - Scale 3) | **GPIO 27** |
| | Data 4 (`DT4` - Scale 4) | **GPIO 4** |
| | Data 5 (`DT5` - Scale 5) | **GPIO 33** |
| | Data 6 (`DT6` - Scale 6) | **GPIO 13** |
| **ILI9341 Display** | SPI (`MOSI` / `MISO` / `SCK`) | **GPIO 23 / 19 / 18** |
| | Control (`CS` / `DC` / `RST`) | **GPIO 25 / 22 / 21** |
| **Inter-Node UART** | Serial2 RX / TX | **RX: 16, TX: 17** |

### Node B (Network & Alerts)
| Peripheral | Function / Line | ESP32 GPIO |
|---|---|---|
| **Passive Buzzer** | Hardware PWM (LEDC) | **GPIO 12** |
| **Factory Reset Button** | Pull-up Input (`RESET_BTN_PIN`, hold > 3s) | **GPIO 27** |
| **Wi-Fi Provision Button** | Active-low Input (`BUTTON_PIN`, hold 3s) | **GPIO 26** |
| **Inter-Node UART** | Serial2 RX / TX | **RX: 16, TX: 17** |

---

## 🛠️ Build & Flashing Instructions

### Prerequisites
* **Arduino IDE 2.x** or **VS Code with PlatformIO**
* **ESP32 Board Package:** `esp32` by Espressif Systems (v2.0.14 or v3.0+)
* **Required Libraries:**
  * `ArduinoJson` (v6.21+ or v7.x)
  * `Adafruit GFX Library` & `Adafruit ILI9341`
  * `PubSubClient` (for MQTT)

### Target Board Settings (Both Nodes)
* **Board:** `ESP32 Dev Module`
* **CPU Frequency:** `240MHz (WiFi/BT)`
* **Flash Frequency:** `80MHz`
* **Flash Mode:** `QIO`
* **Partition Scheme:** `Minimal SPIFFS (1.9MB APP with OTA/190KB SPIFFS)` or `No OTA (2MB APP/2MB SPIFFS)`
* **Upload Speed:** `921600`
* **Core Debug Level:** `None` (or `Info` for serial diagnostics)

### Flashing Steps
1. **Configure Node B Secrets:**
   * Copy [`firmware/Nodes/KitchenOS_NodeB_Net/secrets.example.h`](firmware/Nodes/KitchenOS_NodeB_Net/secrets.example.h) to `firmware/Nodes/KitchenOS_NodeB_Net/secrets.h` (gitignored).
   * Fill in `SECRET_AWS_IOT_ENDPOINT`, `SECRET_CLAIM_CERT`, and `SECRET_CLAIM_KEY` (Wi-Fi credentials are provisioned over BLE from the Flutter app, not hardcoded).
2. **Flash Node A:**
   * Open [`firmware/Nodes/KitchenOS_NodeA_UI/KitchenOS_NodeA_UI.ino`](firmware/Nodes/KitchenOS_NodeA_UI/KitchenOS_NodeA_UI.ino).
   * Connect Node A via USB and hit **Upload**.
3. **Flash Node B:**
   * Open [`firmware/Nodes/KitchenOS_NodeB_Net/KitchenOS_NodeB_Net.ino`](firmware/Nodes/KitchenOS_NodeB_Net/KitchenOS_NodeB_Net.ino).
   * Connect Node B via USB and hit **Upload**.
4. **Verify Inter-Node Link:**
   * Open Serial Monitor at **115200 baud**.
   * Node B will output `[Buzzer] Initialized Passive Buzzer PWM on GPIO 12 (3 Tones)` and respond to Node A's `request_sync` over `Serial2`.
