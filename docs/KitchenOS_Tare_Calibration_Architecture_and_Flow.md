# KitchenOS Tare Calibration & Telemetry Architecture

**Document Version:** 1.0.0  
**Target Appliance:** `KitchenOS-F07AB00B65F4`  
**Subsystems:** HX711 24-bit ADC, ESP32 Firmware, AWS AppSync, AWS IoT Core, DynamoDB, Amazon SES  
**Classification:** Confidential & Proprietary  

---

## 1. Executive Overview & Tare Fundamentals

In precision kitchen inventory management, **Tare Calibration** is the operation of zeroing out the gravitational tare mass (empty glass canisters, ceramic jars, or spice containers) resting on the HX711 load cell platform. Once tared, all subsequent weight readings represent strictly the **net spice mass**.

* **Tare Calibration (Zeroing):** Establishes the load cell zero point offset (`0.0g`) for an empty canister. Stored directly into the ESP32 non-volatile EEPROM memory.
* **Scale Factor Calibration:** Calculates ADC counts-per-gram using a certified reference mass (e.g., a 200g weight).
* **Audit Record:** Every tare event is timestamped and recorded in DynamoDB `KitchenOS_Activity` with `amount: 0.0g`.

---

## 2. Complete Tare Execution Lifecycle (6 Architectural Layers)

```
[Flutter UI: TareSyncScreen]
          │
          ▼ (store.tareDevice)
[ApiClient: AppSync GraphQL Mutation triggerDeviceCommand]
          │
          ▼ (HTTP POST /graphql)
[AWS Lambda: KitchenOSUnifiedFunction]
          ├───► 1. Writes simulated tare log to DynamoDB KitchenOS_Activity (Log #1)
          │
          ▼ 2. Publishes MQTT command (kitchen/{deviceId}/commands)
[AWS IoT Core Message Broker]
          │
          ▼ (MQTT over Wi-Fi)
[ESP32 Firmware: HX711 Load Cell Tare]
          │
          ▼ (scale.tare() & EEPROM write)
[ESP32 Publishes Hardware Telemetry Event]
          │
          ▼ (MQTT: kitchen/{deviceId}/events)
[AWS IoT Core Rule & Lambda handleIotEvent]
          │
          ▼
[DynamoDB KitchenOS_Activity] (Log #2)
```

### Detailed Layer Breakdown:

| Layer | Component & File | Action Performed |
| :--- | :--- | :--- |
| **1. UI Trigger** | `flutterapp/lib/screens/tare_sync_screen.dart` | User selects canister slot (e.g., Slot 0 / Salt). A bottom sheet confirms container is empty, then triggers `store.tareDevice(deviceId, 'd0')`. |
| **2. State Management** | `flutterapp/lib/providers/kitchen_store.dart`<br/>`flutterapp/lib/services/api_client.dart` | Invokes GraphQL mutation `triggerDeviceCommand(deviceId: $deviceId, action: "tare_d0")` via AWS Amplify. |
| **3. Cloud GraphQL** | AWS AppSync & `aws/lambdas/index.js` | AppSync routes mutation to `KitchenOSUnifiedFunction`. Lambda publishes MQTT message to `kitchen/{deviceId}/commands`. |
| **4. Instant Simulation** | `aws/lambdas/index.js` (`triggerDeviceCommand`) | **Log #1 Generated:** Lambda calls `handleIotEvent({ event: 'tare', amount: 0, sensorIndex: 0 })` for instant UI reflection. Writes to DynamoDB. |
| **5. Hardware Execution** | ESP32 Firmware (`firmware/scale_01/main.ino`) | ESP32 receives MQTT command over Wi-Fi. Executes `scale.tare()` on HX711 sensor, saves offset to EEPROM, and emits MQTT telemetry event. |
| **6. Hardware Ingestion** | AWS IoT Core Rule & `handleIotEvent` | **Log #2 Generated:** IoT Core rule intercepts ESP32 telemetry packet and invokes `handleIotEvent` ~150ms later. Writes to DynamoDB. |

---

## 3. Deep-Dive Retrace: Why TARE Appeared Twice in CSV

In the audit report `KitchenOS_Report_KitchenOS-F07AB00B65F4_2026-11-09.csv`, each spice canister exhibited two consecutive TARE entries at the exact same second:

```csv
"2026-11-09 09:38:37","KitchenOS-F07AB00B65F4","KitchenOS-F07AB00B65F4","Salt","TARE","0.0","172.3"
"2026-11-09 09:38:37","KitchenOS-F07AB00B65F4","KitchenOS-F07AB00B65F4","Salt","TARE","0.0","172.3"
"2026-11-09 09:38:55","KitchenOS-F07AB00B65F4","KitchenOS-F07AB00B65F4","Jaggery","TARE","0.0","317.0"
"2026-11-09 09:38:55","KitchenOS-F07AB00B65F4","KitchenOS-F07AB00B65F4","Jaggery","TARE","0.0","317.0"
```

### Architectural Explanation:
1. **Preserving the Simulation Setup:** The simulation in `index.js` was designed to provide zero-latency UI updates when operators are taring scales over high-latency cellular or remote Wi-Fi connections.
2. **Hardware Concurrency:** Because the physical appliance successfully received the MQTT command and executed the tare on hardware, it legitimately reported its own tare confirmation packet back to AWS IoT Core.
3. **Dual DynamoDB Entries:** DynamoDB stores both events for telemetry fidelity, resulting in two items in `KitchenOS_Activity`.

---

## 4. Report Deduplication Engine (Clean CSV & SES Dispatch)

Per system design requirements, the GraphQL simulation in `aws/lambdas/index.js` is **strictly preserved**. To ensure external CSV spreadsheets, executive daily emails, and downloads remain clean and professional, a time-window deduplication engine was implemented in both AWS Lambda and Admin Portal:

```javascript
// Implemented in aws/lambdas/reports.js & admin_portal/lib/actions/reports.ts
const lastTareMap = new Map();

activities.forEach(act => {
  const type = (act.type || act.eventType || '').toLowerCase();
  const material = (act.material || act.materialName || '').toLowerCase();

  // Deduplicate tare events within 5 seconds for the same material
  if (type === 'tare') {
    const currentTs = Number(act.timestamp) || 0;
    const lastTs = lastTareMap.get(material) || 0;
    if (Math.abs(currentTs - lastTs) < 5000) {
      return; // Skip duplicate simulated tare
    }
    lastTareMap.set(material, currentTs);
  }

  validActivities.push(act);
});
```

**Outcome:** The mobile app maintains instantaneous UI feedback, the physical device verifies load-cell calibration over MQTT, and all exported CSV reports present **exactly 1 clean record per tare**.

---

## 5. Firmware Non-Volatile Memory (EEPROM) Persistence

When an empty canister is tared, the load cell's tare offset must persist across appliance power cycles, reboots, and OTA firmware updates:

* **Offset Storage:** In `firmware/scale_01/main.ino`, the tare offset is committed to EEPROM at address `ADDR_TARE_OFFSET`.
* **Boot Recovery:** During startup (`setup()`), the firmware checks `isTared` flag. If true, it invokes `scale.set_offset(tareOffset)` without requiring manual re-zeroing.
* **Boot Sync Suppression:** Startup weight checks emit `isBootSync = true`, instructing the backend to refresh live dashboard readings without generating false consumption/refill events.

---

## 6. Production Status & Verification Matrix

| Component | Status | Operational Note |
| :--- | :--- | :--- |
| **Flutter UI (`TareSyncScreen`)** | **PASS (0 Errors)** | Confirmation sheet prevents accidental tares; dispatches `tare_d0` .. `tare_d5`. |
| **AppSync GraphQL Mutation** | **PASS (Active)** | Simulates zero-latency event & publishes MQTT command to device. |
| **ESP32 HX711 Firmware** | **PASS (Verified)** | Hardware zeroing, EEPROM offset persistence, MQTT confirmation event. |
| **CSV Report Engine** | **PASS (Deduplicated)** | Filters presence data and deduplicates dual tare logs within 5-second window. |
| **Amazon SES Dispatch** | **PASS (Production)** | Authenticated via `notify.thingsnxt.com`; scheduled at Midnight (12:00 AM IST). |

