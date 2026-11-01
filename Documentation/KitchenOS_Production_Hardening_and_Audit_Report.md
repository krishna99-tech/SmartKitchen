# KitchenOS Platform Engineering Report
## Production Hardening, Cloud Route Ingestion & Multi-Node Firmware Audit

---

### Executive Overview

| Parameter | Details |
| :--- | :--- |
| **Target AWS Stack** | `KitchenOS-Backend` (`ap-south-1`) |
| **AWS Account ID** | `159407148215` |
| **Target Hardware Device** | `KitchenOS-FC10E13B015C` |
| **AWS Lambda Status** | `UPDATE_COMPLETE` (Active & Verified) |
| **Flutter App Quality** | `flutter analyze` — 0 issues |
| **PDF Report Artifact** | [KitchenOS_Production_Hardening_and_Audit_Report.pdf](file:///C:/Users/vakav/.gemini/antigravity/brain/753efc10-faf1-4e20-b56b-02e03002735a/KitchenOS_Production_Hardening_and_Audit_Report.pdf) |

---

### 1. Root Cause & AWS Cloud Ingestion Resolution

1. **Activity Table Drop Bug Resolved:**
   - **Root Cause:** In AWS Lambda (`handleIotEvent`), `isHumanPresent` and `isUnattended` were declared with `const`/`let` inside the optimistic-locking `while (retries < MAX_RETRIES)` retry block. When execution moved outside the loop to write to `KitchenOS_Activity`, line 576 threw `ReferenceError: isHumanPresent is not defined`.
   - **Resolution:** Re-scoped `isHumanPresent` and `isUnattended` to the outer function scope.
2. **Timestamp Normalization:**
   - Uptime seconds sent by Node A during initial boot are now gracefully handled without nullifying the event `type` or dropping activity records.
3. **Live Deployment:**
   - The entire stack was packaged and deployed cleanly via `sam deploy`. Function `KitchenOS-Backend-KitchenOSUnifiedFunction-MWwVpLckWaBE` was updated at `2026-10-31T17:40:26Z` with status `Successful`.

---

### 2. Dual-Node Firmware Hardening (`@nodes`)

#### Node A (UI & Sensor Node)
- **Flash Longevity:** `nextSeq()` now increments in RAM (`return ++seqCounter;`) without rewriting 4KB flash sectors on every packet. Removed `saveConfigToSPIFFS()` from the real-time `update_dashboard` route.
- **Heap Safety:** Replaced dynamic `String += c` UART reception with a static 1024-byte buffer (`incomingBuffer`) and index bounds checking.
- **Display Latency:** Reduced `TaskDisplay` sleep from 1,000 ms to **100 ms** when active (500 ms when asleep), delivering instantaneous tare, alert, and weight updates.
- **Multi-Channel Phase Lock:** Added a 5ms synchronization window in `MultiHX711::read_raw()` to ensure all active load cells complete ADC conversion before clocking SCK pulses on shared pin 32.
- **Volatile Cross-Core Flags:** Added `volatile` to `displayOn`, `isWifiConnected`, and `forceRedraw`.

#### Node B (Network & Gateway Node)
- **Wi-Fi Resilience:** Removed the 25-second false fallback into BLE provisioning. If credentials exist, Node B retries connection every 10s indefinitely through router reboots.
- **Runaway MQTT Removal:** Removed the phantom 250ms `kitchen/live/%s` loop, saving ~345,600 MQTT packets per day.
- **Heap Safety:** Replaced dynamic `String += c` with a static 1024-byte buffer.
- **Volatile Presence:** Added `volatile` to `isKitchenOccupied` across PIR interrupt and communication tasks.

---

### 3. End-to-End Route Trace

```mermaid
sequenceDiagram
    autonumber
    actor User as User / Physical Scale
    participant NodeA as Node A (UI / HX711)
    participant NodeB as Node B (Gateway / PIR)
    participant AWS as AWS Cloud (IoT / Lambda / DynamoDB)
    participant App as Flutter Mobile App

    User->>NodeA: Weight change on load cell (e.g. -25g Salt)
    NodeA->>NodeB: UART Serial2: {"type":"sensor_update","sensorIndex":0,"weight":175.0}
    NodeB->>AWS: MQTT Publish: kitchen/KitchenOS-FC.../data
    AWS->>AWS: Optimistic lock on InventoryTable
    AWS->>AWS: PutItem to KitchenOS_Activity (type: "consumption")
    AWS->>App: WebSocket Broadcast (live consumption update)
    AWS->>NodeB: MQTT Publish: kitchen/KitchenOS-FC.../commands (update_dashboard)
    NodeB->>NodeA: UART Serial2: update_dashboard (lastConsumedWeight, day, time)
    NodeA->>User: Screen updates in <100ms
```

---

### 4. Health Limit Warning Route

```mermaid
sequenceDiagram
    autonumber
    actor User as User
    participant App as Flutter Mobile App
    participant AWS as AWS AppSync & Lambda
    participant NodeB as Node B (Gateway)
    participant NodeA as Node A (OLED Display)

    User->>App: Set weekly limit to 50g for Salt
    App->>AWS: GraphQL Mutation: saveDeviceConfig
    AWS->>AWS: Check: consumedThisWeek (75g) > weeklyLimit (50g)
    AWS->>AWS: Mark weeklyLimitExceeded = true in InventoryTable
    AWS->>NodeB: MQTT: kitchen/.../commands (action: "alert", message: "Limit Exceeded: Salt by 25g", sensorIndex: 0)
    NodeB->>NodeB: Audio: Beep Buzzer (3 beeps)
    NodeB->>NodeA: UART Serial2: mqtt_action (alert)
    NodeA->>NodeA: Store hasSensorAlert[0] = true
    NodeA->>User: Full-screen UI_INVENTORY_ALERT (10s)
    Note over NodeA,User: Whenever container 0 is lifted or touched in the kitchen,<br/>Node A re-triggers the buzzer & warning banner!
```

---

### 5. Deployment Instructions

1. **Node A:** Open `firmware/main_ble/Nodes/KitchenOS_NodeA_UI/KitchenOS_NodeA_UI.ino` in the Arduino IDE and flash Node A.
2. **Node B:** Open `firmware/main_ble/Nodes/KitchenOS_NodeB_Net/KitchenOS_NodeB_Net.ino` in the Arduino IDE and flash Node B.
3. **AWS Backend:** No action required (already deployed and active).
4. **Flutter App:** Run `flutter run` on target mobile device.
