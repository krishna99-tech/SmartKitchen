# KitchenOS: Enterprise Real-Time Smart Kitchen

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
graph TD
    %% Hardware Layer
    subgraph Edge_Hardware ["Edge Hardware (Dual ESP32)"]
        NodeA["Node A: Scales & UI<br/>(HX711 24-bit ADCs + ILI9341 Display)"]
        NodeB["Node B: Gateway<br/>(PIR Motion + Wi-Fi/mTLS + Passive Buzzer)"]
        NodeA <-->|"Serial2 UART (115200)"| NodeB
    end

    %% Ingestion & Provisioning Layer
    subgraph AWS_IoT_Core ["AWS IoT Core"]
        MQTTBroker["AWS IoT MQTT Broker (Port 8883)"]
        FleetProv["AWS IoT Fleet Provisioning<br/>(Claim Cert -> Template -> Permanent Cert)"]
        IoTRule["KitchenOS_Telemetry_Rule<br/>(kitchen/+/data)"]
        PresenceRule["KitchenOS_Presence_Rule<br/>($aws/events/presence/+/+)"]

        NodeB -->|"Fleet Claim & Provision"| FleetProv
        NodeB -->|"Publish Telemetry"| MQTTBroker
        MQTTBroker --> IoTRule
        MQTTBroker --> PresenceRule
    end

    %% Authentication Layer
    subgraph Auth_Layer ["Authentication (Amazon Cognito)"]
        UserPool["KitchenOS_Users<br/>(User Pool with Email Verification)"]
        AppClient["KitchenOS_Flutter_App<br/>(SRP & Password Auth)"]
        Groups["User Groups:<br/>Admins & Premium"]
        UserPool --- AppClient
        UserPool --- Groups
    end

    %% Serverless Compute Layer
    subgraph Serverless_Compute ["AWS Serverless Compute (Node.js 24.x)"]
        UnifiedLambda["KitchenOSUnifiedFunction<br/>(index.js: IoT + REST + AppSync)"]
        RemindersLambda["KitchenOSRemindersFunction<br/>(reminders.js: FCM + SES Reports)"]
        UserLambda["KitchenOSUserFunction<br/>(user.js: REST Settings & FCM Tokens)"]
        WSLambda["KitchenOSWebSocketFunction<br/>(ws.js: $connect / $disconnect / subscribe)"]

        IoTRule -->|"Trigger"| UnifiedLambda
        PresenceRule -->|"Trigger"| UnifiedLambda
    end

    %% API Layer
    subgraph API_Layer ["API & Interface Layer"]
        AppSyncAPI["AWS AppSync GraphQL API<br/>(Cognito User Pool Auth)"]
        RESTAPI["Amazon API Gateway REST API<br/>(/kitchenos/v1/)"]
        WSAPI["Amazon API Gateway WebSocket API<br/>(production stage)"]

        UnifiedLambda <-->|"Data Source & Direct Resolvers"| AppSyncAPI
        RESTAPI --> UserLambda
        RESTAPI --> UnifiedLambda
        WSAPI <--> WSLambda
        UnifiedLambda -->|"ManageConnections (PostToConnection)"| WSAPI
    end

    %% Database Layer
    subgraph DynamoDB ["Amazon DynamoDB (On-Demand PAY_PER_REQUEST)"]
        InvDB[("KitchenOS_Inventory<br/>(PK: deviceId, SK: material)")]
        ActDB[("KitchenOS_Activity<br/>(PK: deviceId, SK: timestamp)<br/>[GSI: MaterialIndex]")]
        DevDB[("KitchenOS_Devices<br/>(PK: deviceId)<br/>[GSI: OwnerIndex]")]
        ConnDB[("KitchenOS_Connections<br/>(PK: connectionId)<br/>[GSI: DeviceIdIndex]")]
        TokenDB[("KitchenOS_FcmTokens<br/>(PK: userId)")]
        SettingsDB[("KitchenOS_UserSettings<br/>(PK: userId)")]
        LogsDB[("KitchenOS_Logs<br/>(PK: deviceId, SK: timestamp)<br/>[TTL: ttl]")]
        SchedDB[("KitchenOS_ReportSchedules<br/>(PK: scheduleId)")]

        UnifiedLambda --> InvDB
        UnifiedLambda --> ActDB
        UnifiedLambda --> DevDB
        UnifiedLambda --> ConnDB
        UnifiedLambda --> LogsDB
        UnifiedLambda --> SchedDB
        AppSyncAPI -->|"Direct VTL Query"| ActDB

        UserLambda --> SettingsDB
        UserLambda --> TokenDB
        WSLambda --> ConnDB

        RemindersLambda --> TokenDB
        RemindersLambda --> DevDB
        RemindersLambda --> InvDB
        RemindersLambda --> ActDB
        RemindersLambda --> SettingsDB
        RemindersLambda --> SchedDB
    end

    %% Notification & Automation Layer
    subgraph Notification_Layer ["Notifications & Scheduled Automation"]
        EventBridge{{"Amazon EventBridge CRON<br/>• Morning (01:30 UTC / 07:00 IST)<br/>• Afternoon (06:30 UTC / 12:00 IST)<br/>• Dinner (14:00 UTC / 19:30 IST)<br/>• Freshness Check (10:00 UTC / 15:30 IST)<br/>• Weekly Review (18:00 UTC Sun / 23:30 IST)<br/>• Daily Report (18:30 UTC / 00:00 IST)"}}
        FCM["Firebase Cloud Messaging (FCM)<br/>(Admin SDK)"]
        SES["Amazon SES (us-east-1)<br/>(Daily Reports & Email Alerts)"]

        UnifiedLambda -->|"Async Invoke (Event)"| RemindersLambda
        EventBridge -->|"Scheduled Invocations"| RemindersLambda
        RemindersLambda --> FCM
        RemindersLambda --> SES
        UnifiedLambda --> SES
    end

    %% Client Layer
    subgraph Client_Layer ["Client Application"]
        FlutterApp["Flutter Mobile App (iOS / Android)"]

        FlutterApp <-->|"Auth (SRP / OAuth)"| UserPool
        FlutterApp <-->|"GraphQL Queries / Mutations / Subs"| AppSyncAPI
        FlutterApp <-->|"Live WebSocket Channel"| WSAPI
        FlutterApp -->|"Register FCM Token / Profile"| RESTAPI
        FCM -->|"Background Push Banners"| FlutterApp
        SES -->|"Scheduled PDF/CSV Reports"| UserEmail["User Email Inbox"]
    end
```

### Eraser.io Diagram Source

If you prefer visualizing in [Eraser.io](https://app.eraser.io/), copy and paste the following DSL syntax into an Eraser diagram:

```
// --- Enterprise Tier Definitions ---

Client & Consumer Tier [icon: smartphone, color: blue] {
  Mobile App (Flutter) [icon: smartphone]
  User Email Inbox [icon: mail]
}

Edge Appliance Tier [icon: hard-drive, color: purple] {
  IoT Edge Appliance [icon: cpu]
}

Ingestion & Fleet Security [icon: aws-iot-core, color: orange] {
  AWS IoT Core MQTT Broker [icon: aws-iot-core]
  Fleet Provisioning Engine [icon: shield]
  IoT Topic & Presence Rules [icon: refresh-cw]
}

Identity & Access Management [icon: aws-cognito, color: red] {
  Cognito User Pool [icon: aws-cognito]
  RBAC Groups (Admins & Premium) [icon: users]
}

API & Gateway Layer [icon: aws-api-gateway, color: pink] {
  AWS AppSync GraphQL API [icon: aws-appsync]
  API Gateway WebSocket API [icon: aws-api-gateway]
  API Gateway REST API [icon: globe]
}

Serverless Compute Layer [icon: aws-lambda, color: orange] {
  UnifiedFunction (index.js) [icon: aws-lambda]
  RemindersFunction (reminders.js) [icon: aws-lambda]
  UserFunction (user.js) [icon: aws-lambda]
  WebSocketFunction (ws.js) [icon: aws-lambda]
}

DynamoDB Data Layer [icon: aws-dynamodb, color: blue] {
  InventoryDB (KitchenOS_Inventory) [icon: aws-dynamodb]
  ActivityDB (KitchenOS_Activity) [icon: aws-dynamodb]
  DevicesDB (KitchenOS_Devices) [icon: aws-dynamodb]
  ConnectionsDB (KitchenOS_Connections) [icon: aws-dynamodb]
  FcmTokenDB (KitchenOS_FcmTokens) [icon: aws-dynamodb]
  UserSettingsDB (KitchenOS_UserSettings) [icon: aws-dynamodb]
  LogsDB (KitchenOS_Logs) [icon: aws-dynamodb]
  ReportSchedulesDB (KitchenOS_ReportSchedules) [icon: aws-dynamodb]
}

Automation & Notification Layer [icon: aws-eventbridge, color: green] {
  EventBridge CRON (6 Schedules) [icon: calendar]
  Firebase Cloud Messaging [icon: bell]
  Amazon SES [icon: mail]
}

// --- Data Flows & Relationships ---

// 1. Edge Ingestion & Control
IoT Edge Appliance > Fleet Provisioning Engine: Zero-Touch Claim & Cert Issuance
IoT Edge Appliance > AWS IoT Core MQTT Broker: mTLS Telemetry (kitchen/+/data)
AWS IoT Core MQTT Broker > IoT Topic & Presence Rules: Route Ingestion & Lifecycle Events
IoT Topic & Presence Rules > UnifiedFunction (index.js): Synchronous Event Invocation
UnifiedFunction (index.js) > IoT Edge Appliance: Downstream Commands (Acoustic / Visual Latches)

// 2. Authentication & Authorization
Mobile App (Flutter) > Cognito User Pool: SRP Authentication & JWT Exchange
Cognito User Pool > AWS AppSync GraphQL API: Authorize Scoped GraphQL Requests

// 3. API Ingress & Processing
Mobile App (Flutter) < > AWS AppSync GraphQL API: Queries, Mutations, Subscriptions
AWS AppSync GraphQL API < > UnifiedFunction (index.js): Lambda Resolvers (Business Logic)
AWS AppSync GraphQL API > ActivityDB (KitchenOS_Activity): Direct VTL Queries (MaterialIndex)

Mobile App (Flutter) < > API Gateway WebSocket API: Persistent Bi-Directional Stream
API Gateway WebSocket API < > WebSocketFunction (ws.js): Manage $connect / $disconnect / subscribe
Mobile App (Flutter) > API Gateway REST API: Register FCM Tokens & User Settings
API Gateway REST API > UserFunction (user.js): Process Settings & Profile Updates

// 4. Persistence & Event Orchestration
UnifiedFunction (index.js) > InventoryDB (KitchenOS_Inventory): Atomic Stock & Threshold Commits
UnifiedFunction (index.js) > ActivityDB (KitchenOS_Activity): Append Consumption / Refill Events
UnifiedFunction (index.js) > DevicesDB (KitchenOS_Devices): Device Registry & Status
UnifiedFunction (index.js) > ConnectionsDB (KitchenOS_Connections): Query Active Sessions (DeviceIdIndex)
UnifiedFunction (index.js) > LogsDB (KitchenOS_Logs): Diagnostic Audit Logging (TTL)
UnifiedFunction (index.js) > API Gateway WebSocket API: PostToConnection (<100ms Push Fan-Out)
UnifiedFunction (index.js) > RemindersFunction (reminders.js): Async Event Invoke (Threshold Alerts)
UnifiedFunction (index.js) > Amazon SES: Urgent Threshold Email Alerts

UserFunction (user.js) > UserSettingsDB (KitchenOS_UserSettings): Persist Preferences
UserFunction (user.js) > FcmTokenDB (KitchenOS_FcmTokens): Store Push Tokens
WebSocketFunction (ws.js) > ConnectionsDB (KitchenOS_Connections): Register / Deregister Sessions

// 5. Scheduled Automation & Client Delivery
EventBridge CRON (6 Schedules) > RemindersFunction (reminders.js): 6 Temporal Triggers (Meals, Expiry, Reports)
RemindersFunction (reminders.js) > FcmTokenDB (KitchenOS_FcmTokens): Fetch Device Push Tokens
RemindersFunction (reminders.js) > Firebase Cloud Messaging: Dispatch Push Notifications
Firebase Cloud Messaging > Mobile App (Flutter): Background Push Banners
API Gateway WebSocket API > Mobile App (Flutter): Real-Time Inventory Updates

RemindersFunction (reminders.js) > Amazon SES: Automated Daily CSV / Weekly PDF Generation
Amazon SES > User Email Inbox: Deliver Scheduled Consumption Reports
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
