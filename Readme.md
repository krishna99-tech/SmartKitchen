# Smart kitchen and inventory management platform

<p align="left">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" /></a>
  <a href="https://aws.amazon.com/lambda/"><img src="https://img.shields.io/badge/AWS%20Lambda-FF9900?style=for-the-badge&logo=awslambda&logoColor=white" alt="AWS Lambda" /></a>
  <a href="https://aws.amazon.com/iot-core/"><img src="https://img.shields.io/badge/AWS%20IoT%20Core-232F3E?style=for-the-badge&logo=amazonaws&logoColor=white" alt="AWS IoT Core" /></a>
  <a href="https://aws.amazon.com/appsync/"><img src="https://img.shields.io/badge/AWS%20AppSync-E7157B?style=for-the-badge&logo=awsamplify&logoColor=white" alt="AWS AppSync" /></a>
  <a href="https://aws.amazon.com/cognito/"><img src="https://img.shields.io/badge/AWS%20Cognito-DD344C?style=for-the-badge&logo=amazoncognito&logoColor=white" alt="AWS Cognito" /></a>
  <a href="https://aws.amazon.com/dynamodb/"><img src="https://img.shields.io/badge/Amazon%20DynamoDB-4053D6?style=for-the-badge&logo=amazondynamodb&logoColor=white" alt="DynamoDB" /></a>
  <a href="https://aws.amazon.com/ses/"><img src="https://img.shields.io/badge/Amazon%20SES-ED592F?style=for-the-badge&logo=amazonsimpleemailservice&logoColor=white" alt="Amazon SES" /></a>
  <a href="https://www.espressif.com/en/products/socs/esp32"><img src="https://img.shields.io/badge/ESP32-E7352C?style=for-the-badge&logo=espressif&logoColor=white" alt="ESP32" /></a>
  <a href="https://www.freertos.org/"><img src="https://img.shields.io/badge/FreeRTOS-00A98F?style=for-the-badge&logo=freertos&logoColor=white" alt="FreeRTOS" /></a>
  <a href="https://firebase.google.com/docs/cloud-messaging"><img src="https://img.shields.io/badge/Firebase%20FCM-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase" /></a>
  <a href="https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html"><img src="https://img.shields.io/badge/WebSockets-010101?style=for-the-badge&logo=socketdotio&logoColor=white" alt="WebSockets" /></a>
  <a href="https://pub.dev/packages/flutter_blue_plus"><img src="https://img.shields.io/badge/Bluetooth%20LE-0082FC?style=for-the-badge&logo=bluetooth&logoColor=white" alt="Bluetooth LE" /></a>
</p>

KitchenOS is a fully serverless, real-time smart kitchen ecosystem. It consists of custom modular ESP32 IoT hardware (multi-scale smart shelving), a resilient AWS serverless cloud backend, and a high-performance Flutter mobile application.

The platform tracks inventory and ingredient consumption in real-time, provides sub-second UI updates via API Gateway WebSockets, exposes a secure GraphQL API via AWS AppSync with Cognito authentication, automates fleet onboarding via AWS IoT Fleet Provisioning, and orchestrates scheduled meal reminders, weekly nutrition gamification, and automated PDF/CSV reports via Firebase Cloud Messaging (FCM) and Amazon Simple Email Service (SES).

> 💡 *Jump to the [🛠️ Full Technology Stack & Tools](#️-technology-stack--tools) section for package lists, configuration files, and deep links.*

---

## 🏗 Architecture Overview

KitchenOS is built on an enterprise-grade, event-driven serverless architecture designed to process IoT telemetry, execute cloud brain decision logic, and broadcast UI updates in under 100 milliseconds.

```mermaid
flowchart TD
    %% Edge Appliance Tier
    subgraph Edge ["Smart Kitchen Edge Appliance"]
        Sensors["Multi-Scale Load Sensors & Local Display"]
        Gateway["Microcontroller & Gateway"]
        Sensors <-->|"Local Serial Link"| Gateway
    end

    %% AWS Cloud Platform Tier
    subgraph Cloud ["AWS Cloud Platform (Serverless)"]
        Ingress["IoT & API Ingestion"]
        ComputeEngine["Backend Processing & Business Logic"]
        Database[("Inventory & Activity Storage")]
        NotificationEngine["Alerts & Automated Reports Service"]

        Ingress --> ComputeEngine
        ComputeEngine <--> Database
        ComputeEngine --> NotificationEngine
        ComputeEngine -.->|"Command Feedback"| Gateway
    end

    %% Client Layer
    subgraph Client ["Client & User Layer"]
        MobileApp["Mobile App (iOS / Android)"]
        UserEmail["User Email Inbox"]
    end

    %% High-Level Interactions
    Gateway -->|"Telemetry & Weight Changes"| Ingress
    ComputeEngine -->|"Real-Time Push Updates"| MobileApp
    MobileApp <-->|"User Management & Remote Controls"| Ingress
    NotificationEngine -->|"Push Notifications"| MobileApp
    NotificationEngine -->|"Scheduled PDF/CSV Reports"| UserEmail
```

### Eraser.io Diagram Source

If you prefer visualizing in [Eraser.io](https://app.eraser.io/), copy and paste the following simplified DSL syntax:

```
// --- High-Level Architecture ---

Client & User Layer [icon: smartphone, color: blue] {
  Mobile App [icon: smartphone]
  User Email Inbox [icon: mail]
}

Smart Edge Appliance [icon: hard-drive, color: purple] {
  Multi-Scale Sensors & Display [icon: cpu]
  Gateway Controller [icon: server]
}

AWS Cloud Platform [icon: cloud, color: orange] {
  IoT & API Ingestion [icon: aws-iot-core]
  Backend Processing & Logic [icon: aws-lambda]
  Inventory & Activity Storage [icon: aws-dynamodb]
  Alerts & Reports Service [icon: bell]
}

// --- High-Level Flows ---
Multi-Scale Sensors & Display < > Gateway Controller: Local Sensor Link
Gateway Controller > IoT & API Ingestion: Real-Time Telemetry
IoT & API Ingestion > Backend Processing & Logic: Event Ingestion
Backend Processing & Logic < > Inventory & Activity Storage: Read / Write State
Backend Processing & Logic > Alerts & Reports Service: Trigger Alerts & Reports
Backend Processing & Logic > Gateway Controller: Downstream Commands

Mobile App < > IoT & API Ingestion: User Auth & Remote Controls
Backend Processing & Logic > Mobile App: Sub-Second Live Updates
Alerts & Reports Service > Mobile App: System Push Notifications
Alerts & Reports Service > User Email Inbox: Scheduled Daily / Weekly Reports
```

---

## 🛠️ Technology Stack & Tools

KitchenOS is composed of three interconnected layers: **Embedded Edge Firmware**, **AWS Serverless Cloud**, and a **Flutter Cross-Platform Mobile Client**.

### Architecture at a Glance

| Layer | Primary Technologies | Key Capabilities |
| :--- | :--- | :--- |
| **Mobile Client** | [Flutter](https://flutter.dev) • [Dart](https://dart.dev) • [AWS Amplify](https://docs.amplify.aws/flutter/) • [Provider](https://pub.dev/packages/provider) | Real-time state updates, BLE provisioning, QR pairing, GraphQL queries/mutations, live charting |
| **Cloud Backend** | [AWS SAM](https://aws.amazon.com/serverless/sam/) • [AWS Lambda](https://aws.amazon.com/lambda/) • [Amazon DynamoDB](https://aws.amazon.com/dynamodb/) • [AWS AppSync](https://aws.amazon.com/appsync/) • [Amazon Cognito](https://aws.amazon.com/cognito/) | Sub-100ms event processing, GraphQL API, WebSocket fan-out, CRON notifications, SES reporting |
| **IoT & Ingestion** | [AWS IoT Core](https://aws.amazon.com/iot-core/) • [AWS IoT Fleet Provisioning](https://docs.aws.amazon.com/iot/latest/developerguide/provision-wo-cert.html) • [Amazon SES](https://aws.amazon.com/ses/) • [FCM](https://firebase.google.com/docs/cloud-messaging) | Mutual-TLS MQTT broker, device claims, presence tracking, automated email reports, background push notifications |
| **Edge Hardware** | [ESP32](https://www.espressif.com/en/products/socs/esp32) • [FreeRTOS](https://www.freertos.org/) • [Arduino Core](https://github.com/espressif/arduino-esp32) • [HX711](https://github.com/bogde/HX711) • [ILI9341](https://github.com/adafruit/Adafruit_ILI9341) | Dual-ESP32 architecture (Node A UI + Node B Net), in-place scooping detection (1.0g threshold), BLE GATT provisioning, mTLS encryption |

---

### Comprehensive Tooling & Framework Matrix

#### ☁️ Serverless Cloud Backend (AWS)

*Defined in [`aws/template.yaml`](aws/template.yaml), [`aws/package.json`](aws/package.json), and [`aws/schema.graphql`](aws/schema.graphql)*

* **Infrastructure as Code (IaC) & Deployment**:
  * [AWS SAM (Serverless Application Model)](https://aws.amazon.com/serverless/sam/) - Declarative IaC deployment for Lambda functions, DynamoDB tables, AppSync APIs, Cognito pools, and IoT Core rules.
  * [AWS CloudFormation](https://aws.amazon.com/cloudformation/) - Automated stack provisioning, drift detection, and state tracking.
* **Authentication & User Management**:
  * [Amazon Cognito User Pool](https://aws.amazon.com/cognito/) (`KitchenOS_Users`) - Secure user authentication with self-service registration, HTML verification emails, SRP (`ALLOW_USER_SRP_AUTH`), and refresh token rotation.
  * [Cognito App Client](https://aws.amazon.com/cognito/) (`KitchenOS_Flutter_App`) - Client credentials configuration with OAuth scopes and custom URI redirect schemes.
  * [Cognito User Groups](https://aws.amazon.com/cognito/) - Role-based authorization (`Admins` with Precedence 1, `Premium` with Precedence 10).
* **Compute & Serverless Microservices**:
  * [AWS Lambda](https://aws.amazon.com/lambda/) (Node.js 24.x runtime, unified memory and timeout optimization):
    * `index.js` (`KitchenOSUnifiedFunction`) - Master orchestrator: handles AWS IoT Core telemetry rules (`kitchen/+/data`), presence lifecycle events (`$aws/events/presence/+/+`), AppSync GraphQL queries & mutations, REST API routing, and WebSocket fan-out.
    * `reminders.js` (`KitchenOSRemindersFunction`) - Dedicated notification & report engine: dual-triggered by instant async events from `index.js` and 6 EventBridge CRON schedules. Houses Firebase Admin SDK messaging and Amazon SES PDF/CSV generation.
    * `user.js` (`KitchenOSUserFunction`) - Lightweight REST API handler for FCM device token registration and user profile settings.
    * `ws.js` (`KitchenOSWebSocketFunction`) - Connection lifecycle manager managing `$connect`, `$disconnect`, and `subscribe` routes on API Gateway.
* **Databases & Storage (Amazon DynamoDB)**:
  * 8 fully managed DynamoDB tables with on-demand capacity (`PAY_PER_REQUEST`) and continuous single-digit millisecond response times:
    * `KitchenOS_Devices` - Device registration, ownership, pairing status, and scale slot configuration. **GSI: `OwnerIndex`** (Partition key: `ownerId`).
    * `KitchenOS_Inventory` - Real-time ingredient levels, rolling daily/weekly consumption totals, capacities, and health limit flags. (Composite key: `deviceId` [HASH] + `material` [RANGE]).
    * `KitchenOS_Activity` - Immutable historical log of consumption, refill, and tare events. (Composite key: `deviceId` [HASH] + `timestamp` [RANGE]). **GSI: `MaterialIndex`** (Partition key: `material` [HASH] + `timestamp` [RANGE]).
    * `KitchenOS_Connections` - Active WebSocket connections for live client broadcasting. (Partition key: `connectionId` [HASH]). **GSI: `DeviceIdIndex`** (Partition key: `deviceId` [HASH]).
    * `KitchenOS_FcmTokens` - Push notification registration tokens mapped per user. (Partition key: `userId` [HASH]).
    * `KitchenOS_UserSettings` - User notification preferences, meal reminder windows, and gamification budgets. (Partition key: `userId` [HASH]).
    * `KitchenOS_Logs` - Ingestion audit logs with automated Time-To-Live expiration. (Composite key: `deviceId` [HASH] + `timestamp` [RANGE], TTL attribute: `ttl`).
    * `KitchenOS_ReportSchedules` - Automated email report configurations and schedule metadata. (Partition key: `scheduleId` [HASH]).
* **API & Interface Protocols**:
  * [AWS AppSync (GraphQL)](https://aws.amazon.com/appsync/) (`KitchenOS_AppSync`) - Managed GraphQL endpoint secured with Cognito User Pool authentication.
    * Resolvers connected to `UnifiedLambdaDataSource` for queries (`getInventoryStatus`, `getActivityTimeline`, `getDevices`, `getShoppingList`, `getPredictions`, `getInsights`, `getHealthMetrics`) and mutations (`triggerDeviceCommand`, `pairDevice`, `saveDeviceConfig`, `publishInventoryUpdate`, `publishDeviceAlert`, `publishShoppingListUpdate`).
    * Direct DynamoDB Resolver connected to `ActivityTableDataSource` executing direct VTL queries against `MaterialIndex` for `getMaterialAnalytics` with zero Lambda overhead.
  * [Amazon API Gateway (WebSocket API)](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-websocket-api.html) (`KitchenOS_WebSocket`) - Bi-directional real-time push channel delivering instant `<100ms` weight updates to active foreground mobile apps.
  * [Amazon API Gateway (REST API)](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-rest-api.html) - HTTPS endpoints for RESTful operations under `/kitchenos/v1/`.
* **Scheduled Automation & Messaging**:
  * [Amazon EventBridge](https://aws.amazon.com/eventbridge/) - Serverless scheduler running 6 automated maintenance and reminder schedules:
    * `MorningReminderSchedule` (`cron(30 1 * * ? *)` - 07:00 IST / 01:30 UTC): Morning breakfast meal prep reminder.
    * `AfternoonReminderSchedule` (`cron(30 6 * * ? *)` - 12:00 IST / 06:30 UTC): Lunch meal prep reminder.
    * `DinnerReminderSchedule` (`cron(30 14 * * ? *)` - 19:30 IST / 14:00 UTC): Dinner meal prep reminder.
    * `FreshnessCheckSchedule` (`cron(0 10 * * ? *)` - 15:30 IST / 10:00 UTC): Daily ingredient expiration and freshness review.
    * `WeeklyReviewSchedule` (`cron(0 18 ? * SUN *)` - 23:30 IST Sunday / 18:00 UTC): Weekly health review and gamified nutrition report.
    * `DailyReportSchedule` (`cron(30 18 * * ? *)` - Midnight IST / 18:30 UTC): Automated daily CSV/PDF inventory report generated and emailed via SES.
  * [Amazon Simple Email Service (SES)](https://aws.amazon.com/ses/) (`us-east-1`) - Production email service for automated daily consumption CSVs, PDF health summaries, and instant email alerts.
* **IoT Core & Security Infrastructure**:
  * [AWS IoT Core](https://aws.amazon.com/iot-core/) - High-throughput MQTT broker with mutual TLS (mTLS X.509) encryption.
  * [AWS IoT Topic Rules](https://docs.aws.amazon.com/iot/latest/developerguide/iot-rules.html):
    * `KitchenOS_Telemetry_Rule`: Evaluates `SELECT * FROM 'kitchen/+/data'` and invokes `KitchenOSUnifiedFunction`.
    * `KitchenOS_Presence_Rule`: Evaluates `SELECT clientId() as deviceId, eventType FROM '$aws/events/presence/+/+'` to track device online/offline lifecycle in real time.
  * [AWS IoT Fleet Provisioning](https://docs.aws.amazon.com/iot/latest/developerguide/provision-wo-cert.html): Zero-touch onboarding using claim certificates (`KitchenOS_Claim_Policy`), provisioning templates (`KitchenOSProvisioningTemplate`), and device certificate policies (`KitchenOS_Device_Policy` / `SmartScaleDevicePolicy`).
* **SDKs & Libraries**:
  * [AWS SDK for JavaScript v3](https://github.com/aws/aws-sdk-js-v3) (`@aws-sdk/client-dynamodb`, `@aws-sdk/lib-dynamodb`, `@aws-sdk/client-apigatewaymanagementapi`, `@aws-sdk/client-iot`, `@aws-sdk/client-iot-data-plane`, `@aws-sdk/client-lambda`, `@aws-sdk/client-ses`).
  * [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup) (`firebase-admin`) - High-priority push alerts and data messages.
  * [PDFKit](https://pdfkit.org/) - Programmatic vector PDF generation for automated weekly consumption and nutrition reports.

---

#### ⚡ Embedded Edge Hardware & Firmware (Dual ESP32)

*Defined in [`firmware/main_ble/Nodes/`](firmware/main_ble/Nodes)*

* **Dual-Microcontroller Architecture**:
  * **Node A (`KitchenOS_NodeA_UI`)**: Dedicated user interface and load cell controller running FreeRTOS. Manages 6-channel HX711 ADCs, 5-point median noise filtering, 1.0g universal in-place scooping detection, sub-1g micro-drift slew absorption, and the 2.8" ILI9341 SPI color display with anti-flicker screen latches.
  * **Node B (`KitchenOS_NodeB_Net`)**: Dedicated networking, security, and peripheral gateway running FreeRTOS. Manages PIR motion detection, BLE provisioning, hardware PWM passive buzzer patterns, Wi-Fi reconnection, and AWS IoT Core MQTT mTLS communication over TLS port 8883.
  * **Inter-ESP UART Link**: High-speed, non-blocking `Serial2` communication at 115,200 baud with defensive overflow ring guards and corrupted byte purging.
* **Storage & Memory Management**:
  * Persistent EEPROM storage for pairing state (`isPaired`), calibration factors, and tare offsets, enabling instant boot to `UI_CLOUD_SYNC` without screen hijacking.
  * `PartitionScheme=huge_app` (3MB APP / 1MB SPIFFS) accommodating BLE, Wi-Fi, and AWS TLS encryption on Node B.

---

#### 📱 Mobile Application (Flutter)

*Defined in [`flutterapp/pubspec.yaml`](flutterapp/pubspec.yaml)*

* **Core & Architecture**:
  * [Flutter SDK](https://flutter.dev/) (Dart 3.3+) - Cross-platform UI toolkit targeting iOS & Android.
  * [Provider](https://pub.dev/packages/provider) - Reactive state management and dependency injection across viewmodels and screens.
* **Authentication & Backend Integration**:
  * [AWS Amplify Flutter](https://docs.amplify.aws/flutter/) ([`amplify_flutter`](https://pub.dev/packages/amplify_flutter), [`amplify_auth_cognito`](https://pub.dev/packages/amplify_auth_cognito), [`amplify_authenticator`](https://pub.dev/packages/amplify_authenticator)) - AWS Cognito User Pool authentication, session management, and JWT lifecycle.
  * GraphQL client integration for AWS AppSync queries, mutations, and real-time subscriptions.
* **Hardware Onboarding & Connectivity**:
  * [flutter_blue_plus](https://pub.dev/packages/flutter_blue_plus) & [permission_handler](https://pub.dev/packages/permission_handler) - Bluetooth Low Energy (BLE) scanning, GATT service connection, and Wi-Fi credential provisioning to the ESP32.
  * [mobile_scanner](https://pub.dev/packages/mobile_scanner) - Native camera QR code scanner for rapid scale device onboarding.
* **Networking & Real-Time Streaming**:
  * [web_socket_channel](https://pub.dev/packages/web_socket_channel) - Persistent bi-directional WebSocket connection with AWS API Gateway for sub-second foreground updates.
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

## ⚙️ Core Components & Workflow

### 1. The Core Orchestrator ([`index.js`](aws/lambdas/index.js))

Triggered by the AWS IoT Core topic rule (`KitchenOS_Telemetry_Rule`), AWS AppSync GraphQL resolvers, and API Gateway REST endpoints:

1. **Universal Production Detection:** Analyzes weight changes against the universal **$1.0\text{g}$** in-place scooping threshold (and **$2.0\text{g}$** refill threshold), capturing fine spices, sugar, and bulk oils without requiring manual user categorization.
2. **Unattended Presence Bypass:** If a shift $\ge 1.0\text{g}$ occurs while the PIR motion sensor is quiet (`occupied: false`), the event is tagged with `isUnattended: true` in the audit log, but is **never dropped or delayed**, guaranteeing instant `<1s` ingestion.
3. **Atomic DynamoDB Commits:** Updates `KitchenOS_Inventory` (weights, daily/weekly metrics, rolling health limits) with optimistic concurrency versioning, and appends the detailed record to `KitchenOS_Activity`.
4. **Sub-Second Fan-Out:** Queries `KitchenOS_Connections` via `DeviceIdIndex` and pushes the updated inventory state directly to connected Flutter clients via API Gateway WebSockets.
5. **Hardware Feedback Loop:** Publishes targeted MQTT commands back to `kitchen/{deviceId}/commands` with explicit `isNewConsumption` flags, triggering Tone 1 buzzer alerts if weekly limits are breached and driving the shelf screen without display flicker.

### 2. Push Notifications & Scheduled Reports ([`reminders.js`](aws/lambdas/reminders.js))

The dedicated notification and automation engine:

* **Instant Alerts:** Triggered asynchronously (`InvocationType: 'Event'`) by `index.js` to dispatch urgent FCM push notifications for low inventory stock or weekly health budget breaches.
* **6 EventBridge Schedules:** Automatically fires at configured time windows:
  * Morning (07:00 IST), Afternoon (12:00 IST), and Dinner (19:30 IST) meal preparation reminders.
  * Freshness check (15:30 IST) monitoring ingredient longevity.
  * Sunday evening weekly nutrition gamification review (23:30 IST).
  * Midnight daily report (00:00 IST) compiling CSV attachments and emailing users via Amazon SES (`us-east-1`).

### 3. WebSocket Lifecycle Management ([`ws.js`](aws/lambdas/ws.js))

Handles the `$connect`, `$disconnect`, `$default`, and `subscribe` routes from the API Gateway WebSocket API:
* Registers active client `connectionId`s with device associations in `KitchenOS_Connections`.
* Automatically purges stale or dropped connection IDs upon client disconnection to maintain high-throughput broadcasting efficiency.

### 4. User API ([`user.js`](aws/lambdas/user.js))

RESTful microservice running on AWS Lambda:
* Manages user configuration profiles, custom meal reminder preferences, and notification channels in `KitchenOS_UserSettings`.
* Securely registers and updates FCM device tokens in `KitchenOS_FcmTokens` upon login or token refresh.

---

## 🚀 Scalability & Reliability Notes

This architecture is engineered for commercial production scale:
* **Zero Polling:** 100% push-driven event stream from load cells to mobile screens.
* **Sub-Second Latency:** In-place scooping detection to live mobile UI update in $\approx 2.5 - 3.0$ seconds total round-trip.
* **High Availability & Fault Isolation:** Unattended presence gates, non-blocking FreeRTOS queues, and independent dual-microcontroller architecture ensure physical scales function continuously even during router or internet outages.
* **On-Demand Elasticity:** DynamoDB tables use `PAY_PER_REQUEST` billing with automatic horizontal scaling, zero pre-provisioned bottlenecks, and automated TTL log cleanup.
