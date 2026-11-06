# SmartKitchen ESP32 Firmware

This folder contains the firmware for the ESP32 Kitchen Scale (`main.ino`).

## How `main.ino` Works

The firmware is responsible for:

1. **Hardware Interfacing**: It reads weight data from the HX711 load cell amplifier and displays statuses on an I2C SSD1306 OLED display.
2. **Connectivity**: It connects to your local Wi-Fi network.
3. **AWS IoT Core Integration**: It establishes a secure, mutual-TLS (mTLS) connection to AWS IoT Core using the embedded `AWS_ROOT_CA`, `DEVICE_CERT`, and `DEVICE_KEY`.
4. **Telemetry & MQTT**: It publishes live weight readings to the MQTT topic `kitchen/live/scale_01` every 250 milliseconds.
5. **Event Detection**: It detects "placement" and "removal" of items based on stable weight thresholds and publishes these as discrete events to `kitchen/events/scale_01`.

## Generating the QR Code for the App

To pair your ESP32 scale with the KitchenOS Flutter app, the app expects to scan a QR code.

### 1. Data Format

The Flutter app expects the QR code to contain a JSON string with the `deviceId` and `dataCount` (number of sensors).

The EXACT text you need to encode into the QR code is:

```json
{"deviceId": "KitchenOS-A1B2C3D4E5F6", "dataCount": 6}
```

*(Note: The app is also backwards compatible, so if you just encode the plain text `scale_01`, it will default to 1 sensor).*

### 2. How to Generate the QR Code

Since we are testing locally, you can use any free external QR code generation website to create the code.

1. Go to a website like [QR Code Generator](https://www.qr-code-generator.com/) or [goQR.me](https://goqr.me/).
2. Select the **Text** or **Plain Text** option.
3. Paste the exact JSON string into the text box:
   `{"deviceId": "scale_01", "dataCount": 1}`
4. Generate the QR code and leave it open on your computer screen.

### 3. Pairing

1. Open the KitchenOS Flutter App on your phone.
2. Go to the **Profile** tab (or tap the scanner button on the welcome screen).
3. Tap **Scan QR Code**.
4. Point your phone's camera at the QR code you generated on your computer screen.
5. The app will securely pair your account with `scale_01`!
