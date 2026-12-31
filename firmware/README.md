# KitchenOS Firmware (`firmware/`)

ESP32 firmware for the KitchenOS smart kitchen scale hardware.

## Directory Structure

- **`Nodes/`** — **Active Production Dual-Node Firmware** (see [`Nodes/README.md`](Nodes/README.md) and [`Nodes/KitchenOS_Dual_Node_Firmware_System_Manual.pdf`](Nodes/KitchenOS_Dual_Node_Firmware_System_Manual.pdf)):
  - **`KitchenOS_NodeA_UI/`** — Sensor & Display ESP32: 6-channel HX711 phase-synchronized acquisition (`MultiHX711`), 10 Hz Median + Adaptive EMA + Stability FSM (`SensorManager`), EEPROM/SPIFFS persistence (`StorageManager`), `Serial2` UART comms (`CommsManager`), and 320×240 ILI9341 TFT UI (`DisplayManager`).
  - **`KitchenOS_NodeB_Net/`** — Network & Gateway ESP32: BLE Wi-Fi provisioning (`BleProvisioning`), AWS IoT Fleet Provisioning (`FleetProvisioning`), Wi-Fi & mTLS MQTT (`NetworkManager`), `Serial2` UART bridge (`CommsManager`), non-blocking PWM passive buzzer (`BuzzerManager`), and 3 s hardware factory reset (`ButtonManager`).
- **`backup/`** — Historical firmware iterations and hardware test sketches (`v1`–`v5.2`, `main_ble`, `Testing_Hardware`, `qrs`). Retained for reference only; not used in production.
- **`smart kitchen scale.pdf`** — Hardware/system overview PDF.
