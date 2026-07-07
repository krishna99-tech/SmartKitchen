# KitchenOS User Groups & Access Control

This document outlines the roles and privileges of different user tiers in the KitchenOS ecosystem. These roles are managed via AWS Cognito User Groups and enforced on the frontend (Flutter) and backend (AppSync / Lambda).

## 1. Normal User (Default)
When anyone signs up for the app, they are a normal user. They do not belong to any special AWS Cognito groups.

**UI Experience:** 
- Standard interface, no badges on their profile.

**Capabilities:** 
They get the core smart kitchen experience:
- Pair and manage their own ESP32 smart containers.
- View their own inventory levels.
- Receive standard push notifications when food runs low.

**Backend Security:** 
- Strictly scoped access. They can *only* read and write data that belongs to their specific AWS User ID (`$context.identity.claims.sub`).

---

## 2. Premium User (`Premium` Group)
This is the monetization tier. Users in this group pay a subscription to unlock advanced capabilities.

**UI Experience:** 
- Gets a glossy golden **PREMIUM** badge on their profile.
- Unlocks "pro" screens, settings, and insights.

**Capabilities (Potential Features):**
- **AI Predictions:** "You usually run out of coffee on Thursdays, you should buy more today."
- **Unlimited Devices:** Normal users could be limited to 5 smart containers, while Premium users can connect unlimited devices.
- **Family Sharing:** Allow premium users to share access to their kitchen inventory with other family accounts.
- **Advanced Notifications:** SMS alerts or automated grocery orders via Amazon/Instacart APIs.
- **Transfer device ownership:**Premium users can transfer device ownership to other users.


**Backend Security:** 
- Backend Lambdas check for the `Premium` group in the user's JWT to authorize advanced AI processing or SMS API calls.
- Strictly scoped access. They can *only* read and write data that belongs to their specific AWS User ID (`$context.identity.claims.sub`).


---

## 3. System Admin (`Admins` Group)
This is for the developers, creators, and support team of KitchenOS.

**UI Experience:** 
- Gets a terracotta **ADMIN** badge on their profile.
- Unlocks a hidden "Admin Dashboard" in the app.
- Create a web applicaation using Next js for completly admin there admin can view manage ,analytics ,users,devices.
- Can make Crud Operations for all the users.
- Manage subcriptions,features.
- view all the anlytics weekly report send to the premium users automatically.


**Capabilities:**
- **Global Management:** Manage the global database of materials (e.g., adding a standard preset for "Almond Flour" with its specific density).
- **Support Tools:** View system-wide logs, debug disconnected devices, or manually trigger Over-The-Air (OTA) firmware updates to a batch of ESP32s.
- **User Management:** Ban malicious users or manually grant/revoke premium status.
- **Hardware & Manufacturing Management:** Bulk-register device MAC addresses/certificates before sale, manage OTA staged rollouts, and track hardware lifecycle/warranty status.
- **Customer Support & Debugging:** Secure "Impersonate User" mode to debug UI issues exactly as the user sees them, and remote device diagnostics to ping sensors or check Wi-Fi signal (RSSI) remotely.
- **Marketing & Communications:** Send global push notifications (e.g., maintenance alerts) and generate/manage promotional codes for Premium subscriptions.
- **System Health & Analytics:** Access real-time infrastructure telemetry (AWS costs, API requests, active WebSockets) and view anonymized macro-level consumption trends.
- **Content Management:** Push dynamic configuration updates (e.g., tweak gamification points or "Low Stock" thresholds) directly to the app without requiring an app store update.

**Backend Security (Future Implementation Plan):** 
To securely implement this backend architecture in the future, the `Admins` group access will be enforced across three main pillars of the AWS infrastructure:

#### 1. AppSync GraphQL Schema (`schema.graphql`)
For GraphQL endpoints, AWS AppSync's native Cognito integration will be leveraged using the `@auth` directive. AWS will automatically parse the JWT token and block unauthorized users before they reach the databases.

```graphql
# Example of future admin queries
type AdminQuery {
  getAllUsers: [User] @auth(rules: [{ allow: groups, groups: ["Admins"] }])
  getSystemLogs: [Log] @auth(rules: [{ allow: groups, groups: ["Admins"] }])
}

# Example of future admin mutations
type AdminMutation {
  banUser(userId: ID!): Boolean @auth(rules: [{ allow: groups, groups: ["Admins"] }])
  triggerGlobalOTA(firmwareUrl: String!): Boolean @auth(rules: [{ allow: groups, groups: ["Admins"] }])
}
```

#### 2. API Gateway & Lambda Functions (e.g., `user.js`)
For REST APIs and WebSocket endpoints, a middleware-style check reads the `cognito:groups` array from the JWT payload.

```javascript
const user = extractUser(event); // Parses the JWT

if (path.includes('/kitchenos/v1/admin/dashboard')) {
    // 1. Check if the user has the 'Admins' group
    const isAdmin = user.groups.includes('Admins');
    
    // 2. Reject immediately if they don't
    if (!isAdmin) {
        return respond(403, { error: "Forbidden. Admin privileges required." });
    }
    
    // 3. Process the admin request securely
    return await getAdminDashboardStats();
}
```

#### 3. AWS IAM & IoT Policies
If Admins need to perform deep AWS actions (like rebooting IoT devices or modifying DynamoDB tables directly):
- **Lambdas:** The `KitchenOSUnifiedFunction` requires an IAM Policy granting `iot:Connect` and `iot:Publish` permissions so the Lambda can securely broadcast commands to the ESP32s on behalf of the Admin.
- **IoT Core:** Devices won't know if a command came from an admin or a regular user; they just listen to their MQTT topic. The security boundary is enforced entirely in the Lambda/AppSync layer before the MQTT message is ever sent.

#### 4. Privilege Escalation Prevention (Cognito)
To ensure absolute security, normal users must **never** be able to add themselves to the `Admins` group.
- AppSync and Lambda APIs will **never** expose an endpoint to join the `Admins` group.
- Granting Admin access is a manual process done directly through the AWS Console, or via a secure internal script using the AWS CLI:
  ```bash
  aws cognito-idp admin-add-user-to-group \
    --user-pool-id us-east-1_xxxxxxxxx \
    --username support_agent_email@kitchenos.com \
    --group-name Admins
  ```
