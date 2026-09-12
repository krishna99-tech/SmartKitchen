# KitchenOS: Enterprise Real-Time Smart Kitchen

<p align="left">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" /></a>
  <a href="https://aws.amazon.com/lambda/"><img src="https://img.shields.io/badge/AWS%20Lambda-FF9900?style=for-the-badge&logo=awslambda&logoColor=white" alt="AWS Lambda" /></a>
  <a href="https://aws.amazon.com/iot-core/"><img src="https://img.shields.io/badge/AWS%20IoT%20Core-232F3E?style=for-the-badge&logo=amazonaws&logoColor=white" alt="AWS IoT Core" /></a>
  <a href="https://aws.amazon.com/dynamodb/"><img src="https://img.shields.io/badge/Amazon%20DynamoDB-4053D6?style=for-the-badge&logo=amazondynamodb&logoColor=white" alt="DynamoDB" /></a>
  <a href="https://www.espressif.com/en/products/socs/esp32"><img src="https://img.shields.io/badge/ESP32-E7352C?style=for-the-badge&logo=espressif&logoColor=white" alt="ESP32" /></a>
  <a href="https://www.freertos.org/"><img src="https://img.shields.io/badge/FreeRTOS-00A98F?style=for-the-badge&logo=freertos&logoColor=white" alt="FreeRTOS" /></a>
  <a href="https://firebase.google.com/docs/cloud-messaging"><img src="https://img.shields.io/badge/Firebase%20FCM-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase" /></a>
  <a href="https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html"><img src="https://img.shields.io/badge/WebSockets-010101?style=for-the-badge&logo=socketdotio&logoColor=white" alt="WebSockets" /></a>
  <a href="https://pub.dev/packages/flutter_blue_plus"><img src="https://img.shields.io/badge/Bluetooth%20LE-0082FC?style=for-the-badge&logo=bluetooth&logoColor=white" alt="Bluetooth LE" /></a>
</p>

KitchenOS is a fully serverless, real-time smart kitchen ecosystem. It consists of custom ESP32 IoT hardware (smart scales), a highly scalable AWS serverless backend, and a real-time Flutter mobile application. 

The system tracks ingredient consumption in real-time, provides instant UI updates via WebSockets, and pushes alerts and scheduled reminders via Firebase Cloud Messaging (FCM).

> 💡 *Jump to the [🛠️ Full Technology Stack & Tools](#️-technology-stack--tools) section for package lists, configuration files, and deep links.*

---

## 🏗 Architecture Overview

KitchenOS is built on an enterprise-grade event-driven architecture, designed to process IoT telemetry and deliver UI updates in under 100 milliseconds.

```mermaid
graph TD
    %% Hardware Layer
    subgraph Edge_Hardware ["Edge Hardware"]
        ESP32["ESP32 Smart Scale"]
        HX711["HX711 Load Cell"]
        HX711 -->|"Weight Data"| ESP32
    end

    %% Ingestion Layer
    subgraph AWS_IoT_Core ["AWS IoT Core"]
        MQTTBroker["AWS IoT MQTT Broker"]
        IoTRule["IoT Topic Rule"]
        ESP32 -->|"Publish (kitchen/+/data)"| MQTTBroker
        MQTTBroker --> IoTRule
    end

    %% Processing Layer (Microservices)
    subgraph Serverless_Compute ["AWS Serverless Compute (Lambdas)"]
        UnifiedLambda["KitchenOSUnifiedFunction<br/>(index.js)"]
        RemindersLambda["KitchenOSRemindersFunction<br/>(reminders.js)"]
        UserLambda["KitchenOSUserFunction<br/>(user.js)"]
        WSLambda["KitchenOSWsFunction<br/>(ws.js)"]
        
        IoTRule -->|"Trigger"| UnifiedLambda
    end

    %% Database Layer
    subgraph DynamoDB ["Amazon DynamoDB"]
        InvDB[("Inventory")]
        ActDB[("Activity")]
        ConnDB[("Connections")]
        TokenDB[("FCM Tokens")]
        DevDB[("Devices")]
        
        UnifiedLambda -->|"Read/Write"| InvDB
        UnifiedLambda -->|"Write"| ActDB
        UnifiedLambda -->|"Query"| ConnDB
        
        RemindersLambda -->|"Read"| TokenDB
        RemindersLambda -->|"Read"| DevDB
    end

    %% API Layer
    subgraph API_Gateway ["API Gateway"]
        RESTAPI["REST API"]
        WSAPI["WebSocket API"]
        
        RESTAPI --> UserLambda
        WSAPI <-->|"$connect / $disconnect"| WSLambda
        UnifiedLambda -->|"PostToConnection"| WSAPI
    end

    %% Notification Layer
    subgraph Notification_Layer ["Notifications"]
        EventBridge{{"EventBridge<br/>CRON"}}
        FCM["Firebase Cloud Messaging"]
        
        UnifiedLambda -->|"Async Invoke"| RemindersLambda
        EventBridge -->|"Scheduled Trigger"| RemindersLambda
        RemindersLambda -->|"Admin SDK"| FCM
    end

    %% Client Layer
    subgraph Client_Layer ["Client App"]
        FlutterApp["Flutter Mobile App"]
        
        WSAPI -->|"Live UI Updates"| FlutterApp
        FCM -->|"Background Pushes"| FlutterApp
        FlutterApp -->|"Register Token"| RESTAPI
    end
```

### Eraser.io Diagram Source
If you prefer visualizing in [Eraser.io](https://app.eraser.io/), you can copy and paste the following DSL syntax into an Eraser diagram:

```
ESP32 Smart Scale [icon: cpu]
AWS IoT Core [icon: aws-iot-core]
AWS API Gateway [icon: aws-api-gateway]
Amazon EventBridge [icon: aws-eventbridge]
Firebase Cloud Messaging [icon: firebase]
Flutter App [icon: smartphone]

AWS Serverless [icon: aws-lambda] {
  Microservices {
    UnifiedFunction (index.js) [icon: aws-lambda]
    RemindersFunction (reminders.js) [icon: aws-lambda]
    UserFunction (user.js) [icon: aws-lambda]
    WsFunction (ws.js) [icon: aws-lambda]
  }
}

DynamoDB Data Layer [icon: aws-dynamodb] {
  Tables {
    InventoryDB [icon: aws-dynamodb]
    ActivityDB [icon: aws-dynamodb]
    ConnectionsDB [icon: aws-dynamodb]
    FcmTokenDB [icon: aws-dynamodb]
  }
}

// Data Flow & Relationships
ESP32 Smart Scale > AWS IoT Core: MQTT Publish
AWS IoT Core > UnifiedFunction (index.js): IoT Rule Trigger

AWS API Gateway < > WsFunction (ws.js): $connect / $disconnect
AWS API Gateway > UserFunction (user.js): REST API

UnifiedFunction (index.js) > InventoryDB: Read/Write
UnifiedFunction (index.js) > ActivityDB: Write
UnifiedFunction (index.js) > ConnectionsDB: Query
UnifiedFunction (index.js) > AWS API Gateway: PostToConnection
UnifiedFunction (index.js) > RemindersFunction (reminders.js): Async Invoke

Amazon EventBridge > RemindersFunction (reminders.js): CRON Trigger
RemindersFunction (reminders.js) > FcmTokenDB: Read
RemindersFunction (reminders.js) > Firebase Cloud Messaging: Push Notification

AWS API Gateway > Flutter App: Live WebSockets
Firebase Cloud Messaging > Flutter App: Background Pushes
Flutter App > AWS API Gateway: Register FCM Token
```

---

## 🛠️ Technology Stack & Tools

KitchenOS is composed of three interconnected layers: **Embedded Edge Firmware**, **AWS Serverless Cloud**, and a **Flutter Cross-Platform Mobile Client**.

### Architecture at a Glance

| Layer | Primary Technologies | Key Capabilities |
| :--- | :--- | :--- |
| **Mobile Client** | [Flutter](https://flutter.dev) • [Dart](https://dart.dev) • [AWS Amplify](https://docs.amplify.aws/flutter/) • [Provider](https://pub.dev/packages/provider) | Real-time state updates, BLE provisioning, QR pairing, live charting |
| **Cloud Backend** | [AWS SAM](https://aws.amazon.com/serverless/sam/) • [AWS Lambda](https://aws.amazon.com/lambda/) • [Amazon DynamoDB](https://aws.amazon.com/dynamodb/) • [API Gateway](https://aws.amazon.com/api-gateway/) | Sub-100ms event processing, WebSocket fan-out, CRON notifications |
| **IoT & Ingestion** | [AWS IoT Core](https://aws.amazon.com/iot-core/) • [AWS Fleet Provisioning](https://docs.aws.amazon.com/iot/latest/developerguide/provision-wo-cert.html) • [FCM](https://firebase.google.com/docs/cloud-messaging) | Mutual-TLS MQTT broker, device claims, background push notifications |
| **Edge Hardware** | [ESP32](https://www.espressif.com/en/products/socs/esp32) • [FreeRTOS](https://www.freertos.org/) • [Arduino Core](https://github.com/espressif/arduino-esp32) • [HX711](https://github.com/bogde/HX711) • [SSD1306](https://github.com/adafruit/Adafruit_SSD1306) | Dual-core computing, delta-filtering, BLE GATT service, mTLS encryption |

---

### Comprehensive Tooling & Framework Matrix

#### 📱 Mobile Application (Flutter)
*Defined in [`flutterapp/pubspec.yaml`](flutterapp/pubspec.yaml)*

* **Core & Architecture**:
  * [Flutter SDK](https://flutter.dev/) (Dart 3.3+) - Cross-platform UI toolkit targeting iOS & Android.
  * [Provider](https://pub.dev/packages/provider) - Reactive state management and dependency injection across viewmodels and screens.
* **Authentication & Backend Integration**:
  * [AWS Amplify Flutter](https://docs.amplify.aws/flutter/) ([`amplify_flutter`](https://pub.dev/packages/amplify_flutter), [`amplify_auth_cognito`](https://pub.dev/packages/amplify_auth_cognito), [`amplify_authenticator`](https://pub.dev/packages/amplify_authenticator)) - AWS Cognito User Pool authentication, token lifecycle, and session management.
* **Hardware Onboarding & Device Connectivity**:
  * [flutter_blue_plus](https://pub.dev/packages/flutter_blue_plus) & [permission_handler](https://pub.dev/packages/permission_handler) - Bluetooth Low Energy (BLE) scanning, GATT service connection, and Wi-Fi credential provisioning to the ESP32.
  * [mobile_scanner](https://pub.dev/packages/mobile_scanner) - Native camera QR code scanner for pairing scale devices.
* **Networking & Real-Time Streaming**:
  * [web_socket_channel](https://pub.dev/packages/web_socket_channel) - Persistent bi-directional WebSocket connection with AWS API Gateway.
  * [http](https://pub.dev/packages/http) & [retry](https://pub.dev/packages/retry) - REST API communication with automated exponential backoff.
* **Push Notifications**:
  * [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging) ([`firebase_core`](https://pub.dev/packages/firebase_core), [`firebase_messaging`](https://pub.dev/packages/firebase_messaging)) - OS-level background alerts and reminders.
  * [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) - Foreground banners and rich notification dispatching.
* **UI, Analytics & Theming**:
  * [fl_chart](https://pub.dev/packages/fl_chart) - Interactive consumption graphs, telemetry analytics, and nutrition charts.
  * [flex_color_scheme](https://pub.dev/packages/flex_color_scheme) & [google_fonts](https://pub.dev/packages/google_fonts) - Premium modern design tokens and dynamic typography.
  * [flutter_animate](https://pub.dev/packages/flutter_animate) & [glassmorphism](https://pub.dev/packages/glassmorphism) - Micro-interactions and frosted-glass UI styling.
  * [flutter_screenutil](https://pub.dev/packages/flutter_screenutil) - Responsive layout adaptation across screen sizes.
* **Storage & Environment Security**:
  * [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) - Hardware-backed encrypted storage (Keychain / KeyStore).
  * [shared_preferences](https://pub.dev/packages/shared_preferences) & [flutter_dotenv](https://pub.dev/packages/flutter_dotenv) - Local configuration persistence and environment secrets.

---

#### ☁️ Serverless Cloud Backend (AWS)
*Defined in [`aws/template.yaml`](aws/template.yaml) and [`aws/package.json`](aws/package.json)*

* **Infrastructure as Code (IaC) & Deployment**:
  * [AWS SAM (Serverless Application Model)](https://aws.amazon.com/serverless/sam/) - Declarative IaC deployment for Lambda functions, DynamoDB tables, and API Gateway.
  * [AWS CloudFormation](https://aws.amazon.com/cloudformation/) - Automated resource provisioning and state tracking.
* **Compute & Microservices**:
  * [AWS Lambda](https://aws.amazon.com/lambda/) (Node.js runtime) - Serverless microservices:
    * `index.js` - Real-time IoT event orchestrator & WebSocket fan-out.
    * `reminders.js` - Push notification dispatcher (dual-triggered by IoT events & EventBridge).
    * `user.js` - REST API handler for FCM token registration and user profile data.
    * `ws.js` - WebSocket lifecycle manager (`$connect` and `$disconnect` connection state).
    * `analytics.js` - Historical consumption aggregation.
* **Databases & Data Layer**:
  * [Amazon DynamoDB](https://aws.amazon.com/dynamodb/) - Fully managed NoSQL database with Global Secondary Indexes (`DeviceIdIndex` on the `Connections` table) delivering single-digit millisecond latency.
* **API & Event Orchestration**:
  * [Amazon API Gateway (WebSocket API)](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html) - Live two-way WebSocket communication with mobile clients.
  * [Amazon API Gateway (REST API)](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-rest-api.html) - HTTPS REST endpoints.
  * [Amazon EventBridge](https://aws.amazon.com/eventbridge/) - Serverless event bus with CRON scheduling for proactive meal reminders and health reviews.
* **IoT Core & Security**:
  * [AWS IoT Core](https://aws.amazon.com/iot-core/) - Scalable MQTT broker handling device telemetry with mutual TLS (mTLS X.509) authentication.
  * [AWS IoT Fleet Provisioning](https://docs.aws.amazon.com/iot/latest/developerguide/provision-wo-cert.html) - Zero-touch device provisioning using temporary claim certificates.
* **SDKs & Libraries**:
  * [AWS SDK for JavaScript v3](https://github.com/aws/aws-sdk-js-v3) - Modular AWS service clients (`@aws-sdk/client-dynamodb`, `@aws-sdk/lib-dynamodb`, `@aws-sdk/client-apigatewaymanagementapi`, `@aws-sdk/client-iot`, `@aws-sdk/client-lambda`).
  * [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup) (`firebase-admin`) - Server-side FCM token messaging.

---

#### ⚡ Embedded Edge Hardware & Firmware (ESP32)
*Defined in [`firmware/main_ble/KitchenOS_main`](firmware/main_ble/KitchenOS_main)*

* **Microcontroller & Real-Time Kernel**:
  * [Espressif ESP32](https://www.espressif.com/en/products/socs/esp32) - 32-bit Xtensa dual-core LX6 processor running at 240MHz.
  * [FreeRTOS](https://www.freertos.org/) - Multitasking kernel pinning sensor reading to Core 1 and network tasks to Core 0.
  * [Arduino Core for ESP32](https://github.com/espressif/arduino-esp32) - Embedded C/C++ firmware framework.
* **Sensors & Display**:
  * [HX711 ADC](https://github.com/bogde/HX711) - 24-bit analog-to-digital converter designed for high-precision weigh scales.
  * [SSD1306 I2C OLED](https://github.com/adafruit/Adafruit_SSD1306) (0.96") - Low-power graphical display showing live weight, network state, and pairing QR codes.
* **Connectivity & Communication Protocols**:
  * [BLE (Bluetooth Low Energy)](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/api-reference/bluetooth/esp_gap_ble.html) - GATT server enabling mobile apps to scan, connect, and provision local Wi-Fi credentials over Bluetooth.
  * [MQTT over mTLS (Port 8883)](https://pubsubclient.knolleary.net/) - Encrypted telemetry transport using `WiFiClientSecure` and `PubSubClient`.
  * [SNTP](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/api-reference/system/system_time.html) - Network time protocol synchronization for accurate Unix timestamping at the edge.
* **Storage & Memory Management**:
  * [ESP32 NVS (Non-Volatile Storage / Preferences)](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/api-reference/storage/nvs_flash.html) - Flash storage for Wi-Fi credentials, calibration factors, and device identities.
  * [ArduinoJson](https://arduinojson.org/) - Efficient embedded JSON serialization and parsing.
  * [Custom Flash Partition Table (`partitions.csv`)](firmware/main_ble/KitchenOS_main/partitions.csv) - Optimized flash memory allocation for OTA app updates and persistent storage.

---

## ⚙️ Core Components & Workflow

### 1. ESP32 Hardware ([`KitchenOS_main.ino`](firmware/main_ble/KitchenOS_main/KitchenOS_main.ino))
The edge device is designed to be bandwidth-efficient. It does not stream raw weight data blindly.
*   **Dual-Core Execution:** Sensor reading runs on Core 1; Network processing runs on Core 0 via [FreeRTOS](https://www.freertos.org/).
*   **Edge Filtering:** The ESP32 constantly reads the [HX711](https://github.com/bogde/HX711) sensor but uses a debounce and stability filter. It calculates the `delta` and only queues an MQTT message if the weight changes by **>3.0 grams**.
*   **24/7 Resilience:** It constantly checks `WiFi.status()` and MQTT connectivity, automatically reconnecting and resyncing [SNTP](https://docs.espressif.com/projects/esp-idf/en/latest/esp32/api-reference/system/system_time.html) time upon failure without dropping local events.

### 2. The Core Orchestrator ([`index.js`](aws/lambdas/index.js))
When the ESP32 publishes an MQTT event, the [AWS IoT Topic Rule](https://docs.aws.amazon.com/iot/latest/developerguide/iot-rules.html) triggers the **UnifiedFunction** ([`aws/lambdas/index.js`](aws/lambdas/index.js)).
1.  **Fast Ingestion:** Calculates whether the event was a `consumption`, `refill`, or `tare`.
2.  **Parallel Database Writes:** Uses `Promise.all()` to write the updated weight/health limits to the **Inventory Table** and logs the action to the **Activity Table** simultaneously (taking ~20-30ms) via [DynamoDB DocumentClient](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/Package/-aws-sdk-lib-dynamodb/).
3.  **Real-Time Fan-Out:** Queries the **Connections Table** using a lightning-fast Global Secondary Index (`DeviceIdIndex`) and pushes the live updated weights directly to the Flutter app via [API Gateway WebSockets](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html).
4.  **Async Decoupling:** Instead of waiting for Firebase pushes to send, it fires an asynchronous `InvocationType: 'Event'` to [`reminders.js`](aws/lambdas/reminders.js) and immediately returns success.

### 3. Push Notifications & Reminders ([`reminders.js`](aws/lambdas/reminders.js))
This Lambda handles the heavy lifting of talking to Google's [Firebase Cloud Messaging (FCM)](https://firebase.google.com/docs/cloud-messaging) servers via the [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup). It has a **Dual-Trigger** architecture:
*   **Instant Trigger:** Woken up instantly by [`index.js`](aws/lambdas/index.js) to send real-time alerts (e.g., Low Stock, Health Breach).
*   **EventBridge CRON Trigger:** Woken up by [Amazon EventBridge](https://aws.amazon.com/eventbridge/) schedules to proactively send Meal Prep reminders (Morning, Afternoon, Dinner) and Weekly Health Reviews, completely independent of device activity.

### 4. WebSocket Lifecycle ([`ws.js`](aws/lambdas/ws.js))
Handles the `$connect` and `$disconnect` routes from [API Gateway](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html). When a user opens the Flutter app, it saves their `connectionId` and `deviceId` into the **Connections Table** so [`index.js`](aws/lambdas/index.js) knows exactly where to route the live updates.

### 5. User API ([`user.js`](aws/lambdas/user.js))
A REST API running on [AWS Lambda](https://aws.amazon.com/lambda/) that handles HTTP `POST` and `GET` requests from the Flutter app. Its primary role is to accept the user's secure FCM token (generated by their phone) and save it to the **FCM Tokens Table** so [`reminders.js`](aws/lambdas/reminders.js) knows where to send background notifications.

---

## 📱 Mobile App ([Flutter](https://flutter.dev))
Defined in [`flutterapp/lib/main.dart`](flutterapp/lib/main.dart), the frontend consumes this serverless architecture through two channels:
1.  **WebSockets (Foreground):** When the app is open, it maintains a live [WebSocket channel](https://pub.dev/packages/web_socket_channel). When you scoop an ingredient, the screen updates instantly with smooth animations via local `StreamController` broadcasts and [Provider](https://pub.dev/packages/provider).
2.  **Firebase (Background):** When the app is closed/killed, the WebSocket drops. [Firebase Cloud Messaging](https://pub.dev/packages/firebase_messaging) acts as the fallback, waking up the phone OS to display system banner notifications for critical alerts.

## 🚀 Scalability Notes
This architecture mirrors enterprise IoT production environments:
*   **No Polling:** Completely event-driven push model.
*   **Microsecond Lookups:** Utilizing DynamoDB Global Secondary Indexes (GSIs).
*   **Asynchronous Processing:** Heavy external API calls (Firebase) are decoupled from the fast-path ingestion pipeline.
