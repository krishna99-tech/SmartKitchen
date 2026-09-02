# Smart Kitchen Firmware v5.2

This directory contains the `v5.2` firmware for the Smart Kitchen project. This version features a distributed architecture using **6 load cells** across **two ESP32 nodes**, fully integrated with a cloud-synced buzzer and OLED UI alert system.

## Architecture Overview

The system is split across two ESP32 microcontrollers to balance the workload between the HX711 load cell readings, UI rendering, and network communications.

### Node A (UI & Sensors)
- **Role**: Primary sensor interface and user display.
- **Hardware**: 
  - 6x Load Cells (via HX711 amplifiers)
  - ILI9341 SPI TFT Display
- **Key Features**:
  - Reads and debounces weight data from all 6 load cells.
  - Manages the entire visual user interface (Dashboard, Pairing, Cloud Alerts, Calibration).
  - Detects container lift events (`STATE_REMOVED`) instantly.
  - Communicates with Node B over a Serial2 connection.

### Node B (Network & Buzzer)
- **Role**: Cloud communication and audio feedback.
- **Hardware**:
  - Wi-Fi connection to AWS IoT Core (MQTT)
  - Hardware Buzzer
- **Key Features**:
  - Handles all MQTT publishing and subscribing to AWS.
  - Provisions the device via BLE (Bluetooth Low Energy).
  - Triggers the hardware buzzer on cloud limit alerts or when commanded by Node A.

## Key Features in v5.2

1. **Distributed Alert System**: 
   - When the AWS backend detects a weekly limit breach, it sends an MQTT alert to Node B.
   - Node B instantly triggers the buzzer and forwards the payload to Node A.
   - Node A flashes a red alert screen and stores the alert locally for the specific sensor.

2. **Trigger-on-Lift Feedback**:
   - If a sensor has a saved alert, Node A will trigger the UI alert and command Node B to beep the buzzer *the exact millisecond* the container is lifted off the scale, providing zero-latency feedback.

3. **Creep Compensation**:
   - The sensors use an auto-zero tracking algorithm to slowly correct for load cell drift over time without falsely registering it as consumption.

4. **Multi-Scale Calibration**:
   - Supports independent calibration factors for all 6 scales, managed via a companion mobile app over BLE or Wi-Fi.

## Flashing Instructions

1. **Node A**: Compile and flash the `KitchenOS_NodeA_UI` sketch to the first ESP32. Make sure you use a partition scheme with enough space (e.g., `Huge APP`).
2. **Node B**: Compile and flash the `KitchenOS_NodeB_Net` sketch to the second ESP32.
3. **Wiring**: Ensure `Serial2` TX/RX pins are crossed between the two ESP32 boards (TX to RX, RX to TX), and that they share a common Ground connection.