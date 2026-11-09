# KitchenOS Industrial Admin Portal

The **KitchenOS Admin Portal** is an enterprise-grade administrative dashboard designed for managing and monitoring distributed smart kitchen IoT fleets, multi-channel canister inventories, real-time load-cell telemetry, and authentication identities.

Built for high-reliability operational control, the portal communicates directly with AWS cloud infrastructure—providing live hardware health monitoring, material consumption analytics, device calibrations, and granular user pool governance.

---

## The `admin-portal` Branch

The `admin-portal` branch represents the dedicated production-ready release of the standalone web management interface. Key milestones established on this branch include:

- **Direct Live-Data Integration**: Complete migration away from static placeholders to strictly live AWS services (Amazon DynamoDB and Amazon Cognito User Pools).
- **Material-Centric Dual-Filter Telemetry**: Advanced activity telemetry engine featuring dynamic device-to-material hierarchical filtering and parallel partition query optimization.
- **Enterprise Action Confirmation**: Universal safety card modal framework guarding all destructive, administrative, and calibration operations.
- **Security-First Architecture for Cloud Deployment**: Complete encapsulation of all cloud SDK operations within Next.js Server Actions, preventing client-side credential exposure and ensuring turnkey compatibility with serverless hosting platforms like Vercel.
- **Interactive Fleet Notifications**: Real-time popover notification center embedded directly within the persistent dashboard header.
- **Pure Monochrome Design System**: High-density operational interface featuring crisp high-contrast light and dark themes with zero artificial tinting.

---

## Architecture & System Overview

The system bridges physical kitchen IoT hardware with serverless cloud infrastructure:

- **Edge Tier (Dual-ESP32 Architecture)**:
  - **Node A (UI & HMI Controller)**: Drives the local TFT display, rotary encoders, user interface navigation, and calibration menus.
  - **Node B (Network & Telemetry Gateway)**: Interfaces with up to six HX711 24-bit ADC load cell amplifiers, PIR presence sensors (GPIO 33), and buzzer peripherals. Telemetry is serialized and dispatched via MQTT/TLS to AWS IoT Core over Wi-Fi.
- **Cloud Database Tier (Amazon DynamoDB)**:
  - `KitchenOS_Devices`: Device registration, firmware revisions, hardware metadata, and scale calibration factors (Partition Key: `deviceId`).
  - `KitchenOS_Inventory`: Real-time canister weights, container tare offsets, capacity thresholds, and 7-day consumption history (Partition Key: `deviceId`, Sort Key: `material`).
  - `KitchenOS_Activity`: High-frequency event telemetry recording consumption events, container refills, scale tares, and human presence logs (Partition Key: `deviceId`, Sort Key: `timestamp`).
- **Identity & Access Tier (Amazon Cognito)**:
  - Dedicated User Pool managing tenant authentication, verified emails, user statuses, and administrative permission groups.
- **Application Tier (Next.js 16.4.5 & React 19)**:
  - Turbopack-optimized server-rendered pages and client interfaces connected via asynchronous Server Actions.

---

## Core Application Modules

### 1. Overview & Fleet Ribbon (`/overview`)
- Aggregated real-time metrics summarizing online hardware nodes, active materials, gross inventory weight, and low-stock canisters.
- Persistent System Stats Ribbon providing at-a-glance health metrics across all managed devices.
- Visual distribution breakdowns of canister capacities across the fleet.

### 2. IoT Fleet Device Management (`/devices`)
- Multi-device registry tracking physical units (e.g., `KitchenOS-6042821AD6B8`, `KitchenOS-242FDB7CE5A4`, `KitchenOS-FC10E13B015C`).
- Hardware diagnostic cards showing Wi-Fi signal strength (RSSI dBm), system uptime, dual-ESP32 firmware revisions, and assigned scale counts.
- Calibration factor inspector and canister-to-pinout mapping.

### 3. Smart Canister & Inventory Tracking (`/inventory`)
- Dynamic weight tracking per canister with real-time percentage fill gauges.
- Low-stock visual thresholds and automated warning banners when ingredients dip below configured minimums.
- Detailed canister breakdown showing current grams, container capacity, tare calibration offsets, and recorded historical usage trends.

### 4. Telemetry Stream & Activity Logs (`/activity`)
- **Hierarchical Dual-Dropdown Filtering**: Selecting a physical hardware device dynamically updates the available material dropdown to reflect only the ingredients provisioned on that specific device.
- **Parallel Partition Query Engine**: Leverages parallel partition queries to ensure zero-loss log retrieval across all registered fleet units.
- **Material-Specific Event Filtering**: Instant filtering across specific ingredients (e.g., `salt1`, `sugar5`, `flour`) or presence sensor events (PIR motion).
- **Log Management**: Individual record deletion and bulk purge tools, both safeguarded by confirmation dialogues.

### 5. Identity & User Pool Administration (`/users`)
- Direct integration with Amazon Cognito User Pools for managing customer and operator accounts.
- Administrative permission toggling (promoting standard users to system administrators).
- Account lifecycle management: enabling, disabling/suspending user accounts, and permanent user deletion.
- Detailed user metadata inspection including email verification states, account creation dates, and last modified timestamps.

### 6. Diagnostics, Sandbox & Fleet Settings (`/settings`)
- **Backend & Services**: Live multi-service diagnostic running parallel latency checks against DynamoDB, Cognito Identity, and AWS IoT data endpoints.
- **Hardware & IoT Fleet**: Pinout references for SPI, I2C, and UART connections, HX711 sensor configurations, and active buzzer frequencies.
- **Alerts & Thresholds**: Global low-stock threshold configuration, telemetry cadence intervals, and PIR sensitivity profiles.
- **Simulation & Sandbox**: Telemetry injector allowing operators to simulate consumption, refill, and tare events directly into DynamoDB for testing downstream workflows.
- **Data & Maintenance**: DynamoDB schema reference, table primary key structures, and a maintenance mode switch to pause alerting during sensor recalibration.

### 7. Interactive Notification Popover
- Header-mounted bell notification icon with an unread badge indicator.
- Instant overview of urgent system alerts: low-stock warnings, offline device status, and threshold breaches.
- One-click navigation to the relevant telemetry or canister detail views.

### 8. Confirmation Modal Framework
- Reusable, accessible modal dialog system applied to all sensitive operations.
- Distinct color-coded severity variants (`danger`, `warning`, `info`) with contextual icons.
- Summary data preview ensuring operators can verify targets (such as usernames, device IDs, or timestamp ranges) before confirming destructive actions.

---

## Security & Cloud Deployment Principles

- **Zero Client Credential Exposure**:
  All interactions with AWS SDK v3 services (`@aws-sdk/client-dynamodb`, `@aws-sdk/client-cognito-identity-provider`, `@aws-sdk/client-iot-data-plane`) are strictly executed on the server side using Next.js Server Actions (`"use server"`). No AWS access keys, secret keys, or IAM tokens are bundled into client-side JavaScript.
- **Server-Side Environment Validation**:
  The portal provides a server-side diagnostic status utility that checks configuration health while masking key identifiers, preventing credential leakage in client-side state or rendered HTML.
- **Edge & Serverless Readiness**:
  The codebase adheres to stateless runtime principles, allowing deployment to serverless and edge hosting platforms (such as Vercel) without reliance on persistent local disk storage.
- **Fine-Grained Role Governance**:
  Administrative endpoints and mutation actions enforce Cognito group role validation before dispatching database or identity updates.

---

## Design System & UX Standards

- **Pure Monochrome Palette**: Clean, distraction-free neutral black (`#000000` / `#09090b`) and crisp white background options, eliminating arbitrary color tints.
- **High-Density Typography**: Engineered for industrial and laboratory environments where rapid data scanning, clear numerical readability, and visual hierarchy are paramount.
- **Responsive Navigation**: Collapsible sidebar with persistent system statistics, breadcrumbs, and quick theme toggling across desktop and tablet viewport sizes.
