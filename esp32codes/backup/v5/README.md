# KitchenOS v5 Firmware (Dual ESP32 Node Architecture)

This firmware is designed to run on a robust dual-ESP32 architecture to split the heavy processing loads (Wi-Fi, AWS TLS, and BLE) from the real-time hardware tasks (HX711 reading and ILI9341 SPI Display). 

**Status:** 100% Working and Synchronized with 1 Load Cell.

## Architecture Overview

The system consists of two ESP32 microcontrollers communicating via hardware UART (`Serial2` on pins 16 & 17). 

### 1. Node A (UI & Sensors)
- **Primary Role:** Manages hardware peripherals and user interface.
- **Components:** HX711 Load Cell Amplifier(s) and ILI9341 TFT Display.
- **Features:**
  - Smooth UI transitions without network blocking delays.
  - Real-time weight sampling.
  - Non-volatile SPIFFS storage of the last known consumption weight, day, and time, meaning the screen loads accurate data instantly on a fresh boot without waiting for the cloud.
  - *Note: While the code supports up to 6 scales, it is fully optimized and tested to run perfectly with 1 load cell.* 

### 2. Node B (Network & Gateway)
- **Primary Role:** Handles all cloud communications, provisioning, and internet connectivity.
- **Features:**
  - **BLE Provisioning:** Seamless fallback to BLE mode if Wi-Fi credentials are missing or the connection fails. Captures SSID/Password from the Flutter mobile app.
  - **AWS IoT Core:** Secure MQTT communication via TLS (using AWS Fleet Provisioning for certificates).
  - **NTP Time Sync:** Fetches the real-world time to push accurate timestamps to Node A.
  - **Watchdog Protection:** Automatically reboots the node if the router hangs or TLS handshake stalls, ensuring the system recovers 100% autonomously.

## Inter-Node Synchronization

The two nodes are perfectly synchronized to act as a single appliance:
1. **Boot Sync:** When Node A boots, it sends a `request_sync` command. When Node B boots, it proactively sends a `set_id` and Wi-Fi state. This guarantees they sync up regardless of which node boots slightly faster.
2. **Large JSON Buffers:** MQTT payloads (like `update_dashboard`) from the cloud are packed into large JSON buffers (`512` bytes) and securely passed over UART to Node A to ensure no data truncation occurs.
3. **Event Queueing:** Hardware events (like Taring, placing weights) from Node A are queued in Node B, so the network thread can safely publish them to AWS IoT without losing data even if the connection is slow.

## Setup Instructions
1. Compile and flash `KitchenOS_NodeA_UI` to the first ESP32.
2. Compile and flash `KitchenOS_NodeB_Net` to the second ESP32.
3. Connect `TX` of Node A to `RX` of Node B (Pin 16 to Pin 17, and vice versa) and ensure they share a common `GND`.
4. Power on. If Wi-Fi is unconfigured, Node B will open a BLE channel for provisioning.
