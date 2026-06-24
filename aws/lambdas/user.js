const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, GetCommand, PutCommand } = require("@aws-sdk/lib-dynamodb");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

const admin = require("firebase-admin");
const serviceAccount = require("./smartkitchen-62fa6-firebase-adminsdk-fbsvc-6edce234f2.json");

if (!admin.apps.length) {
    admin.initializeApp({
        credential: admin.credential.cert(serviceAccount)
    });
}
const USER_SETTINGS_TABLE = process.env.USER_SETTINGS_TABLE || "KitchenOS_UserSettings";
const FCM_TOKEN_TABLE = process.env.FCM_TOKEN_TABLE || "KitchenOS_FcmTokens";

exports.handler = async (event, context) => {
    console.log("Received User Event:", JSON.stringify(event));

    const path = event.path || '';
    const method = event.httpMethod || 'GET';

    if (method === 'OPTIONS') return respond(200, {});

    try {
        const userId = extractUserId(event);
        if (!userId) {
            return respond(401, { error: "Unauthorized. Missing or invalid token." });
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
            await docClient.send(new PutCommand({ TableName: FCM_TOKEN_TABLE, Item: { userId: userId, token: body.token } }));
            return respond(200, { success: true });
        }

        if (path.includes('/kitchenos/v1/user/test-push') && method === 'POST') {
            const res = await docClient.send(new GetCommand({ TableName: FCM_TOKEN_TABLE, Key: { userId } }));
            if (res.Item && res.Item.token) {
                const message = {
                    notification: {
                        title: "KitchenOS Test",
                        body: "This is a test notification from KitchenOS!"
                    },
                    token: res.Item.token
                };
                await admin.messaging().send(message);
                return respond(200, { success: true, message: "Push sent" });
            } else {
                return respond(404, { error: "FCM token not found" });
            }
        }

        return respond(404, { error: "Endpoint not found" });
    } catch (err) {
        console.error("User API Error:", err);
        return respond(500, { error: "Internal Server Error", details: err.message });
    }
};

function extractUserId(event) {
    const authHeader = (event.headers && (event.headers.Authorization || event.headers.authorization)) || '';
    if (!authHeader) return null;
    const token = authHeader.replace('Bearer ', '');
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    try {
        const base64Str = parts[1].replace(/-/g, '+').replace(/_/g, '/');
        const payloadStr = Buffer.from(base64Str, 'base64').toString('utf8');
        const payload = JSON.parse(payloadStr);
        return payload.sub; // Cognito user ID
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
            pushEnabled: true
        });
    }
}

async function updateUserSettings(userId, settings) {
    const themeMode = settings.themeMode || 'system';
    const pushEnabled = settings.pushEnabled !== undefined ? settings.pushEnabled : true;
    
    await docClient.send(new PutCommand({
        TableName: USER_SETTINGS_TABLE,
        Item: {
            userId,
            themeMode,
            pushEnabled,
            updatedAt: Date.now()
        }
    }));
    return respond(200, { success: true });
}
