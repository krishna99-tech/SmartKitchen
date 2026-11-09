const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, GetCommand, PutCommand, UpdateCommand } = require("@aws-sdk/lib-dynamodb");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

// Firebase admin has been removed since the test push endpoint was removed
const USER_SETTINGS_TABLE = process.env.USER_SETTINGS_TABLE || "KitchenOS_UserSettings";
const FCM_TOKEN_TABLE = process.env.FCM_TOKEN_TABLE || "KitchenOS_FcmTokens";

exports.handler = async (event, context) => {
    // console.log("Received User Event:", JSON.stringify(event));

    const path = event.path || '';
    const method = event.httpMethod || 'GET';

    if (method === 'OPTIONS') return respond(200, {});

    try {
        const user = extractUser(event);
        if (!user) {
            return respond(401, { error: "Unauthorized. Missing or invalid token." });
        }
        const userId = user.id;

        if (path.includes('/kitchenos/v1/user/profile')) {
            const hasAccess = user.groups.includes('Premium') || user.groups.includes('Admins');
            if (!hasAccess) {
                return respond(403, { error: "Forbidden. Premium subscription required to access personal information." });
            }
            if (method === 'GET') {
                return respond(200, { message: "Profile access granted" });
            }
            if (method === 'PUT') {
                return respond(200, { success: true });
            }
        }

        if (path.includes('/kitchenos/v1/user/settings') && method === 'GET') {
            return await getUserSettings(userId);
        }
        if (path.includes('/kitchenos/v1/user/settings') && method === 'PUT') {
            const body = JSON.parse(event.body || '{}');
            return await updateUserSettings(userId, body);
        }

        if (path.includes('/kitchenos/v1/fcm-token') && method === 'POST') {
            const body = JSON.parse(event.body || '{}');
            if (!body.token) return respond(400, { error: "Missing token" });
            
            // Add token to a string set so multiple devices are supported without overwriting
            await docClient.send(new UpdateCommand({
                TableName: FCM_TOKEN_TABLE,
                Key: { userId: userId },
                UpdateExpression: "ADD tokens :t",
                ExpressionAttributeValues: {
                    ":t": new Set([body.token])
                }
            }));
            
            return respond(200, { success: true });
        }

        if (path.includes('/kitchenos/v1/fcm-token') && method === 'DELETE') {
            const body = JSON.parse(event.body || '{}');
            if (!body.token) return respond(400, { error: "Missing token" });
            
            // Remove token from a string set
            await docClient.send(new UpdateCommand({
                TableName: FCM_TOKEN_TABLE,
                Key: { userId: userId },
                UpdateExpression: "DELETE tokens :t",
                ExpressionAttributeValues: {
                    ":t": new Set([body.token])
                }
            }));
            
            return respond(200, { success: true });
        }

        return respond(404, { error: "Endpoint not found" });
    } catch (err) {
        console.error("User API Error:", err);
        return respond(500, { error: "Internal Server Error", details: err.message });
    }
};

function extractUser(event) {
    const authHeader = (event.headers && (event.headers.Authorization || event.headers.authorization)) || '';
    if (!authHeader) return null;
    const token = authHeader.replace('Bearer ', '');
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    try {
        const base64Str = parts[1].replace(/-/g, '+').replace(/_/g, '/');
        const payloadStr = Buffer.from(base64Str, 'base64').toString('utf8');
        const payload = JSON.parse(payloadStr);
        return {
            id: payload.sub,
            groups: payload['cognito:groups'] || []
        };
    } catch (err) {
        return null;
    }
}

function respond(statusCode, bodyObj) {
    return { statusCode, headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" }, body: JSON.stringify(bodyObj) };
}

async function getUserSettings(userId) {
    const res = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId } }));
    if (res.Item) {
        return respond(200, res.Item);
    } else {
        // Return default settings
        return respond(200, {
            userId,
            themeMode: 'system',
            pushEnabled: true,
            householdSize: 1,
            notificationPreferences: {
                lowStock: true,
                healthBreach: true,
                freshness: true,
                weeklyReport: true
            },
            dailyEmailReport: {
                enabled: false,
                recipientEmail: "",
                selectedDeviceId: null
            }
        });
    }
}

async function updateUserSettings(userId, settings) {
    // Fetch existing settings to preserve existing fields not passed
    let existing = {};
    try {
        const curRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId } }));
        if (curRes.Item) existing = curRes.Item;
    } catch (e) {}

    const themeMode = settings.themeMode || existing.themeMode || 'system';
    const pushEnabled = settings.pushEnabled !== undefined ? settings.pushEnabled : (existing.pushEnabled !== undefined ? existing.pushEnabled : true);
    const householdSize = settings.householdSize !== undefined ? settings.householdSize : (existing.householdSize !== undefined ? existing.householdSize : 1);
    const notificationPreferences = settings.notificationPreferences || existing.notificationPreferences || {
        lowStock: true,
        healthBreach: true,
        freshness: true,
        weeklyReport: true
    };
    const dailyEmailReport = settings.dailyEmailReport !== undefined ? settings.dailyEmailReport : (existing.dailyEmailReport || null);
    
    await docClient.send(new PutCommand({
        TableName: USER_SETTINGS_TABLE,
        Item: {
            ...existing,
            userId,
            themeMode,
            pushEnabled,
            householdSize,
            notificationPreferences,
            dailyEmailReport,
            updatedAt: Date.now()
        }
    }));
    return respond(200, { success: true });
}
