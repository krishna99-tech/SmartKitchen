# KitchenOS: Enterprise Real-Time Smart Kitchen

KitchenOS is a fully serverless, real-time smart kitchen ecosystem. It consists of custom ESP32 IoT hardware (smart scales), a highly scalable AWS serverless backend, and a real-time Flutter mobile application. 

The system tracks ingredient consumption in real-time, provides instant UI updates via WebSockets, and pushes alerts and scheduled reminders via Firebase Cloud Messaging (FCM).

---

## 🏗 Architecture Overview

KitchenOS is built on an enterprise-grade event-driven architecture, designed to process IoT telemetry and deliver UI updates in under 100 milliseconds.

```mermaid
graph TD
    %% Hardware Layer
    subgraph Edge Hardware
        ESP32[ESP32 Smart Scale]
        HX711[HX711 Load Cell]
        HX711 -- Weight Data --> ESP32
    end

    %% Ingestion Layer
    subgraph AWS IoT Core
        MQTTBroker[AWS IoT MQTT Broker]
        IoTRule[IoT Topic Rule]
        ESP32 -- "Publish (kitchen/+/data)" --> MQTTBroker
        MQTTBroker --> IoTRule
    end

    %% Processing Layer (Microservices)
    subgraph AWS Serverless Compute (Lambdas)
        UnifiedLambda(KitchenOSUnifiedFunction\nindex.js)
        RemindersLambda(KitchenOSRemindersFunction\nreminders.js)
        UserLambda(KitchenOSUserFunction\nuser.js)
        WSLambda(KitchenOSWsFunction\nws.js)
        
        IoTRule -- "Trigger" --> UnifiedLambda
    end

    %% Database Layer
    subgraph Amazon DynamoDB
        InvDB[(Inventory)]
        ActDB[(Activity)]
        ConnDB[(Connections)]
        TokenDB[(FCM Tokens)]
        DevDB[(Devices)]
        
        UnifiedLambda -- "Read/Write" --> InvDB
        UnifiedLambda -- "Write" --> ActDB
        UnifiedLambda -- "Query" --> ConnDB
        
        RemindersLambda -- "Read" --> TokenDB
        RemindersLambda -- "Read" --> DevDB
    end

    %% API Layer
    subgraph API Gateway
        RESTAPI[REST API]
        WSAPI[WebSocket API]
        
        RESTAPI --> UserLambda
        WSAPI -- "$connect / $disconnect" --> WSLambda
        UnifiedLambda -- "PostToConnection" --> WSAPI
    end

    %% Notification Layer
    subgraph Notifications
        EventBridge((EventBridge\nCRON))
        FCM[Firebase Cloud Messaging]
        
        UnifiedLambda -- "Async Invoke" --> RemindersLambda
        EventBridge -- "Scheduled Trigger" --> RemindersLambda
        RemindersLambda -- "Admin SDK" --> FCM
    end

    %% Client Layer
    subgraph Client App
        FlutterApp[Flutter Mobile App]
        
        WSAPI -- "Live UI Updates" --> FlutterApp
        FCM -- "Background Pushes" --> FlutterApp
        FlutterApp -- "Register Token" --> RESTAPI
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

## ⚙️ Core Components & Workflow

### 1. ESP32 Hardware (`main.ino`)
The edge device is designed to be bandwidth-efficient. It does not stream raw weight data blindly.
*   **Dual-Core Execution:** Sensor reading runs on Core 1; Network processing runs on Core 0.
*   **Edge Filtering:** The ESP32 constantly reads the HX711 sensor but uses a debounce and stability filter. It calculates the `delta` and only queues an MQTT message if the weight changes by **>3.0 grams**.
*   **24/7 Resilience:** It constantly checks `WiFi.status()` and MQTT connectivity, automatically reconnecting and resyncing NTP time upon failure without dropping local events.

### 2. The Core Orchestrator (`index.js`)
When the ESP32 publishes an MQTT event, the AWS IoT Rule triggers the **UnifiedFunction** (`index.js`).
1.  **Fast Ingestion:** Calculates whether the event was a `consumption`, `refill`, or `tare`.
2.  **Parallel Database Writes:** Uses `Promise.all()` to write the updated weight/health limits to the **Inventory Table** and logs the action to the **Activity Table** simultaneously (taking ~20-30ms).
3.  **Real-Time Fan-Out:** Queries the **Connections Table** using a lightning-fast Global Secondary Index (`DeviceIdIndex`) and pushes the live updated weights directly to the Flutter app via **API Gateway WebSockets**.
4.  **Async Decoupling:** Instead of waiting for Firebase pushes to send, it fires an asynchronous `InvocationType: 'Event'` to `reminders.js` and immediately returns success.

### 3. Push Notifications & Reminders (`reminders.js`)
This lambda handles the heavy lifting of talking to Google's Firebase servers. It has a **Dual-Trigger** architecture:
*   **Instant Trigger:** Woken up instantly by `index.js` to send real-time alerts (e.g., Low Stock, Health Breach).
*   **EventBridge CRON Trigger:** Woken up by Amazon EventBridge schedules to proactively send Meal Prep reminders (Morning, Afternoon, Dinner) and Weekly Health Reviews, completely independent of device activity.

### 4. WebSocket Lifecycle (`ws.js`)
Handles the `$connect` and `$disconnect` routes from API Gateway. When a user opens the Flutter app, it saves their `connectionId` and `deviceId` into the **Connections Table** so `index.js` knows exactly where to route the live updates.

### 5. User API (`user.js`)
A REST API that handles HTTP `POST` and `GET` requests from the Flutter app. Its primary role is to accept the user's secure FCM token (generated by their phone) and save it to the **FCM Tokens Table** so `reminders.js` knows where to send background notifications.

---

## 📱 Mobile App (Flutter)
The frontend consumes this serverless architecture through two channels:
1.  **WebSockets (Foreground):** When the app is open, it maintains a live WebSocket connection. When you scoop salt, the screen updates instantly with smooth animations via local `StreamController` broadcasts.
2.  **Firebase (Background):** When the app is closed/killed, the WebSocket drops. Firebase Cloud Messaging acts as the fallback, waking up the phone OS to display system banner notifications for critical alerts.

## 🚀 Scalability Notes
This architecture mirrors enterprise IoT production environments:
*   **No Polling:** Completely event-driven push model.
*   **Microsecond Lookups:** Utilizing DynamoDB Global Secondary Indexes (GSIs).
*   **Asynchronous Processing:** Heavy external API calls (Firebase) are decoupled from the fast-path ingestion pipeline.
