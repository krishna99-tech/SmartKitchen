# KitchenOS Firmware (v3 Backup)

This repository contains a stable backup of the **KitchenOS Firmware** designed to run on the ESP32 microcontroller. This specific version is perfectly configured and tested for a **3-load-cell setup**.

## 📌 Overview

KitchenOS is a smart kitchen inventory tracking system. The ESP32 interfaces with HX711 load cell amplifiers to monitor the weight of kitchen containers in real-time. It tracks stability, detects consumption, and communicates securely with the cloud via AWS IoT Core.

## 🚀 Features

- **Multi-Scale Support**: Accurately reads and filters data from 3 separate load cells concurrently.
- **TFT Dashboard**: Includes a fully responsive UI driven by an ILI9341 display (via Hardware SPI) for live data, alerts, and provisioning status.
- **BLE Provisioning**: Seamless Wi-Fi and device pairing setup via Bluetooth Low Energy.
- **AWS IoT Integration**: Secure MQTT communication with AWS IoT for real-time dashboard updates and remote calibration.
- **Persistent State**: Utilizes SPIFFS for secure certificate/configuration storage and EEPROM for persistent scale calibration and tare offsets.
- **Smart Debouncing**: Advanced noise filtering and hysteresis to accurately detect container removal vs. actual weight consumption.

## 🛠️ Hardware Requirements

- **Microcontroller**: ESP32 (WROOM/WROVER)
- **Sensors**: 3x HX711 Load Cell Amplifiers + Load Cells
- **Display**: ILI9341 TFT SPI Display
- **Inputs**: Hardware button for BLE Provisioning/Reset

## 📂 System Architecture

- `DisplayManager`: Handles all UI states, dashboard rendering, and alerts without blocking the main tasks.
- `SensorManager`: Dedicated FreeRTOS task for reading HX711 data, applying median filters, and managing the state machine (Idle, Removed, Unstable, Wait Stable).
- `NetworkManager`: Manages Wi-Fi reconnects, AWS IoT MQTT messaging, and NTP time synchronization.
- `StorageManager`: Safely stores configurations, names, and state across reboots.

---
*Note: This is an archived backup version specifically verified for a 3-scale hardware configuration.*