# KitchenOS (SmartKitchen) 🍳

KitchenOS is an end-to-end IoT smart kitchen ecosystem that brings intelligence to your pantry. It pairs custom ESP32-based smart scales with a stunning, highly responsive Flutter application, all powered by a robust AWS Serverless backend. 

With KitchenOS, you can track real-time inventory, monitor your nutritional limits, get automated shopping lists, and receive push notifications when you're running low on crucial supplies or exceeding your weekly consumption goals.

---

## 🌟 Key Features

* **Real-Time Inventory Tracking:** Custom load cells instantly report weight changes. Watch your inventory levels update live on the dashboard via WebSockets.
* **Health & Limits Monitoring:** Set weekly consumption limits for specific items (like sugar or caffeine). Get notified immediately if you breach your limit.
* **Automated Shopping List:** Items dropping below 25% capacity are automatically added to an urgent shopping list.
* **Event Timeline:** Review every refill and cooking session in a detailed historical timeline.
* **Premium UI/UX:** Built with Flutter, featuring a breathtaking dark/light mode UI, glowing neon accents, glassmorphism cards, and fluid micro-animations.
* **Seamless Device Pairing:** Connect your ESP32 hardware via a captive portal and pair it to your app using a QR code flow.

---

## 🏗️ Architecture Stack

### 1. Frontend (Mobile App)
* **Framework:** Flutter (Dart)
* **State Management:** Provider
* **Theming:** Dynamic Light/Dark modes with custom gradient meshes and glassmorphic elements.
* **Location:** `/flutterapp`

### 2. Backend (AWS Serverless)
* **Infrastructure:** AWS SAM (`template.yaml`)
* **Compute:** AWS Lambda (`index.js`, `user.js` Node.js)
* **Database:** Amazon DynamoDB (Inventory, Activity, Devices, Connections, Settings)
* **Real-time Comms:** AWS API Gateway (WebSockets)
* **Push Notifications:** Firebase Cloud Messaging (FCM) via Admin SDK
* **Location:** `/aws`

### 3. Hardware (IoT Node)
* **Microcontroller:** ESP32
* **Sensors:** HX711 Load Cell Amplifiers
* **Connectivity:** AWS IoT Core (MQTT over TLS) + WiFiManager for provisioning
* **Location:** `/esp32codes`

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (latest)
- AWS CLI & AWS SAM CLI configured
- Arduino IDE (for ESP32 flashing)
- Firebase Project configured for Android/iOS push notifications

### 1. Backend Deployment (AWS)
1. Navigate to the `/aws` directory.
2. Ensure you have your Firebase Admin SDK JSON key saved in the `lambdas` folder.
3. Build and deploy using SAM:
   ```bash
   sam build
   sam deploy --guided
   ```
4. Note the output endpoints (API Gateway REST URL, WebSocket URL) and update them in your Flutter app's `api_client.dart`.

### 2. Hardware Flashing (ESP32)
1. Open `/esp32codes/main.ino` in Arduino IDE.
2. Install the necessary libraries (`HX711`, `PubSubClient`, `WiFiManager`, `ArduinoJson`).
3. Load your AWS IoT Certificates into the sketch.
4. Flash to your ESP32. Upon booting, it will broadcast a "KitchenOS Setup" WiFi network. Connect to it to provide your home WiFi credentials.

### 3. Mobile App (Flutter)
1. Navigate to the `/flutterapp` directory.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app on your preferred device or emulator:
   ```bash
   flutter run
   ```

---

## 🎨 Design Philosophy
KitchenOS abandons the "flat and boring" dashboard look. It utilizes glowing "orbs", deep background meshes, and translucent glass panels to make interacting with your pantry data feel incredibly futuristic and premium.

## 🔒 Security
- **Auth:** AWS Cognito handles user authentication via JWTs.
- **IoT Security:** Mutual TLS (mTLS) secures the MQTT connection between the ESP32 and AWS IoT Core.
- **Data Privacy:** All Lambda API endpoints verify the JWT `sub` and ensure users only interact with devices they explicitly own.
