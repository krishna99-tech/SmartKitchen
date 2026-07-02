# KitchenOS 🍳

KitchenOS is a modern, real-time smart kitchen application built with Flutter. It seamlessly integrates IoT hardware (like smart scales and sensors) using AWS AppSync and MQTT to provide live tracking, health intelligence, and automated inventory management.

## Features ✨

* **Real-time IoT Integration:** Live data streaming from smart scales via AWS IoT Core and MQTT.
* **Instant Device Pairing:** Scan QR codes directly on your IoT devices to securely link them to your account.
* **Responsive, Fluid UI:** Fully responsive design using `flutter_screenutil` to dynamically adapt to any screen size or pixel density. Glassmorphic UI with micro-animations provides a premium feel.
* **Health & Inventory Intelligence:** Real-time analysis of material consumption (e.g., protein powder, flour) stored and processed in DynamoDB.
* **Live Tare:** Press "Tare" in the app to instantly reset your smart scale back to 0g in real time.

## Architecture 🏛️

* **Frontend:** Flutter (State management via `Provider` and `AsyncValue` pattern).
* **Backend:** AWS AppSync (GraphQL interface routed to unified AWS Lambda).
* **Database:** Amazon DynamoDB.
* **Hardware:** ESP32-based devices.

---

## Build & Optimization 🚀

To generate an optimized build for testing or release, use the following guidelines rather than generating a standard "fat" APK. 

### 1. Build Split APKs (For Local Testing & Direct Install)
By default, Flutter builds an APK that includes binaries for all device architectures (arm64, arm32, x86). This makes the file massive. You can tell Flutter to split them up so you only share the APK built for the specific device:

```bash
flutter build apk --split-per-abi
```
This generates 3 separate, highly-optimized APKs in `build/app/outputs/flutter-apk/`. You can pick `app-armeabi-v7a-release.apk` or `app-arm64-v8a-release.apk` for your phone, which are significantly smaller!

### 2. Strip Debug Symbols & Obfuscate
Protect your source code and reduce binary size by obfuscating and stripping debug information:
```bash
flutter build apk --split-per-abi --obfuscate --split-debug-info=./debug_info
```

### 3. Build AppBundle (For Google Play Store Release)
If you are planning to upload this app to the Google Play Store, **do not upload an APK**. Instead, build an App Bundle:

```bash
flutter build appbundle
```
Google Play takes the `.aab` file and automatically serves highly optimized, minimal APKs tailored specifically to whatever device the user is downloading from.

### 4. UI Dimensions & Assets
* **Dimensions:** You can globally scale all app widgets up or down by adjusting the `designSize` passed to `ScreenUtilInit` in `lib/main.dart`.
* **Assets:** For further size reduction, compress files in `assets/images` or convert `.png` images to `.webp`.
