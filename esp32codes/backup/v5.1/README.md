# KitchenOS Firmware v5.1 - Stable Backup

**Status:** 100% Working & Stable
**Date:** August 31, 2026

## Overview
This directory contains the golden, 100% working backup of the KitchenOS dual-node ESP32 firmware (Node A + Node B).

This version has been thoroughly tested and finalized to flawlessly support a **3 Load Cell** configuration.

## Key Features in this Backup
- **3 Load Cell Integration:** Fully supports up to 3 individual HX711 scales running simultaneously without timeouts or blocking issues.
- **Optimized Pin Layout:** 
  - DT1: `4`
  - DT2: `33`
  - DT3: `13`
  - SCK: `32`
- **Seamless Calibration Flow:** Individual scale calibration and taring works perfectly through the mobile app without "not responding" errors if unused scales are unplugged.
- **Synchronized State:** The default calibration factors (`197.85`) and memory layout are perfectly mirrored across both Node A and Node B EEPROM storage.
- **Responsive UI:** The display instantly wakes up from sleep when commands (like tare/calibrate) are triggered from the Flutter mobile app via AWS IoT.
- **Fixed Boot Sequence:** The BLE Provisioning race condition is fully resolved. Node A will always show the correct pairing UI on boot if Wi-Fi isn't configured, rather than getting stuck.

## Nodes
- **Node A (UI & Sensors):** Handles the ILI9341 TFT display, reads the 3 HX711 load cells, and renders the UI.
- **Node B (Network):** Handles BLE Provisioning, Wi-Fi connection, and AWS IoT MQTT messaging.

*If you ever need to restore your smart kitchen system to a perfectly stable 3-scale state, flash the code in this directory.*