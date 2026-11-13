# Architecture Plan: Edge-to-Cloud Responsibility Migration

## Goal Description
Following the successful migration of **Consumption Delta & Threshold Classification** to AWS Lambda in Singapore (`ap-southeast-1`), the user asks:
**"Recheck Node A and Node B firmware: what else can we move to the cloud?"**

This plan delivers a comprehensive architectural review of:
- **Node A (UI & Sensor Edge)**: `firmware/main_ble/Nodes/KitchenOS_NodeA_UI/`
- **Node B (Network, Comms & Peripherals)**: `firmware/main_ble/Nodes/KitchenOS_NodeB_Net/`

It outlines a roadmap to transition KitchenOS from a **thick, flash-heavy edge** to a **stateless, cloud-driven thin edge with a Cloud Digital Twin**.

---

## 🏛️ Comprehensive Edge vs. Cloud Migration Matrix

| System Component | Current Edge State (Node A / Node B) | Proposed Cloud-Driven State | Migration Feasibility | Benefits & Impact |
|---|---|---|---|---|
| **1. Configuration & Label Persistence** | Node A & Node B both write JSON arrays to SPIFFS flash (`/config.json`) on every config update or pair confirm. | **Cloud Digital Twin (DynamoDB)**: DynamoDB is the SSoT. Cloud pushes config to RAM on boot/reconnect. Edge stores in RAM only. | 🟢 **100% Recommended** | Eliminates SPIFFS filesystem corruption, flash wear, and dual-node UART sync bugs. Board replacement is instant. |
| **2. Consumption History & Dashboard State** | Node A saves `lastConsumedWeights`, `lastDay`, and `lastTime` to SPIFFS flash memory. | **100% Cloud-Generated**: Cloud already tracks timestamps in IST and sends formatted strings (`"lastConsumedDay": "Thu"`, `"lastConsumedTime": "14:32"`). | 🟢 **100% Recommended** | Zero flash writes on scooping. Edge just renders what the cloud payload specifies. |
| **3. Calibration Math & Factor Storage** | Node A calculates factor (`delta / knownMass`), checks mass validity, and saves factors to EEPROM. | **Cloud-Assisted Calibration**: Edge reports raw ADC zero and test-mass counts. Cloud validates, fits curve, logs to DynamoDB, and sends factor back. | 🟢 **Highly Recommended** | Advanced multi-point curve fitting, bad load cell detection, cloud drift diagnosis, and fleet calibration history. |
| **4. Sequence Numbers & EEPROM Wear** | Node A writes `seqCounter` to EEPROM on every single event (`nextSeq()`). | **Cloud Message Deduplication**: AWS IoT Core and DynamoDB deduplicate by MQTT message timestamp and sequence in RAM. | 🟢 **100% Recommended** | Eliminates constant EEPROM block erase cycles. |
| **5. Nutrition & Health Budget Intelligence** | Edge firmware checks static `weeklyLimit` and triggers alert. | **Cloud Nutrition Brain**: AWS Lambda (`nutrition.js` + `analytics.js`) computes Sodium/Sugar DRI%, warns about chronic intake. | 🟢 **100% Recommended** | Rich health insights (USDA database) without firmware bloat. |
| **6. PIR Occupancy Timeout Configuration** | Hardcoded 60s timeout in C++ code (`KITCHEN_EMPTY_TIMEOUT_MS = 60000`). | **Cloud-Configurable Vacancy Window**: Edge keeps local PIR for zero-latency screen wake, but timeout is cloud-adjustable. | 🟡 **Optional / Easy** | Chef can customize screen timeout (30s to 5 mins) from the Mobile App without flashing. |
| **7. HX711 Sampling, Filtering & Display** | 24-bit bit-shifting, 5-point median filter, ILI9341 SPI rendering. | **MUST Stay on Edge**: Requires microsecond GPIO clock pulses and sub-50ms local feedback. | 🔴 **Must Stay on Edge** | Network roundtrips cannot replace real-time display and ADC clocking. |

---

## 🔄 Proposed Cloud-Driven Architecture Flow

```mermaid
sequenceDiagram
    autonumber
    actor Chef as Chef / User
    participant NodeA as Node A (TFT UI + HX711)
    participant NodeB as Node B (Wi-Fi + MQTT + Buzzer)
    participant Cloud as AWS Lambda (Singapore ap-southeast-1)
    participant DDB as Amazon DynamoDB (SSoT)

    Note over NodeA,NodeB: 1. Boot / Reconnect Phase (Stateless Edge)
    NodeB->>Cloud: MQTT: Device Connected (Presence)
    Cloud->>DDB: Read Device Shadow & Configuration (Labels, Limits, Factors)
    Cloud->>NodeB: MQTT: { action: "config_sync", labels: [...], tareOffsets: [...] }
    NodeB->>NodeA: UART: Sync volatile RAM (Zero SPIFFS / EEPROM writes)
    NodeA->>NodeA: Render Dashboard Grid from RAM

    Note over Chef,Cloud: 2. Scooping & Consumption Phase
    Chef->>NodeA: Lifts Salt container (Weight: 250g -> 0g)
    NodeA->>NodeA: STATE_REMOVED (Zero MQTT sent)
    Chef->>Chef: Scoops salt into cooking pot
    Chef->>NodeA: Returns container (Weight: 235g)
    NodeA->>NodeA: 5-Point Median Filter -> Stable for 1.2s
    NodeA->>NodeB: UART: { weight: 235.0, sensorIndex: 0 }
    NodeB->>Cloud: MQTT: kitchen/{id}/data { weight: 235.0, sensorIndex: 0 }
    
    Note over Cloud: Cloud Brain Takes Over:
    Cloud->>DDB: Read previous weight (250g)
    Cloud->>Cloud: Delta = 15g (>= 2.5g threshold)
    Cloud->>Cloud: Check Nutrition & Weekly Sodium Limit
    Cloud->>DDB: Update Inventory & Activity Log
    Cloud->>NodeB: MQTT: update_dashboard + alert { excess: 12g, toneId: 1 }
    NodeB->>NodeA: UART: update_dashboard
    NodeB->>NodeB: Play Buzzer Tone 1 (TONE_LONG_ALERT)
    NodeA->>NodeA: Display Splash: "Used 15g Salt" & Red Alert Banner
```

---

## User Review Required

> [!IMPORTANT]
> **SPIFFS & EEPROM Elimination on Edge:**
> Currently, Node A and Node B write to SPIFFS flash on every boot, pair, and label update. 
> Moving this to a **Stateless Edge** means:
> 1. If Wi-Fi is offline at initial boot, the device uses the last RAM state or displays an "Offline - Connect Wi-Fi" prompt.
> 2. Once connected, all material names, capacities, weekly limits, and calibration factors are populated directly from AWS Cloud into RAM.
> **Question for User:** Do you want to eliminate SPIFFS JSON writes completely from both Node A and Node B to prevent flash wear and filesystem corruption?

> [!TIP]
> **Cloud-Assisted Calibration:**
> With cloud calibration, the mobile app or admin portal commands:
> `calib_zero` -> Edge reports raw counts -> `calib_mass` -> Edge reports raw counts -> Cloud calculates the factor and updates DynamoDB.
> The edge never needs to calculate or store calibration factors in EEPROM.

---

## Detailed Migration Breakdown by Component

### Component 1: Node A UI Firmware (`firmware/main_ble/Nodes/KitchenOS_NodeA_UI/`)

#### 1. [MODIFY] `StorageManager.cpp` & `StorageManager.h`
- **Eliminate SPIFFS `/config.json`**:
  - Remove `saveConfigToSPIFFS()` and `loadConfigFromSPIFFS()`.
  - Material names, active scale counts, and last consumed weights remain in volatile RAM arrays (`materialNames[6][32]`, `activeScaleCount`).
- **Eliminate EEPROM Sequence Counter Wear**:
  - Remove `seqCounter` write to EEPROM on every `nextSeq()`. The sequence counter runs in RAM and resets safely on boot (Cloud deduplicates by MQTT timestamp).

#### 2. [MODIFY] `CommsManager.cpp`
- **Accept Cloud Config Directly into RAM**:
  - On `action == "config_sync"` or `"pair_confirm"`, copy labels, capacities, and limits directly to RAM without triggering `saveConfigToSPIFFS()` or `saveStateToEEPROM()`.
- **Stateless Dashboard Updates**:
  - When receiving `action == "update_dashboard"`, directly update display variables without flash serialization.

---

### Component 2: Node B Network Firmware (`firmware/main_ble/Nodes/KitchenOS_NodeB_Net/`)

#### 1. [MODIFY] `StorageManager.cpp` & `StorageManager.h`
- **Remove Redundant SPIFFS Config**:
  - Node B does not have a display; it was only duplicating Node A's `/config.json`.
  - Remove SPIFFS storage on Node B completely.
  - Node B only retains NVS Preferences for Wi-Fi credentials (`ssid`, `pass`) and AWS IoT permanent certificates.

#### 2. [MODIFY] `NetworkManager.cpp`
- **Automated Cloud Config Push on Connect**:
  - When MQTT connects, Node B subscribes to `kitchen/{deviceId}/commands`.
  - Cloud automatically pushes `config_sync`, which Node B passes to Node A over UART.

#### 3. [MODIFY] `ButtonManager.cpp`
- **Cloud-Configurable PIR Vacancy Timeout**:
  - Replace hardcoded `60000ms` with a cloud-configurable variable `kitchenEmptyTimeoutMs` that can be set from the mobile app (default 60s).

---

### Component 3: Cloud Backend (`aws/lambdas/`) in Singapore (`ap-southeast-1`)

#### 1. [MODIFY] `aws/lambdas/index.js`
- **Device Connection Config Push (`handleIotEvent`)**:
  - When event is `connected`, query `KitchenOS_Devices` table and push full configuration:
    ```javascript
    const payload = {
        action: "config_sync",
        scaleCount: labels.length,
        materials: labels.map((l, i) => ({
            sensorIndex: i,
            name: l.name || l.materialName,
            capacity: l.capacity || 1000,
            weeklyLimit: l.weeklyLimit || 0,
            calibrationFactor: l.calibrationFactor || 197.85
        }))
    };
    await sendMqtt(`kitchen/${deviceId}/commands`, payload);
    ```
- **Cloud-Assisted Calibration Handler**:
  - Add API / MQTT handler for calibration that accepts `{ action: "cloud_calibrate", rawZero, rawMass, knownGrams }`, calculates factor, updates DynamoDB, and syncs to edge RAM.

---

## Verification Plan

### Automated Verification
1. **Node Check**: `node --check aws/lambdas/index.js`.
2. **Firmware Compilation**: Verify Node A and Node B compile without SPIFFS file dependencies.

### Bench Testing
1. **Cold-Boot Test**: Power cycle device without local SPIFFS. Verify that upon MQTT connect, the device displays all 6 spice names received from Singapore DynamoDB within 1.5 seconds.
2. **Flash Wear Test**: Perform 50 consecutive container lift/return events. Verify that zero flash writes occur to SPIFFS/EEPROM.
3. **Remote Rename Test**: Change "Salt" to "Rock Salt" in AWS DynamoDB or Admin Portal. Verify that Node A's ILI9341 updates the label in real time without rebooting.
