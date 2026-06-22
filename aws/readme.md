# KitchenOS — AWS Backend Architecture

This document describes the AWS backend architecture required to support the new KitchenOS application. This backend implements a **Dual-System Intelligence** model, tracking both **Inventory Levels** (stock remaining) and **Health Limits** (weekly consumption vs. configured maximums).

For step-by-step deployment instructions, please see the **[AWS Deployment Guide](aws_deployment_guide.md)**.

## 1. Core Services Setup

### Amazon Cognito (Authentication)
The Flutter application uses AWS Cognito with the PKCE OAuth flow for secure authentication. The SAM template automatically provisions the User Pool and App Client for you.
- **Callback URI:** `com.slotdev.smartkitchen://callback`
- **Required Scopes:** `openid`, `email`, `profile`

### AWS IoT Core (Device Connectivity)
The ESP32 scales connect via MQTT using mutually authenticated X.509 certificates.
- **Data Topic:** `kitchen/{deviceId}/data` (Device publishes telemetry and events here)
- **Command Topic:** `kitchen/{deviceId}/commands` (App/Backend sends config updates here)
- **IoT Rules Engine:** Routes telemetry events (`consumption`, `refill`) to the Unified Lambda function.

### Amazon DynamoDB (Data Storage)
The SAM template automatically provisions the following NoSQL tables:
1. **`KitchenOS_Devices`** (Partition Key: `deviceId`)
   - Stores pairing status, owner `userId`, and `KSensorConfig` JSON (sensor names, capacities, and `weeklyHealthLimit`).
2. **`KitchenOS_Inventory`** (Partition Key: `deviceId`, Sort Key: `material`)
   - Stores current stock, capacity, used today, used this week.
3. **`KitchenOS_Activity`** (Partition Key: `deviceId`, Sort Key: `timestamp`)
   - Stores timeline events: `type` (consumption/refill), `amount`, `title`.

---

## 2. API Gateway Endpoints

The SAM template automatically provisions an API Gateway REST API as a proxy to the Unified Lambda.
*Base URL matching the app setup (e.g., `https://{api-id}.execute-api.{region}.amazonaws.com/Prod/kitchenos/v1/`)*

| Method | Endpoint | Description |
|---|---|---|
| **GET** | `/devices` | List user's paired devices. |
| **POST** | `/devices/pair` | Link a device to the authenticated user. |
| **PUT** | `/devices/config` | Save sensor labels, container capacities, and weekly health limits. |
| **GET** | `/inventory/status` | Fetch `KMaterialStock` items (current weight, stock %, health %). |
| **GET** | `/health/metrics` | Fetch aggregated consumption and history. |
| **GET** | `/predictions` | Fetch ML-driven predictions (days remaining, daily avg, trend). |
| **GET** | `/inventory/shopping-list` | Fetch dynamically generated shopping list ordered by urgency. |
| **GET** | `/activity/timeline` | Fetch paginated timeline of `KEvent` objects (refills, consumption). |
| **GET** | `/insights` | Fetch `KKitchenScore`, AI observations, and general metrics. |

---

## 3. Backend Logic & Lambdas (The "Intelligence")

Source code for the backend logic is provided in the `lambdas/` folder. We use a **Unified Lambda Design** (`lambdas/index.js`) to reduce cold starts and infrastructure costs.

### The Smart Router
The `handler` inspects the incoming event:
1. If the event contains an `httpMethod`, it routes the request to the **REST API Engine** to serve data to the Flutter app.
2. If the event contains a `device` or `deviceId` without an HTTP method, it routes the request to the **IoT Processing Engine** to process background MQTT telemetry.

### IoT Event Processing Engine
Triggered by incoming MQTT events from IoT Core:
- **Inventory Tracking:** When a `consumption` event occurs, subtract `amountGrams` from `currentWeight` in DynamoDB. When `refill` occurs, add it.
- **Health Tracking:** Aggregate consumption over the rolling week. If the new `consumedThisWeek` exceeds the configured `weeklyHealthLimit`, flag `weeklyLimitExceeded = true` and trigger an alert.

### Predictive Engine & Analytics
The REST API dynamically calculates predictions and analytics on the fly when requested by the mobile app:
- Calculates `dailyAverage` consumption.
- Divides `currentWeight` by `dailyAverage` to estimate `remainingDays`.
- Dynamically generates the Shopping List data.
