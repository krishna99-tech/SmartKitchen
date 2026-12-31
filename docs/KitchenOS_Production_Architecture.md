# KitchenOS: Production-Grade End-to-End Architecture Specification

---

## 1. High-Level System Architecture Topology

The KitchenOS platform is an IoT and cloud-native smart kitchen inventory and nutritional monitoring system. The end-to-end topology consists of 5 tightly integrated tiers:

```mermaid
flowchart TB
    subgraph TIER1["1. PHYSICAL HARDWARE TIER (Dual ESP32 Edge)"]
        direction TB
        subgraph NODE_A["Node A (UI & Sensor Controller)"]
            TFT["2.8\" ILI9341 SPI Display (320x240)"]
            HX["MultiHX711 (6x Load Cells, Shared SCK 32)"]
            F_EEPROM["EEPROM (Tare Offsets & Cal Factors)"]
            CORE_A["ESP32 Core 0: Comms | Core 1: Sensor & Display"]
        end
        subgraph NODE_B["Node B (Network Gateway & Analytics)"]
            PIR["HC-SR501 PIR Motion Sensor (GPIO 33)"]
            BUZZ["Active Buzzer Alert (GPIO 12)"]
            BTN["Reset / Provision Button (GPIO 26)"]
            BLE["BLE GATT Provisioning Server"]
            WIFI["Wi-Fi 802.11 b/g/n + TLS 1.2"]
            CORE_B["ESP32 Core 0: Network & Comms | Core 1: Button/PIR"]
        end
        NODE_A <== "UART Serial2 (115200 8N1, Pins 16/17)\nFramed JSON (Zero Heap Allocation)" ==> NODE_B
    end

    subgraph TIER2["2. INGESTION & EDGE-TO-CLOUD TIER"]
        IOT_CORE["AWS IoT Core (ap-south-1)\nX.509 Mutual TLS Authentication (Port 8883)"]
        RULE_DATA["Topic Rule: kitchen/+/data\nSELECT * FROM 'kitchen/+/data'"]
        RULE_PRESENCE["Topic Rule: $aws/events/presence/+/+\nLifecycle Presence Detection"]
    end

    subgraph TIER3["3. SERVERLESS COMPUTE & BUSINESS LOGIC"]
        UNIFIED_LAMBDA["KitchenOSUnifiedFunction (Node.js 24.x)\n- Optimistic Inventory Lock\n- Ghost Reversal Filter\n- Unattended Presence Gate\n- Dual Channel/Slot Mapping"]
        WS_LAMBDA["KitchenOSWebSocketFunction ($connect, $disconnect, subscribe)"]
        REMINDERS_LAMBDA["KitchenOSRemindersFunction (EventBridge Cron & Push Engine)"]
        USER_LAMBDA["KitchenOSUserFunction (User Profiles & Settings)"]
    end

    subgraph TIER4["4. PERSISTENCE TIER (DynamoDB Multi-Table)"]
        DDB_INV[("KitchenOS_Inventory\nPK: deviceId | SK: material\n(Optimistic Versioning)")]
        DDB_ACT[("KitchenOS_Activity\nPK: deviceId | SK: timestamp\nGSI: MaterialIndex")]
        DDB_DEV[("KitchenOS_Devices\nPK: deviceId")]
        DDB_CONN[("KitchenOS_Connections\nPK: connectionId\nGSI: DeviceIdIndex")]
        DDB_USER[("KitchenOS_UserSettings\nPK: userId")]
        DDB_FCM[("KitchenOS_FcmTokens\nPK: token")]
    end

    subgraph TIER5["5. CLIENT & PRESENTATION TIER"]
        APPSYNC["AWS AppSync GraphQL API\n(Cognito User Pool Authorizer)"]
        APIGW_WS["API Gateway WebSocket API (WSS)\nwss://nkdqojw9o8.../production"]
        APIGW_REST["API Gateway REST API\nhttps://s1qdzl7ps2.../Prod/"]
        FLUTTER["Flutter Mobile App (KitchenStore)\n- Optimistic State Cache\n- Sub-second Live Telemetry\n- Health Alerts & Restock Tracking"]
    end

    NODE_B -->|MQTT Publish| IOT_CORE
    IOT_CORE -->|Trigger| RULE_DATA
    IOT_CORE -->|Trigger| RULE_PRESENCE
    RULE_DATA --> UNIFIED_LAMBDA
    RULE_PRESENCE --> UNIFIED_LAMBDA

    UNIFIED_LAMBDA <--> DDB_INV
    UNIFIED_LAMBDA <--> DDB_ACT
    UNIFIED_LAMBDA <--> DDB_DEV
    UNIFIED_LAMBDA <--> DDB_CONN
    WS_LAMBDA <--> DDB_CONN
    REMINDERS_LAMBDA <--> DDB_INV
    REMINDERS_LAMBDA <--> DDB_FCM
    USER_LAMBDA <--> DDB_USER

    UNIFIED_LAMBDA -->|PostToConnectionCommand| APIGW_WS
    UNIFIED_LAMBDA -->|MQTT Commands| IOT_CORE
    IOT_CORE -->|kitchen/<id>/commands| NODE_B

    FLUTTER <-->|GraphQL Queries & Mutations| APPSYNC
    APPSYNC --> UNIFIED_LAMBDA
    FLUTTER <-->|REST Fallback & Profile| APIGW_REST
    APIGW_REST --> UNIFIED_LAMBDA
    FLUTTER <-->|Real-time Socket Subscription| APIGW_WS
```

---

## 2. Hardware Architecture & Inter-Node Protocols

### 2.1 Node A — UI & Sensor Subsystem
* **Microcontroller:** ESP32-WROOM-32 (Dual-core Xtensa LX6 @ 240MHz).
* **Core Partitioning:**
  * **Core 0:** `TaskCommsA` (Priority 1, 4KB Stack) — Handles inter-node UART reception over `Serial2`, parsing incoming commands (`tare`, `calibrate`, `alert`, `pair_confirm`, `update_dashboard`).
  * **Core 1:** `TaskSensor` (Priority 2, 4KB Stack) — Reads HX711 ADCs, applies 3-stage median filter, evaluates container presence, runs stability state machine, and emits events.
  * **Core 1:** `TaskDisplay` (Priority 1, 6KB Stack) — Manages ILI9341 320x240 SPI display, power-save screen blanking, 100ms refresh loop, and full-screen warning banners.
* **Sensor Bus Design (Shared SCK):**
  * Data Pins: `DT1=14`, `DT2=26`, `DT3=27`, `DT4=4`, `DT5=33`, `DT6=13`.
  * Clock Pin: `SCK=32` (Shared across all 6 load cells).
  * **Phase-Lock Sync:** To prevent cross-talk on the shared clock line, `MultiHX711::read_raw()` executes a 5ms synchronization window so all active load cells finish ADC conversion before the 24 clock pulses begin.

### 2.2 Node B — Network & Analytics Gateway
* **Microcontroller:** ESP32-WROOM-32 (Dual-core Xtensa LX6 @ 240MHz).
* **Core Partitioning:**
  * **Core 0:** `TaskNetwork` (Priority 1, 8KB Stack) — Maintains Wi-Fi connection with 10s backoff, syncs NTP time, handles AWS IoT Mutual TLS, publishes MQTT telemetry, and receives cloud commands.
  * **Core 0:** `TaskCommsB` (Priority 2, 4KB Stack) — Relays sensor updates from Node A to `eventQueue` and dispatches buzzer commands.
  * **Core 1:** `TaskButton` (Priority 1, 2KB Stack) — Polls physical Reset Button (3s factory reset) and HC-SR501 PIR sensor (1-minute vacancy timer).
* **Peripheral Pinout:** `PIR=33`, `RESET_BTN=26`, `BUZZER=12`, `UART RX=16`, `UART TX=17`.

### 2.3 Inter-Node Framing Protocol
* **Physical Medium:** Full-Duplex UART `Serial2` @ 115,200 baud, 8N1.
* **Memory Safety:** Static 1024-byte character buffer (`incomingBuffer`) with index bounds checking replaces dynamic `String += c`, completely eliminating heap fragmentation.
* **Packet Delimiter:** Newline (`\n`) terminated compact JSON documents.

---

## 3. Edge-to-Cloud Ingestion Tier (AWS IoT Core)

### 3.1 Security & Device Identity
* **Device ID Generation:** Persistent unique ID derived from the ESP32 hardware eFuse MAC address: `KitchenOS-<12-CHAR-HEX-MAC>`.
* **Transport Security:** AWS IoT Mutual TLS (X.509 certificates) on port 8883.
* **Certificate Lifecycle:**
  * Factory Boot: Uses pre-flashed Claim Certificate to trigger Just-In-Time Provisioning (JITP).
  * Production Runtime: Loads permanent device certificate and private key stored securely in SPIFFS (`/device_cert.pem`, `/device_key.pem`).

### 3.2 MQTT Topic Architecture

| Topic Pattern | Direction | QoS | Purpose |
| :--- | :---: | :---: | :--- |
| `kitchen/<deviceId>/data` | Edge &rarr; AWS | 0/1 | Primary telemetry: weight events, tare confirmations, boot-sync, and human presence. |
| `kitchen/<deviceId>/commands` | AWS &rarr; Edge | 0/1 | Cloud-to-device control: `update_dashboard`, `alert`, `tare`, `calibrate`, `pair_confirm`. |
| `$aws/events/presence/+/+` | AWS Internal | - | IoT Core lifecycle rule detecting hardware MQTT connect/disconnect states. |

### 3.3 Telemetry Payload Standard
```json
{
  "device": "KitchenOS-FC10E13B015C",
  "sensor": "d0",
  "sensorIndex": 0,
  "channel": 1,
  "name": "Salt",
  "weight": 475.2,
  "seq": 142,
  "occupied": true,
  "timestamp": 1793466843,
  "event": "consumption"
}
```

---

## 4. Serverless Compute & Persistence Tier

### 4.1 Ingestion Engine (`KitchenOSUnifiedFunction`)
* **Runtime:** Node.js 24.x on AWS Lambda (256 MB memory, 10s timeout).
* **Triple-Router Architecture:**
  1. `event.httpMethod` &rarr; API Gateway REST Router.
  2. `event.info.fieldName` &rarr; AppSync GraphQL Resolver Router.
  3. `event.device || event.deviceId` &rarr; IoT Core Telemetry Router (`handleIotEvent`).

### 4.2 Optimistic Locking & Inventory State Machine
To handle parallel events from multi-channel scales without dirty writes:
1. `handleIotEvent` fetches current inventory record from `KitchenOS_Inventory` for `{ deviceId, material }`.
2. Computes consumption or refill delta ($\Delta = \text{incomingWeight} - \text{currentWeight}$).
3. **Ghost Filter:** Suppresses transient container lift/replace spikes (reversals within 45s of equal magnitude).
4. **Presence Gate:** Flags events occurring without human presence as unattended shifts (`isUnattended = true`).
5. Executes `UpdateCommand` with `ConditionExpression: "version = :expectedVer"` and increments `version = version + 1`. Retries up to 5 times with random jitter if a concurrency conflict occurs.

### 4.3 Activity Persistence (`KitchenOS_Activity`)
Every verified consumption, refill, or tare event is recorded with:
```json
{
  "deviceId": "KitchenOS-FC10E13B015C",
  "timestamp": 1793466843000,
  "type": "consumption",
  "material": "Salt",
  "amount": 25.0,
  "occupied": true,
  "isUnattended": false,
  "title": "Used Salt",
  "description": "25g was consumed."
}
```

### 4.4 DynamoDB Database Schema

```mermaid
erDiagram
    KitchenOS_Devices {
        string deviceId PK
        string ownerId
        boolean isPaired
        boolean configured
        list labels
    }
    KitchenOS_Inventory {
        string deviceId PK
        string material SK
        number currentWeight
        number capacity
        number consumedToday
        number consumedYesterday
        number consumedThisWeek
        number weeklyLimit
        boolean weeklyLimitExceeded
        number version
        map dailyHistory
    }
    KitchenOS_Activity {
        string deviceId PK
        number timestamp SK
        string material
        string type
        number amount
        boolean occupied
        boolean isUnattended
        string title
        string description
    }
    KitchenOS_Connections {
        string connectionId PK
        string deviceId "GSI: DeviceIdIndex"
    }
    KitchenOS_UserSettings {
        string userId PK
        string email
        string dietaryPreference
        map pushSettings
    }
    KitchenOS_FcmTokens {
        string token PK
        string deviceId
        string userId
    }

    KitchenOS_Devices ||--o{ KitchenOS_Inventory : "tracks"
    KitchenOS_Devices ||--o{ KitchenOS_Activity : "logs"
    KitchenOS_Devices ||--o{ KitchenOS_Connections : "streams to"
    KitchenOS_UserSettings ||--o{ KitchenOS_Devices : "owns"
    KitchenOS_UserSettings ||--o{ KitchenOS_FcmTokens : "registers"
```

---

## 5. Client & Mobile Synchronization Tier (Flutter)

### 5.1 Real-Time Synchronization Model
The Flutter client uses a hybrid communication pattern:
* **Initial Hydration:** AppSync GraphQL queries (`getInventoryStatus`, `getActivityTimeline`, `getHealthMetrics`) hydrate the UI state on app launch.
* **Sub-Second Live Push:** Subscribes to API Gateway WebSocket (`wss://nkdqojw9o8...`).
* **Optimistic Local Cache:** Upon receiving WebSocket payloads, [`kitchen_store.dart`](file:///c:/Users/vakav/flutterapps/newsmartkitchen/flutterapp/lib/providers/kitchen_store.dart) immediately mutates the inventory collection in memory:
  $$\text{usedTodayGrams} \leftarrow \text{usedTodayGrams} + \text{amount}$$
  $$\text{usedThisWeekGrams} \leftarrow \text{usedThisWeekGrams} + \text{amount}$$
  Zero polling is required, providing instantaneous UI updates.

### 5.2 Weekly Health Limit Alerting Pipeline
1. User adjusts weekly limit in the app &rarr; GraphQL mutation `saveDeviceConfig`.
2. Lambda updates `KitchenOS_Inventory` &rarr; Checks if `consumedThisWeek > weeklyLimit`.
3. If breached, Lambda publishes MQTT command:
   ```json
   {"action": "alert", "message": "Limit Exceeded: Salt by 25g", "sensorIndex": 0}
   ```
4. Node B sounds 3 warning beeps via the buzzer and relays the alert to Node A over UART.
5. Node A displays a full-screen red warning popup for 10 seconds and stores `hasSensorAlert[0] = true`.
6. Whenever the user touches or lifts container 0 in the kitchen, Node A re-triggers the buzzer and re-displays the alert banner.
7. When the limit is increased or Sunday midnight reset occurs, AWS publishes `"clear"`, dismissing the alert across all nodes.

---

## 6. Resilience, Failover & Operational SLA

| Failure Scenario | Built-In Automated Mitigation |
| :--- | :--- |
| **Wi-Fi Router Reboot** | Node B retries connection every 10s indefinitely using saved Preferences. Never enters BLE mode or wipes Node A's display. |
| **Flash Wearout Protection** | Sequence counters (`nextSeq()`) increment in RAM; real-time dashboard updates bypass SPIFFS. Flash write cycles reduced by >99.9%. |
| **UART Buffer Overflow** | Static 1024-byte buffer with strict index bounds checking. Discards malformed bytes on line noise without heap allocation. |
| **Load Cell Phase Drift** | 5ms sync window in `MultiHX711::read_raw()` ensures all channels pull DOUT low before SCK clocks pulses. |
| **High Concurrency in Cloud** | DynamoDB optimistic locking with version check (`version = :expectedVer`) and 5-attempt retry loop with random exponential jitter. |
| **Dead WebSocket Connections** | Lambda intercepts `410 GoneException` and automatically cleans dead connection IDs from `KitchenOS_Connections`. |
| **App Network Disconnect** | Flutter WebSocket client runs an automated 4-second exponential reconnect timer on socket disconnect or error. |

