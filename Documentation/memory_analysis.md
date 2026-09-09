# ESP32 Memory Usage Report

This document breaks down the memory limits and estimated usage of your ESP32 Smart Kitchen device based on your custom `partitions.csv` configuration. 

## 1. Flash Memory (Program Code Space)

The **Flash Memory** stores your compiled C++ code, libraries, and firmware. 

- **Total Partition Size**: `3 MB` (3,145,728 bytes)
- **Estimated Usage**: `~1.5 MB`
- **Status**: **Extremely Safe** (You have over 50% free space)

```mermaid
pie title Flash Memory Allocation (3 MB Total)
    "Free Space (~1.5 MB)" : 50
    "ESP32 Core & FreeRTOS (~300 KB)" : 10
    "BLE Stack & Libraries (~500 KB)" : 17
    "AWS IoT & Wi-Fi Stack (~400 KB)" : 13
    "Your Smart Kitchen Code (~300 KB)" : 10
```

## 2. RAM (Dynamic Memory)

**RAM** is used while the device is running to store variables, JSON buffers, queues, and network states. 

- **Total Usable RAM**: `~328 KB`
- **Estimated Peak Usage**: `~200 KB`
- **Status**: **Safe** (The device reboots between BLE and Wi-Fi to keep this clear)

```mermaid
pie title RAM Usage Estimation (~328 KB Usable)
    "Free RAM (~128 KB)" : 39
    "AWS IoT TLS Buffers (~45 KB)" : 14
    "Wi-Fi Driver & Buffers (~50 KB)" : 15
    "FreeRTOS & Tasks (~30 KB)" : 9
    "UI Display Buffers (~15 KB)" : 4
    "Sensor Queues & Variables (~10 KB)" : 3
    "JSON Parsing Buffers (~50 KB)" : 15
```

> [!NOTE]
> *Why rebooting helps:* The BLE Stack uses roughly **60 KB** of RAM. By calling `ESP.restart()` after BLE provisioning, we completely flush that 60 KB out of memory before starting the heavy AWS IoT Wi-Fi stack!

## 3. SPIFFS (File System)

The **SPIFFS** partition stores your `config.json` and permanent AWS Certificates.

- **Total Partition Size**: `~956 KB` (`0xEF000`)
- **Estimated Usage**: `< 10 KB`
- **Status**: **Virtually Empty**

```mermaid
pie title SPIFFS File System (~956 KB Total)
    "Free Space (~946 KB)" : 99
    "config.json & Certs (< 10 KB)" : 1
```

---

## Action Items

While you are well within all limits, to view the *exact* byte-for-byte usage:
1. Open your code in **Arduino IDE** or **PlatformIO**.
2. Click **Verify / Compile**.
3. Look at the terminal output at the bottom of the screen. It will explicitly print the exact percentages used for both Program Space (Flash) and Dynamic Memory (RAM).
