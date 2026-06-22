# KitchenOS AWS Backend Deployment Guide

This guide provides a comprehensive step-by-step walkthrough to deploy the entire KitchenOS backend architecture on AWS. 

## Architecture Overview
The KitchenOS backend is entirely serverless. It relies on:
1. **AWS Cognito**: For user authentication and securing the API.
2. **Amazon DynamoDB**: For storing Device states, Inventory levels, and Activity Timelines.
3. **AWS IoT Core**: For two-way MQTT communication with the ESP32 scales.
4. **AWS Lambda**: A single unified function that handles both REST API proxying and IoT Rules processing.
5. **Amazon API Gateway**: Exposes the Lambda function as a REST API for the Flutter App.

---

## Part 1: Automated Deployment (The Easy Way)
The easiest way to deploy the Lambda, DynamoDB tables, and API Gateway is by using the AWS Serverless Application Model (SAM). We have provided a `template.yaml` file that wires these together automatically.

### Prerequisites
*   Install [AWS CLI](https://aws.amazon.com/cli/) and configure it (`aws configure`) with your IAM credentials.
*   Install [AWS SAM CLI](https://aws.amazon.com/serverless/sam/).
*   Install [Node.js](https://nodejs.org/) (v20+).

### Steps
1. Open your terminal and navigate to the `aws` folder:
   ```bash
   cd c:\Users\vakav\flutterapps\newsmartkitchen\aws
   ```
2. Install the Lambda dependencies:
   ```bash
   npm install
   ```
3. Build the SAM package:
   ```bash
   sam build
   ```
4. Deploy to AWS:
   ```bash
   sam deploy --guided
   ```
   *   **Stack Name**: Enter `KitchenOS-Backend`
   *   **Region**: E.g., `us-east-1`
   *   Accept defaults for the rest, and answer `Y` to create changesets and deploy.

When finished, SAM will output the **KitchenApiUrl** (e.g., `https://xxxxxx.execute-api.us-east-1.amazonaws.com/Prod/kitchenos/v1/`). You will need to paste this URL into your Flutter app (`api_client.dart`).

---

## Part 2: Manual Setup (If you prefer the AWS Console)
If you prefer not to use SAM, you can set up everything manually in the AWS Console.

### 1. Set up DynamoDB
Navigate to **DynamoDB** -> **Tables** -> **Create table**. Create the following three tables exactly as spelled:
1.  **KitchenOS_Devices**
    *   Partition key: `deviceId` (String)
2.  **KitchenOS_Inventory**
    *   Partition key: `deviceId` (String)
    *   Sort key: `material` (String)
3.  **KitchenOS_Activity**
    *   Partition key: `deviceId` (String)
    *   Sort key: `timestamp` (Number)

*Ensure "Capacity Mode" is set to "On-demand" for all tables.*

### 2. Set up the Lambda Function
1.  Navigate to **Lambda** -> **Functions** -> **Create function**.
2.  Choose "Author from scratch".
3.  Name it `KitchenOSUnifiedFunction`. Runtime: `Node.js 20.x`.
4.  Copy the contents of `aws/lambdas/index.js` into the `index.js` file in the Lambda console and hit **Deploy**.
5.  **Permissions**: Go to the Configuration -> Permissions tab. Click the Execution Role link to open IAM. Attach the following policies to the role:
    *   `AmazonDynamoDBFullAccess`
    *   `AWSIoTDataAccess`
6.  **Environment Variables**: Go to Configuration -> Environment variables. Add:
    *   `INVENTORY_TABLE` = `KitchenOS_Inventory`
    *   `ACTIVITY_TABLE` = `KitchenOS_Activity`
    *   `DEVICE_TABLE` = `KitchenOS_Devices`

### 3. Set up API Gateway
1.  Navigate to **API Gateway** -> **Create API** -> **REST API** (Not HTTP API). Name it `KitchenOS API`.
2.  Click **Create Resource**. Check "Configure as proxy resource". The Resource path should be `/{proxy+}`.
3.  It will automatically create an `ANY` method. Select it, choose **Lambda Proxy integration**, and select your `KitchenOSUnifiedFunction`.
4.  Click **Deploy API**, create a new stage called `Prod`.
5.  Note the **Invoke URL**.

### 4. Set up IoT Core
1.  Navigate to **IoT Core** -> **Manage** -> **All devices** -> **Things**. Create a new Thing (e.g., `scale_01`).
2.  Auto-generate a new certificate. Download the **Device Certificate**, **Private Key**, and **Amazon Root CA 1**. (You must paste these into your ESP32 `main.ino` file).
3.  Create an **IoT Policy** with `iot:Connect`, `iot:Publish`, `iot:Subscribe`, `iot:Receive` allowed on resource `*`. Attach this policy to your certificate.
4.  Navigate to **IoT Core** -> **Message Routing** -> **Rules**.
5.  Create a rule named `KitchenOS_Telemetry`.
    *   **SQL Statement**: `SELECT * FROM 'kitchen/+/data' WHERE event IN ('consumption', 'refill')`
    *   **Action**: Select "Send a message to a Lambda function". Choose your `KitchenOSUnifiedFunction`.

---

## Part 3: AWS Cognito (Authentication Setup)
*Note: Cognito is required for user signups in the Flutter app.*

1.  Navigate to **Amazon Cognito** -> **User Pools** -> **Create user pool**.
2.  **Sign-in options**: Select `Email`.
3.  **Security requirements**: Leave defaults (MFA optional, Password policy default).
4.  **Sign-up experience**: Keep defaults.
5.  **Message delivery**: Choose "Send email with Cognito" for simple testing.
6.  **App integration**: 
    *   App type: `Public client`
    *   App client name: `KitchenOS_Flutter`
    *   Ensure `ALLOW_USER_PASSWORD_AUTH` and `ALLOW_USER_SRP_AUTH` are checked.
7.  Click **Create user pool**.
8.  Once created, copy the **User Pool ID** and the **App Client ID**. 
9.  Paste these into your Flutter app (`flutterapp/lib/services/auth_service.dart`).

*(Optional)* To secure your API Gateway, you can navigate back to API Gateway -> Authorizers -> Create New Authorizer. Select Cognito, select your user pool, and attach this authorizer to your `/{proxy+}` ANY method.

---

## Summary of Identifiers Needed for Flutter & ESP32

**For your Flutter App (`api_client.dart` / `auth_service.dart`)**:
- AWS Region (e.g., `us-east-1`)
- Cognito User Pool ID
- Cognito App Client ID
- API Gateway Invoke URL

**For your ESP32 (`main.ino`)**:
- AWS IoT Endpoint (Found in IoT Core -> Settings -> Endpoint)
- AWS Root CA
- Device Certificate
- Device Private Key
