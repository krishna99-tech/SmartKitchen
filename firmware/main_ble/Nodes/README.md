# KitchenOS Dual-Node Firmware: Complete Architecture & System Manual

## 1. Executive Summary & Distributed Hardware Architecture

The KitchenOS edge device is powered by a **distributed dual-microcontroller architecture** consisting of two ESP32 microcontrollers operating in tandem:
* **Node A (`KitchenOS_NodeA_UI`)**: **The UI, Graphic Engine, and Sensor Acquisition Hub**. Node A is dedicated to ultra-low-latency real-time tasks: multi-scale 24-bit ADC sampling, digital filtering, container state machine tracking, and driving a 320x240 SPI TFT display with custom typography.
* **Node B (`KitchenOS_NodeB_Net`)**: **The Network, Gateway, Security, and Cloud Interface**. Node B is dedicated to cryptographic Wi-Fi TLS negotiation, AWS IoT Core MQTT pub/sub streaming, BLE GATT provisioning, physical push-button interactions, AM312 PIR occupancy detection, and passive buzzer frequency modulation.

---

### Why Dual ESP32s? The Distributed Design Rationale

Attempting to run both the network stack and the real-time sensor/display engine on a single ESP32 causes severe hardware bottlenecks and software contention:
1. **RF Radiation & SPI Interrupt Interference**: During Wi-Fi packet bursts and TLS 1.2 RSA handshakes, current spikes on the 3.3V power rail and intense 2.4GHz RF radiation induce measurable micro-volt noise into high-impedance analog load cell sensors. Offloading network radios to Node B physically isolates the sensitive analog front-end on Node A.
2. **Watchdog Timer (WDT) Panics & Screen Tearing**: Driving a 320x240 ILI9341 display over SPI requires sustained CPU cycles. If TLS handshakes or blocking Wi-Fi reconnects run on the same chip, display frame rates drop, screen tearing occurs, and FreeRTOS task starvation triggers hardware watchdog panics.
3. **Memory Partitioning**: AWS IoT TLS buffers (mbedTLS), BLE GATT attribute tables, and JSON buffers consume over 120KB of internal SRAM. Separating nodes provides 100% of Node A's memory for display frame buffers, smoothing pipelines, and EEPROM cache.

---

### Hardware Interconnect & Pin Allocation Diagram

```
+--------------------------------------------------------------------------------------------------+
|                                    KITCHENOS HARDWARE TOPOLOGY                                   |
+--------------------------------------------------------------------------------------------------+

       +---------------------------------------------+
       |             NODE A: UI & SENSORS            |
       |                   (ESP32)                   |
       |                                             |
       |  [ILI9341 2.8" SPI TFT LCD (320x240)]       |
       |    - MOSI: GPIO 23                          |
       |    - MISO: GPIO 19                          |
       |    - SCK : GPIO 18                          |
       |    - CS  : GPIO 25                          |
       |    - DC  : GPIO 22                          |
       |    - RST : GPIO 21                          |
       |                                             |
       |  [6-Channel Load Cell Array (Multi-HX711)]  |
       |    - Shared Clock: GPIO 32 (LOADCELL_SCK)   |
       |    - Data Slot 1 : GPIO 14 (DT1)            |
       |    - Data Slot 2 : GPIO 26 (DT2)            |
       |    - Data Slot 3 : GPIO 27 (DT3)            |
       |    - Data Slot 4 : GPIO 4  (DT4)            |
       |    - Data Slot 5 : GPIO 33 (DT5)            |
       |    - Data Slot 6 : GPIO 13 (DT6)            |
       |                                             |
       |  [Inter-Node UART2 Bridge]                  |
       |    - RX: GPIO 16 <-----------------------+  |
       |    - TX: GPIO 17 ---------------------+  |  |
       +---------------------------------------|--|--+
                                               |  |   UART2 Full-Duplex (115200 Baud, 8N1)
                                               |  |   JSON Framing Protocol
       +---------------------------------------|--|--+
       |  [Inter-Node UART2 Bridge]            |  |  |
       |    - TX: GPIO 17 ---------------------+  |  |
       |    - RX: GPIO 16 <-----------------------+  |
       |                                             |
       |  [Peripherals & Sensors]                    |
       |    - AM312 PIR Motion Sensor: GPIO 33       |
       |    - Config / Reset Button  : GPIO 27       |
       |    - Passive Buzzer (PWM)   : GPIO 12       |
       |                                             |
       |  [Wireless Transceivers]                    |
       |    - 2.4 GHz 802.11 b/g/n Wi-Fi             |
       |    - Bluetooth Low Energy (NimBLE)          |
       |                                             |
       |             NODE B: NETWORK GATEWAY         |
       |                   (ESP32)                   |
       +---------------------------------------------+
                               |
                               | MQTTS / TLS 1.2 Mutual Auth
                               v
               +-------------------------------+
               |          AWS IOT CORE         |
               | (us-east-1 / ap-southeast-1)  |
               +-------------------------------+
```

---

## 2. Embedded C/C++ Foundations: Why `.ino`, `.cpp`, and `.h`?

Enterprise embedded systems enforce modular software engineering. Understanding the distinct roles of file extensions is fundamental:

### 1. Header Files (`.h`) — The Public Architectural Contract
* **Role**: Header files define the **interface** without providing executable code. They expose declarations: function prototypes, structure definitions, enumerations, type definitions, and global variable promises (`extern`).
* **Header Guards (`#ifndef`, `#define`, `#endif`)**:
  When multiple `.cpp` files include the same `.h` file, the C preprocessor would duplicate the declarations, violating the **One Definition Rule (ODR)** and causing fatal compiler errors (`redefinition of '...'`).
  Header guards guarantee that the compiler's preprocessor processes the header contents exactly once:
  ```cpp
  #ifndef DISPLAYMANAGER_H
  #define DISPLAYMANAGER_H
  // Declarations...
  #endif // DISPLAYMANAGER_H
  ```
* **The `extern` Keyword**:
  When a global resource (like `MultiHX711 multiScale;` or `SemaphoreHandle_t stateMutex;`) must be accessed across multiple files, allocating it in a header would allocate duplicate memory in every compilation unit. The header declares `extern MultiHX711 multiScale;` (a promise that storage exists elsewhere), while exactly **one** `.cpp` file defines the actual instance `MultiHX711 multiScale;`.

### 2. Source Files (`.cpp`) — The Compilation / Translation Units
* **Role**: Source files contain the **executable implementation** of functions, memory allocations, private static variables, and algorithmic logic.
* **Independent Compilation**:
  Each `.cpp` file is transformed by the compiler (`xtensa-esp32-elf-g++`) into an independent object file (`.o`).
  If a developer edits a screen layout in `DisplayManager.cpp`, **only** `DisplayManager.cpp` is recompiled. The linker (`ld`) merges the precompiled object files. This drastically slashes build times from minutes to seconds.
* **Namespace & Encapsulation**:
  Functions declared `static` inside a `.cpp` file are scoped strictly to that translation unit, hiding internal helper routines from external pollution.

### 3. Arduino Sketch Files (`.ino`) — The System Entry Point
* **Role**: The `.ino` file serves as the minimal **bootstrap orchestrator**.
* **Arduino Abstraction Layer**:
  The Arduino IDE preprocessor concatenates all `.ino` files, generates forward function prototypes automatically, and inserts `#include <Arduino.h>`.
* **Enterprise Best Practice**:
  In large-scale firmware, `.ino` files are kept under 100 lines. Their sole responsibility is to instantiate FreeRTOS primitives (mutexes, queues), mount storage (SPIFFS, EEPROM), pin tasks to CPU cores in `setup()`, and yield in `loop()`. All actual business logic is relegated to robust, testable `.cpp` modules.

---

### Summary: Monolith vs. Modular Multi-File Architecture

| Metric | Monolithic Single File (e.g., 5000 lines) | Modular Architecture (KitchenOS 19 Files) |
|---|---|---|
| **Compilation Speed** | Full rebuild on any single character change | Incremental compilation; only modified files recompile |
| **Thread Safety** | High risk of shared-state race conditions | Mutexes & FreeRTOS queues isolate thread domains |
| **Testability** | Hard to isolate; everything depends on everything | Modules (e.g. `MultiHX711`, `BuzzerManager`) test independently |
| **Maintainability** | Giant scrolling nightmare; merge conflict hotspot | Clear separation: UI, Sensor, Comms, Storage, Network |
| **Memory Isolation** | Global variables proliferate in the BSS segment | Encapsulated static scopes minimize accidental stack leaks |

---

## 3. How the Scales Get Data: Physical Principles & DSP Algorithms

```
+--------------------------------------------------------------------------------------------------+
|                             LOAD CELL SIGNAL ACQUISITION CHAIN                                   |
+--------------------------------------------------------------------------------------------------+

   [PHYSICAL FORCE]            [ANALOG DOMAIN]               [DIGITAL CONVERSION]
   Mechanical Strain      Differential Micro-Volts       24-Bit Two's Complement
 +-------------------+     +---------------------+     +--------------------------+
 |   Foil Gauges     | --> |  Wheatstone Bridge  | --> |   HX711 24-Bit ADC       |
 | Piezoresistive dR |     |   (mV/V Excitation) |     | PGA Gain 128x (Ch A)     |
 +-------------------+     +---------------------+     +--------------------------+
                                                                     |
                                                       Synchronized Bit-Banged Bus
                                                        (Shared Clock, 6 Data Lines)
                                                                     v
 [APPLICATION DOMAIN]      [STABILITY & FSM]           [DIGITAL SIGNAL PROCESSING]
 Net Consumption Event    Container Lift State        5-Point Median Filter
 +-------------------+     +---------------------+     +--------------------------+
 | Delta Calculation | <-- | 8-Sample Window FSM | <-- | Sliding Window Median    |
 | Refill vs Consume |     | 600ms/1200ms Debounce|     | Rejects RF Bursts & EMI  |
 +-------------------+     +---------------------+     +--------------------------+
```

### 1. Physical Principle: The Piezoresistive Strain Gauge
A load cell consists of an aluminum alloy cantilever spring element instrumented with four thin metallic foil strain gauges.
* When downward mass is placed on the scale, the metal element bends elastically.
* The upper gauges undergo mechanical **tension** (elongation $\implies$ electrical resistance increases $+\Delta R$).
* The lower gauges undergo mechanical **compression** (shortening $\implies$ electrical resistance decreases $-\Delta R$).
* The gauge factor equation governs this relationship:
  $$\frac{\Delta R}{R} = K \cdot \epsilon$$
  where $K \approx 2.0$ is the gauge sensitivity factor, and $\epsilon = \Delta L / L$ is mechanical strain.

### 2. Full Wheatstone Bridge Differential Circuit
The four gauges are arranged in a closed diamond bridge configuration excited by a stable DC voltage $V_E$ ($3.3\text{V}$):
$$V_{out} = V_E \cdot \left(\frac{R_3}{R_3 + R_4} - \frac{R_2}{R_1 + R_2}\right)$$
* When balanced (no load), $V_{out} = 0\text{V}$.
* Under mechanical strain, the bridge becomes unbalanced, generating a differential voltage $\Delta V$ proportional to load.
* Typical sensitivity is $1.0\text{mV/V}$ to $2.0\text{mV/V}$. At 3.3V excitation, the full-scale differential output is merely $3.3\text{mV}$ to $6.6\text{mV}$.

### 3. The HX711 24-Bit ADC Signal Chain
Because the signal is measured in micro-volts ($\mu\text{V}$), an ordinary microcontroller 10-bit or 12-bit ADC is entirely inadequate.
* **Programmable Gain Amplifier (PGA)**: The HX711 amplifies the differential voltage by a factor of **128** on Channel A, mapping $\pm 20\text{mV}$ full-scale to the internal converter.
* **24-Bit Delta-Sigma Converter**: Generates $2^{24} = 16,777,216$ quantization steps. Sub-gram resolution down to $0.05\text{g}$ is achieved.

### 4. Synchronized Bit-Banging Multi-Scale Bus (`MultiHX711.cpp`)
Standard open-source Arduino HX711 libraries read sensors sequentially. With 6 load cells, sequential reads would consume:
$$6 \times 100\text{ms} = 600\text{ms}$$
This would freeze the microcontroller and starve the real-time UI.

KitchenOS solves this through **parallel synchronized bit-banging**:
1. All 6 HX711 chips share a single clock pin (`LOADCELL_SCK_PIN = 32`).
2. Each scale has an individual data pin (`DT1`..`DT6`).
3. When the shared clock line pulses HIGH, all 6 ADCs shift out their most significant bit (MSB) simultaneously.
4. The ESP32 reads all 6 GPIO inputs in parallel within a single loop of 24 clock pulses.
5. A 25th clock pulse is driven to latch Channel A / Gain 128 for the subsequent conversion.
6. **Result**: All 6 scales are read in parallel in under $100\text{ms}$ (a 600% throughput enhancement).

### 5. The 5-Stage Digital Signal Processing (DSP) Pipeline

```
Raw ADC Count -> [1. 5-Point Median Filter] -> [2. Zero & Calibration Math]
              -> [3. 8-Sample Stability Window] -> [4. 4-State FSM]
              -> [5. Debounced Delta & Consumption Classifier]
```

#### Stage 1: 5-Point Sliding Window Median Filter
* Implemented in `SensorManager.cpp`:
  ```cpp
  static float rawBuffer[NUM_SCALES][5];
  // Sorts buffer of 5 samples and selects the middle element (index 2)
  ```
* **Why Median over Average?** A linear moving average pollutes the baseline when an impulse spike occurs (such as an RF power burst from the Wi-Fi chip or an accidental tap). A median filter mathematically discards extreme outliers, providing pristine stability without introducing phase lag.

#### Stage 2: Calibration and Tare Conversion
* **Tare Offset**: The resting zero-point raw ADC value:
  $$\text{Offset} = \text{Raw}_{\text{empty}}$$
* **Calibration Factor**: Count delta per gram of known mass:
  $$\text{Calibration Factor} = \frac{\text{Raw}_{\text{known}} - \text{Offset}}{\text{Mass}_{\text{known}}}$$
* **Weight Calculation**:
  $$\text{Weight (g)} = \frac{\text{Raw ADC Value} - \text{Offset}}{\text{Calibration Factor}}$$

#### Stage 3: 8-Sample Stability Detection Window
* Samples are recorded every 100ms into an 8-sample rolling history ($800\text{ms}$ duration).
* The spread across the window is evaluated:
  $$\text{Spread} = \max(\text{window}) - \min(\text{window})$$
* If $\text{Spread} \le 1.5\text{g}$ (`STABILITY_THRESHOLD`), the scale is flagged as `scaleIsStable = true`.

#### Stage 4: 4-State Finite State Machine (FSM)
Each scale channel operates an independent state machine:
```
+-------------+      Weight drops < 5.0g (Debounced 600ms)      +---------------+
| STATE_IDLE  | ----------------------------------------------> | STATE_REMOVED |
+-------------+                                                 +---------------+
       ^                                                                |
       | Weight returns & settles (Debounced 1200ms)                    | Container returns
       +----------------------------------------------------------------+
                                       |
                                       v
                               +----------------+
                               | STATE_UNSTABLE |
                               +----------------+
                                       |
                                       v
                              +--------------------+
                              | STATE_WAIT_STABLE  |
                              +--------------------+
```

1. **`STATE_IDLE`**: Container rests steadily on the platform. Current weight matches baseline.
2. **`STATE_REMOVED`**: When the container is lifted off to pour an ingredient, the weight drops below `MIN_WEIGHT_THRESHOLD` ($5.0\text{g}$).
   * Debounced for `REMOVAL_DEBOUNCE_TIME = 600ms`.
   * **Crucial Edge Rule**: The firmware does NOT trigger a consumption event when weight drops to zero! It marks the container as lifted and holds the pre-lift baseline weight in memory.
3. **`STATE_UNSTABLE`**: The container is placed back onto the platform. Mechanical impact, liquid movement, and spring oscillation cause weight to fluctuate.
4. **`STATE_WAIT_STABLE`**: The system waits for `DEBOUNCE_TIME = 1200ms` for load cell hysteresis to dissipate.

#### Stage 5: Net Consumption vs Refill Delta Classifier
Once the weight stabilizes for 1200ms following container return:
$$\Delta = \text{preLiftWeight} - \text{currentStableWeight}$$
* **Consumption Event**: If $\Delta \ge 1.0\text{g}$ (`minConsumptionDelta`), an event of type `"consumption"` is published with `amount = delta`.
* **Refill Event**: If $\Delta \le -2.0\text{g}$ (`minRefillDelta`), an event of type `"refill"` is published with `amount = |delta|`.
* **Zero Deadband Filter**: If $|W| \le 2.0\text{g}$ (`ZERO_DEADBAND`), the reading is forced to $0.0\text{g}$ to prevent thermal drift creep around zero.
* **Anomaly Guard**: If $|\Delta| > 2000.0\text{g}$ (`MAX_REASONABLE_DELTA`), the event is rejected as a container swap or external physical disturbance.

---

## 4. File-by-File Technical Deep Dive

### Node A: `KitchenOS_NodeA_UI` (UI & Sensor Subsystem)

| File | Lines | FreeRTOS Task / Context | Primary Responsibilities |
|---|---|---|---|
| `KitchenOS_NodeA_UI.ino` | 101 | Boot / `setup()` | Instantiates FreeRTOS mutexes (`stateMutex`, `displayMutex`, `commsMutex`) and queues (`eventQueue`, `displayQueue`, `consumptionQueue`). Mounts EEPROM/SPIFFS, pins `TaskCommsA` (Core 0), `TaskSensor` (Core 1), and `TaskDisplay` (Core 1). Initializes TFT and triggers boot sync. |
| `Config.h` & `Config.cpp` | ~70 | Shared Header / Globals | Defines GPIO pin map (TFT SPI, Multi-HX711 DT/SCK, Serial2 UART). Defines EEPROM address offsets, DSP thresholds (`STABILITY_THRESHOLD = 1.5f`, `ZERO_DEADBAND = 2.0f`, `DEBOUNCE_TIME = 1200ms`). |
| `State.h` & `State.cpp` | ~150 | Thread Synchronization | Declares system state variables, multi-scale weight arrays (`currentWeight`, `lastStableWeight`, `tareOffset`), calibration parameters, and thread-safe data structures (`UpdateMessage`, `ConsumptionEvent`, `UiCommand`). |
| `DisplayManager.h` & `DisplayManager.cpp` | 1314 | `TaskDisplay` (Core 1, Stack 6144B) | The complete graphics rendering engine. Drives the ILI9341 SPI TFT (320x240 landscape) using Adafruit GFX and FreeSans fonts. Implements all 13 screens, sub-rect partial redraws, color card palettes, and sleep/wake dimming. |
| `MultiHX711.h` & `MultiHX711.cpp` | ~160 | `TaskSensor` (Core 1) | Synchronized bit-banged multi-channel 24-bit ADC driver. Reads up to 6 load cells simultaneously on a single shared clock line (`SCK 32`). Manages hardware tare offsets and counts-per-gram calibration factors. |
| `SensorManager.h` & `SensorManager.cpp` | 310 | `TaskSensor` (Core 1, Stack 4096B) | Executes at a strict 10Hz sampling cadence. Runs the 5-point median filter, 8-sample stability sliding window, container removal debounce (600ms), and return debounce (1200ms). Dispatches `UpdateMessage` frames to `eventQueue`. |
| `CommsManager.h` & `CommsManager.cpp` | 789 | `TaskCommsA` (Core 0, Stack 4096B) | Full-duplex Serial2 UART interface (115200 baud) connecting to Node B. Parses JSON commands from Node B (`set_id`, `state_sync`, `tare`, `calib_start`, `calib_confirm`, `update_dashboard`, `alert`) and serializes sensor events. |
| `StorageManager.h` & `StorageManager.cpp` | ~180 | Utility / Synchronous | Manages persistent NVS EEPROM (512 bytes) and SPIFFS. Stores active scale counts (1..6), calibration factors, tare offsets, and custom container material names with layout versioning checks. |
| `padmi_logo.h` | Header | PROGMEM Data (154KB) | 16-bit RGB565 raw uncompressed bitmap array for the high-resolution boot splash screen. |

---

### Node B: `KitchenOS_NodeB_Net` (Network & Gateway Subsystem)

| File | Lines | FreeRTOS Task / Context | Primary Responsibilities |
|---|---|---|---|
| `KitchenOS_NodeB_Net.ino` | 58 | Boot / `setup()` & `loop()` | Computes hardware MAC-derived unique identifier (`KitchenOS-<MAC>`). Mounts storage, sets up Serial2 UART, pins `TaskNetwork` (Core 0), `TaskCommsB` (Core 0), and `TaskButton` (Core 1). Drives non-blocking buzzer updates in `loop()`. |
| `Config.h` & `Config.cpp` | ~90 | Shared Header / Globals | Defines AWS IoT endpoints, MQTT topic templates (`cmd`, `data`), pin allocations (PIR GPIO 33, Button GPIO 27, Buzzer GPIO 12), AWS Root CA certificates, and fleet provisioning templates. |
| `State.h` & `State.cpp` | ~50 | Thread Synchronization | Declares gateway state variables, Wi-Fi status flags, MQTT connection states, and thread synchronization primitives. |
| `NetworkManager.h` & `NetworkManager.cpp` | ~380 | `TaskNetwork` (Core 0, Stack 8192B) | Complete Wi-Fi and cloud lifecycle manager. Executes non-blocking Wi-Fi auto-reconnect, NTP time synchronization, and manages the `WiFiClientSecure` TLS 1.2 connection to AWS IoT Core MQTT. Handles subscriptions, publishes, and keep-alives. |
| `CommsManager.h` & `CommsManager.cpp` | 147 | `TaskCommsB` (Core 0, Stack 4096B) | Serial2 UART bridge to Node A. Synchronizes `DEVICE_ID` on boot. Forwards sensor updates from Node A into AWS IoT publish queues, and translates incoming cloud MQTT commands into UART messages for Node A. |
| `BleProvisioning.h` & `BleProvisioning.cpp` | ~250 | BLE Callback / Task | NimBLE GATT server. Advertises a secure Bluetooth provisioning service allowing the KitchenOS Flutter mobile app to scan, pair, and configure Wi-Fi credentials over BLE. |
| `FleetProvisioning.h` & `FleetProvisioning.cpp` | ~110 | Provisioning Flow | Implements AWS IoT Fleet Provisioning using claim certificates to automatically obtain permanent, unique X.509 device certificates and private keys on first factory boot. |
| `ButtonManager.h` & `ButtonManager.cpp` | ~160 | `TaskButton` (Core 1, Stack 2048B) | Debounced hardware button scanner on GPIO 27. Detects short presses (pairing mode trigger) and sustained long presses (>5s for factory reset / Wi-Fi clear). |
| `BuzzerManager.h` & `BuzzerManager.cpp` | ~120 | Non-blocking Timer / `loop()` | Hardware LEDC PWM audio generator on GPIO 12. Implements a non-blocking frequency and duration sequencer for curated system feedback tones: `TONE_LONG_ALERT`, `TONE_CONFIRM`, and `TONE_FACTORY_RESET`. |
| `StorageManager.h` & `StorageManager.cpp` | ~180 | Utility / Synchronous | EEPROM and SPIFFS persistent storage for Node B. Stores Wi-Fi SSID/password credentials, device certificates, and operational flags. |

---

## 5. End-to-End Operational Lifecycle Flows

### Flow 1: Power-On Boot & Inter-Node Handshake
1. **Node B Power-On**: Reads ESP32 eFuse hardware MAC address, generates unique ID `KitchenOS-<MAC>`, starts Serial2 UART, mounts SPIFFS, and initializes PWM buzzer.
2. **Node A Power-On**: Mounts EEPROM, sets UI state to `UI_BOOT_LOADING`, starts Serial2 UART, displays the full-screen splash logo for 2000ms, and sends a `{"type":"request_sync"}` frame over UART.
3. **Identity Sync**: Node B receives the request and transmits `{"cmd":"set_id","id":"KitchenOS-<MAC>"}`. Node A latches the ID into `DEVICE_ID`.
4. **Boot Sync Frame**: Node A samples load cells. If a container is already present and tared, Node A sends an `event: "boot_sync"` message to Node B. Node B forwards this to AWS IoT Core topic `kitchenos/<DEVICE_ID>/data`. This establishes the baseline in DynamoDB without triggering false consumption or activity log entries.
5. **Dashboard Transition**: Once sync completes (or after a 6000ms failsafe timeout), Node A transitions to the Multi-Scale Grid Dashboard.

---

### Flow 2: Physical Container Lift vs. Net Consumption
```
[User lifts container off scale platform]
       |
       v
1. Load cell drops below 5.0g (Debounced 600ms)
2. Node A SensorManager detects drop:
   - Sets currentState[sIdx] = STATE_REMOVED
   - Retains preLiftWeight in memory
   - Does NOT trigger consumption event!
       |
[User dispenses 35g of material into cooking pot]
       |
       v
[User returns container to scale platform]
       |
       v
3. Load cell reading rises back above 5.0g
4. Node A enters STATE_UNSTABLE and starts 1200ms settling timer
5. When spread <= 1.5g across 8 samples and 1200ms expires:
   - Calculates delta = preLiftWeight - currentStableWeight = 35.0g
   - Validates delta >= 1.0g (minConsumptionDelta)
   - Dispatches UpdateMessage to eventQueue:
     {
       "sensorIndex": 0,
       "weight": 225.0,
       "preLiftWeight": 260.0,
       "delta": 35.0,
       "event": "lift_cycle",
       "action": "consumption"
     }
6. Node A TaskCommsA serializes to UART2 -> Node B TaskCommsB -> AWS IoT Core MQTT.
7. Node A switches display to Preview Screen showing "35.0g consumed", then returns to Grid.
```

---

### Flow 3: Tare & Cloud Calibration Workflow
* **Tare Command**:
  1. Triggered via AWS IoT MQTT shadow/command topic `kitchenos/<DEVICE_ID>/cmd` or Mobile App.
  2. Node B routes `{"cmd":"tare","sensorIndex":0}` to Node A.
  3. Node A captures the current raw reading, stores it into `tareOffset[0]`, saves to EEPROM, and displays the `drawTareComplete()` confirmation card.
* **Calibration Flow (`calib_start` & `calib_confirm`)**:
  1. Cloud/App sends `{"cmd":"calib_start","sensorIndex":0}`. Node A pauses normal sensor tracking and shows `drawCalibratingScreen()`.
  2. The empty platform zero-point is captured.
  3. User places a certified test weight (e.g. 500.0g) on the scale and presses confirm.
  4. Cloud/App sends `{"cmd":"calib_confirm","sensorIndex":0,"knownGrams":500.0}`.
  5. Node A captures the new raw reading and computes:
     $$\text{calibration\_factors}[0] = \frac{\text{raw} - \text{tareOffset}[0]}{500.0}$$
  6. The factor is saved to EEPROM, status is published to MQTT, and `drawCalibrationDoneScreen()` is rendered.

---

### Flow 4: AM312 PIR Motion & Power Saving (Display Sleep/Wake)
1. **Presence Sensing**: The AM312 PIR sensor on Node B (GPIO 33) detects infrared radiation changes from human body movement.
2. **Occupancy State Machine**:
   * On motion detection: Immediately publishes `occupied: true` ("User Entered") to MQTT, and notifies Node A over UART.
   * Node A resets `lastActivityTime = millis()`. If the display was sleeping, it powers ON and forces a redraw.
   * Debounce: If no motion is detected for 60 consecutive seconds (1-minute inactivity debounce), Node B publishes `occupied: false` ("User Left") to MQTT.
3. **Display Sleep Timeout**: If no physical weight changes or motion occur for 5 minutes, Node A turns OFF the display backlight / clears the screen to prevent TFT image retention and conserve energy.

---

### Flow 5: Passive Buzzer PWM Frequency Sequencer
The passive piezoelectric buzzer on Node B (GPIO 12) uses the ESP32 hardware LEDC PWM peripheral (8-bit resolution, Timer 0). It supports 3 curated tone patterns:
1. **`TONE_LONG_ALERT` (ID 1)**: 2800 Hz continuous tone for 5.0 seconds. Triggered when weekly consumption limits are exceeded or critical inventory thresholds are breached.
2. **`TONE_CONFIRM` (ID 2)**: Rising pitch triplet: 1500 Hz (100ms) $\rightarrow$ 2000 Hz (100ms) $\rightarrow$ 2600 Hz (150ms). Triggered on successful Wi-Fi connection and pairing confirmation.
3. **`TONE_FACTORY_RESET` (ID 3)**: Three rapid 1800 Hz blips (50ms on / 50ms off) followed by a high 2800 Hz confirmation tone. Triggered on system reset.

All tone playback is **completely non-blocking**, executed inside `buzzerUpdate()` using timestamp comparisons without `delay()`.

---

## 6. Complete Display Screens Catalog (ILI9341 SPI TFT 320x240)

The display runs at a physical resolution of **320 x 240 pixels in Landscape orientation** (Rotation 1). The interface utilizes an ergonomic 3-zone visual layout:
* **Header Zone**: $(X: 0..319, Y: 0..40)$, Height: 40px. Displays screen title, dynamic Wi-Fi signal icon, and system clock.
* **Content Zone**: $(X: 0..319, Y: 42..218)$, Height: 176px. Houses multi-container cards, detail metrics, or prompt dialogs.
* **Footer Zone**: $(X: 0..319, Y: 220..239)$, Height: 20px. Displays device connection state, active scale count, or navigation hints.

---

### Screen Inventory

```
+--------------------------------------------------------------------------------------------------+
| Screen 1: Full-Screen Logo (`drawLogoFullScreen`)                                                |
| Trigger: Hardware power-on / boot initialization.                                                |
| Visuals: Renders the 16-bit RGB565 'padmi_logo' bitmap centered on a pure black background.     |
+--------------------------------------------------------------------------------------------------+
| Screen 2: Boot Loading (`drawBootLoadingScreen`)                                                 |
| Trigger: Immediately following logo display while Node A awaits identity handshake.              |
| Visuals: Dark blue theme, animated progress bar (0..100%), status text ("Starting KitchenOS..."). |
+--------------------------------------------------------------------------------------------------+
| Screen 3: Pairing Mode (`drawPairingMode`)                                                       |
| Trigger: Short press of physical config button or pairing command from mobile app.               |
| Visuals: Deep Navy header ("PAIRING MODE"), flashing Bluetooth icon, device pairing code.        |
+--------------------------------------------------------------------------------------------------+
| Screen 4: Pairing Confirmation (`drawPairingConfirm`)                                           |
| Trigger: Successful pairing & material assignment from mobile application.                       |
| Visuals: Emerald green header ("PAIRED SUCCESSFULLY"), summary list of mapped container names.   |
+--------------------------------------------------------------------------------------------------+
| Screen 5: Multi-Container Dashboard Grid (`drawDashboardGrid`)                                   |
| Trigger: Default operating home screen.                                                          |
| Visuals: 6 distinct rounded container cards organized in a 3x2 grid. Each card displays:        |
|          - Custom Material Name (e.g., "Turmeric", "Basmati Rice")                               |
|          - Real-time live weight with 0.1g resolution                                            |
|          - Dynamic slot accent colors (Blue, Red, Amber, Green, Magenta, Orange)                 |
|          - Sub-rect partial redraws ensure 0% screen flicker during live weight updates          |
+--------------------------------------------------------------------------------------------------+
| Screen 6: Single-Container Detail / Preview (`drawMainDashboard`)                               |
| Trigger: Individual container lift, return, or focus selection.                                 |
| Visuals: High-emphasis single card: Large 24pt bold weight readout, material title,              |
|          recent consumption delta badge ("-35.0g consumed"), date/time timestamp.                |
+--------------------------------------------------------------------------------------------------+
| Screen 7: Tare Prompt (`drawTarePrompt`)                                                         |
| Trigger: Tare zeroing request initiated for specific container slot.                             |
| Visuals: Amber dialog prompt: "Place empty container on Scale N and wait for zeroing...".        |
+--------------------------------------------------------------------------------------------------+
| Screen 8: Tare Complete Confirmation (`drawTareComplete`)                                        |
| Trigger: Zero-offset successfully captured and written to EEPROM.                                |
| Visuals: Bright green success banner, zeroed checkmark icon, "Scale Zeroed: 0.0g".                |
+--------------------------------------------------------------------------------------------------+
| Screen 9: Calibration in Progress (`drawCalibratingScreen`)                                      |
| Trigger: Start of two-point scale calibration (`calib_start`).                                   |
| Visuals: Warning amber border: "CALIBRATION MODE - Place known calibration mass on platform".     |
+--------------------------------------------------------------------------------------------------+
| Screen 10: Calibration Complete (`drawCalibrationDoneScreen`)                                    |
| Trigger: Successful capture of calibration factor (`calib_confirm`).                             |
| Visuals: Green success modal displaying computed counts-per-gram calibration factor.              |
+--------------------------------------------------------------------------------------------------+
| Screen 11: Inventory & Limit Alert (`drawInventoryAlert`)                                        |
| Trigger: Cloud brain detects consumption exceeding configured daily/weekly thresholds.           |
| Visuals: Red alert header, pulsing warning icon, "WEEKLY LIMIT EXCEEDED", material details.      |
+--------------------------------------------------------------------------------------------------+
| Screen 12: Wi-Fi Connected Notification (`drawWifiConnectedScreen`)                              |
| Trigger: Node B successfully establishes connection to home Wi-Fi access point.                  |
| Visuals: Cyan notification banner, SSID network name, IP address assignment.                      |
+--------------------------------------------------------------------------------------------------+
| Screen 13: Power-Saving Display Sleep                                                            |
| Trigger: 5 minutes of inactivity (no PIR motion, no scale weight changes).                       |
| Visuals: Backlight disabled / TFT commanded to sleep mode. Wakes in <50ms upon PIR detection.    |
+--------------------------------------------------------------------------------------------------+
```

---

## 7. Sources & External Open-Source Dependencies

The KitchenOS firmware is built upon industry-proven open-source libraries:

1. **`Adafruit_GFX` & `Adafruit_ILI9341`** (Adafruit Industries):
   * Provides the core 2D graphics primitives (lines, circles, rounded rectangles) and hardware-accelerated SPI communication for the ILI9341 LCD driver chip.
2. **`ArduinoJson` (v6.x by Benoît Blanchon)**:
   * High-performance, zero-allocation JSON parser and serializer utilized across both microcontrollers for inter-node UART framing and AWS IoT MQTT messages.
3. **`PubSubClient` (Nick O'Leary)**:
   * Lightweight, robust MQTT client implementation supporting publish/subscribe QoS 0/1 interactions over TLS sockets.
4. **`WiFiClientSecure` (Espressif ESP32 Arduino Core)**:
   * Implements mbedTLS hardware-accelerated TLS 1.2 client encryption for secure X.509 certificate authentication with AWS IoT Core.
5. **`NimBLE-Arduino` (h2zero)**:
   * Ultra-low-memory Bluetooth Low Energy stack for ESP32. Consumes 50% less RAM and flash than the legacy Bluedroid stack, enabling smooth BLE provisioning on Node B.
6. **`FreeRTOS` (Amazon Web Services / Espressif)**:
   * Preemptive real-time operating system managing prioritized multi-threading, CPU core pinning, mutexes, and queues across both ESP32 cores.
