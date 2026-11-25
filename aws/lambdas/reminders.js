const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, ScanCommand, GetCommand, UpdateCommand } = require("@aws-sdk/lib-dynamodb");
const admin = require("firebase-admin");

// Initialize DynamoDB Client
const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

// Initialize Firebase Admin (Only once per cold start)
const serviceAccount = require("./smartkitchen-62fa6-firebase-adminsdk-fbsvc-6edce234f2.json");
if (!admin.apps.length) {
    admin.initializeApp({
        credential: admin.credential.cert(serviceAccount)
    });
}

const FCM_TOKEN_TABLE = process.env.FCM_TOKEN_TABLE || "KitchenOS_FcmTokens";
const DEVICE_TABLE = process.env.DEVICE_TABLE || "KitchenOS_Devices";
const INVENTORY_TABLE = process.env.INVENTORY_TABLE || "KitchenOS_Inventory";
const USER_SETTINGS_TABLE = process.env.USER_SETTINGS_TABLE || "KitchenOS_UserSettings";
const ACTIVITY_TABLE = process.env.ACTIVITY_TABLE || "KitchenOS_Activity";
const REPORT_SCHEDULES_TABLE = process.env.REPORT_SCHEDULES_TABLE || "KitchenOS_ReportSchedules";

const { generateDailyCsv, sendDailyReportEmail } = require('./reports');

exports.handler = async (event, context) => {
    // console.log("Triggered Notifications/Reminders Lambda. Event:", JSON.stringify(event));

    try {
        if (event.type === 'alert') {
            return await handleAlert(event);
        } else if (event.type === 'weekly_review') {
            return await handleWeeklyReview(event);
        } else if (event.type === 'freshness_check') {
            return await handleFreshnessCheck(event);
        } else if (event.type === 'daily_report') {
            return await handleDailyReportScheduled(event);
        } else {
            return await handleDailyReminder(event);
        }
    } catch (err) {
        console.error("Error processing notification:", err);
        return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
    }
};

async function handleAlert(event) {
    const { deviceId, material, isLowStock, isHealthBreach, eventType, amount } = event;

    const devRes = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
    if (!devRes.Item || !devRes.Item.ownerId) {
        console.log("Device has no owner. Cannot send alert.");
        return { statusCode: 200, body: "No owner" };
    }

    const ownerId = devRes.Item.ownerId;

    const userRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId: ownerId } }));
    const prefs = userRes.Item?.notificationPreferences || { lowStock: true, healthBreach: true, freshness: true, weeklyReport: true };

    if (isLowStock && prefs.lowStock === false) {
        console.log("Low stock alert muted by user.");
        return { statusCode: 200, body: "Muted by user preferences" };
    }
    if (isHealthBreach && prefs.healthBreach === false) {
        console.log("Health breach alert muted by user.");
        return { statusCode: 200, body: "Muted by user preferences" };
    }

    if (isLowStock) {
        await triggerAutoGrocery(ownerId, material);
    }

    const res = await docClient.send(new GetCommand({ TableName: FCM_TOKEN_TABLE, Key: { userId: ownerId } }));
    
    let userTokens = [];
    if (res.Item) {
        if (res.Item.tokens) {
            userTokens = Array.from(res.Item.tokens);
        } else if (res.Item.token) {
            userTokens = [res.Item.token];
        }
    }
    
    if (userTokens.length > 0) {
        let title = "KitchenOS Update";
        let body = "";

        if (isLowStock) {
            title = "KitchenOS Alert";
            body = `Low stock alert: ${material} is running low!`;
        } else if (isHealthBreach) {
            title = "KitchenOS Alert";
            body = `Health alert: ${material} consumption limit breached!`;
        } else if (eventType === 'consumption') {
            body = `${amount} grams of ${material} consumed.`;
        } else if (eventType === 'refill') {
            body = `${amount} grams of ${material} added.`;
        } else if (eventType === 'tare') {
            title = "Scale Zeroed";
            body = `The container for ${material} was zeroed (Tared).`;
        } else {
            return { statusCode: 200, body: "Ignored" };
        }

        const message = {
            notification: {
                title,
                body
            },
            android: {
                priority: "high",
                notification: {
                    channelId: "kitchen_alerts_channel"
                }
            },
            apns: {
                headers: {
                    "apns-priority": "10"
                }
            },
            tokens: userTokens
        };
        await admin.messaging().sendEachForMulticast(message);
        console.log(`Sent push notification to ${userTokens.length} devices: ${title} - ${body}`);
        return { statusCode: 200, body: "Alert sent" };
    }
    return { statusCode: 404, body: "Token not found" };
}

async function triggerAutoGrocery(userId, material) {
    // MOCK API CALL: This would integrate with Instacart, Amazon Fresh, or a generic shopping list API
    console.log(`[AUTO-GROCERY] Attempting to add ${material} to digital cart for user ${userId}...`);
    // Example: await axios.post('https://api.instacart.com/v3/cart', { items: [{ name: material, quantity: 1 }] });
    console.log(`[AUTO-GROCERY] Success! ${material} added to simulated cart.`);
}

async function handleDailyReminder(event) {
    const meal = event.meal || 'general';

    let title = "KitchenOS Reminder";
    let body = "Time to check your kitchen inventory!";

    if (meal === "morning") {
        title = "Morning Cooking Time 🌅";
        body = "Good morning! It's time to prepare breakfast.";
    } else if (meal === "afternoon") {
        title = "Afternoon Cooking Time ☀️";
        body = "Good afternoon! Time to prepare lunch.";
    } else if (meal === "dinner") {
        title = "Dinner Cooking Time 🌙";
        body = "Good evening! Time to prepare dinner.";
    }

    const scanRes = await docClient.send(new ScanCommand({ TableName: FCM_TOKEN_TABLE }));
    const users = scanRes.Items || [];

    if (users.length === 0) {
        console.log("No FCM tokens found in table.");
        return { statusCode: 200, body: "No tokens found." };
    }

    let allTokens = [];
    users.forEach(u => {
        if (u.tokens) {
            allTokens.push(...Array.from(u.tokens));
        } else if (u.token) {
            allTokens.push(u.token);
        }
    });

    const tokens = allTokens.filter(t => t);

    if (tokens.length > 0) {
        const message = {
            notification: { title, body },
            tokens: tokens
        };
        const response = await admin.messaging().sendEachForMulticast(message);
        console.log(`Successfully sent ${response.successCount} messages; ${response.failureCount} failed.`);
    }

    return { statusCode: 200, body: "Reminders processed successfully." };
}

async function handleWeeklyReview(event) {
    // 1. Scan the inventory table for all materials
    const invRes = await docClient.send(new ScanCommand({ TableName: INVENTORY_TABLE }));
    const inventory = invRes.Items || [];

    // 2. Group inventory items by deviceId
    const itemsByDevice = {};
    for (const item of inventory) {
        if (!item.deviceId) continue;
        const hasLimit = item.weeklyLimit && item.weeklyLimit > 0;
        const hasConsumption = (item.consumedThisWeek || 0) > 0;
        if (!hasLimit && !hasConsumption) continue;
        
        if (!itemsByDevice[item.deviceId]) {
            itemsByDevice[item.deviceId] = [];
        }
        itemsByDevice[item.deviceId].push(item);
    }

    // 3. For each device, generate a summary and send push
    for (const deviceId in itemsByDevice) {
        const items = itemsByDevice[deviceId];
        let passedCount = 0;
        let failedCount = 0;
        let summaryText = "";

        for (const item of items) {
            const materialName = item.material || item.materialName || 'Item';
            const consumed = item.consumedThisWeek || 0;
            const limit = item.weeklyLimit;

            if (limit && limit > 0) {
                if (consumed <= limit) {
                    passedCount++;
                    summaryText += `✅ ${materialName}: ${consumed}g / ${limit}g\n`;
                } else {
                    failedCount++;
                    summaryText += `❌ ${materialName}: Exceeded by ${consumed - limit}g\n`;
                }
            } else if (consumed > 0) {
                summaryText += `📊 ${materialName}: ${consumed}g consumed\n`;
            }
        }

        if (!summaryText.trim()) continue;

        let title = "KitchenOS Weekly Review 🏆";
        if (failedCount === 0 && passedCount > 0) {
            title = "Weekly Review: Perfect Score! 🎉";
        } else if (passedCount === 0 && failedCount > 0) {
            title = "Weekly Review: Needs Improvement 📉";
        }

        // Get owner ID
        const devRes = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
        if (!devRes.Item || !devRes.Item.ownerId) continue;
        const ownerId = devRes.Item.ownerId;

        // Get user preferences
        const userRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId: ownerId } }));
        const prefs = userRes.Item?.notificationPreferences || { weeklyReport: true };

        if (prefs.weeklyReport === false) continue;

        // Get FCM Token
        const tokenRes = await docClient.send(new GetCommand({ TableName: FCM_TOKEN_TABLE, Key: { userId: ownerId } }));
        
        let userTokens = [];
        if (tokenRes.Item) {
            if (tokenRes.Item.tokens) {
                userTokens = Array.from(tokenRes.Item.tokens);
            } else if (tokenRes.Item.token) {
                userTokens = [tokenRes.Item.token];
            }
        }
        
        if (userTokens.length > 0) {
            const message = {
                notification: {
                    title: title,
                    body: summaryText.trim()
                },
                tokens: userTokens
            };
            await admin.messaging().sendEachForMulticast(message);
            console.log(`Sent weekly review for device ${deviceId} to ${userTokens.length} devices of user ${ownerId}`);
        }
    }

    return { statusCode: 200, body: "Weekly reviews sent successfully." };
}

async function handleFreshnessCheck(event) {
    const invRes = await docClient.send(new ScanCommand({ TableName: INVENTORY_TABLE }));
    const inventory = invRes.Items || [];

    const now = Date.now();
    const THIRTY_DAYS_MS = 30 * 24 * 60 * 60 * 1000;

    const staleItemsByDevice = {};
    for (const item of inventory) {
        if (!item.deviceId || !item.lastConsumedAt) continue;
        if (now - item.lastConsumedAt > THIRTY_DAYS_MS) {
            if (!staleItemsByDevice[item.deviceId]) staleItemsByDevice[item.deviceId] = [];
            staleItemsByDevice[item.deviceId].push(item.material || item.materialName || 'Item');
        }
    }

    for (const deviceId in staleItemsByDevice) {
        const items = staleItemsByDevice[deviceId];
        const devRes = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
        if (!devRes.Item || !devRes.Item.ownerId) continue;
        const ownerId = devRes.Item.ownerId;

        const userRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId: ownerId } }));
        const prefs = userRes.Item?.notificationPreferences || { freshness: true };
        if (prefs.freshness === false) continue;

        const tokenRes = await docClient.send(new GetCommand({ TableName: FCM_TOKEN_TABLE, Key: { userId: ownerId } }));
        let userTokens = [];
        if (tokenRes.Item) {
            if (tokenRes.Item.tokens) userTokens = Array.from(tokenRes.Item.tokens);
            else if (tokenRes.Item.token) userTokens = [tokenRes.Item.token];
        }

        if (userTokens.length > 0) {
            const message = {
                notification: {
                    title: "Freshness Alert 🍃",
                    body: `It's been over 30 days since you used: ${items.join(', ')}. Check if they are still fresh!`
                },
                tokens: userTokens
            };
            await admin.messaging().sendEachForMulticast(message);
            console.log(`Sent freshness alert for device ${deviceId} to ${userTokens.length} devices of user ${ownerId}`);
        }
    }
    return { statusCode: 200, body: "Freshness checks complete." };
}

async function handleDailyReportScheduled(event) {
    console.log("Starting scheduled Daily CSV Report batch dispatch via SES us-east-1...");

    let dispatchedCount = 0;
    const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;
    const formatD = (d) => `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}-${String(d.getUTCDate()).padStart(2, '0')}`;

    // 1. Process Dedicated Report Schedules from KitchenOS_ReportSchedules
    try {
        const schedulesRes = await docClient.send(new ScanCommand({ TableName: REPORT_SCHEDULES_TABLE }));
        const schedules = (schedulesRes.Items || []).filter(s => s.enabled !== false);

        for (const sched of schedules) {
            const recipients = Array.isArray(sched.recipients) 
                ? sched.recipients 
                : [sched.recipientEmail || sched.recipient].filter(Boolean);
            if (!recipients || recipients.length === 0) continue;

            const devId = sched.deviceId || "all";

            // Calculate date window: at midnight (12:00 AM IST), default to the complete 24-hr day that just ended
            let dateRange = null;

            if (sched.dateRangeType === 'last_7_days') {
                const end = new Date(Date.now() + IST_OFFSET_MS);
                const start = new Date(Date.now() + IST_OFFSET_MS - 7 * 24 * 60 * 60 * 1000);
                dateRange = { startDate: formatD(start), endDate: formatD(end) };
            } else if (sched.dateRangeType === 'custom' && sched.startDate) {
                dateRange = { startDate: sched.startDate, endDate: sched.endDate || sched.startDate };
            } else {
                // Default daily schedule: the full 24-hour day from 00:00:00 to 23:59:59 IST
                const y = new Date(Date.now() + IST_OFFSET_MS - 24 * 60 * 60 * 1000);
                const yStr = formatD(y);
                dateRange = { startDate: yStr, endDate: yStr };
            }

            try {
                const report = await generateDailyCsv(devId, dateRange, {
                    docClient,
                    ACTIVITY_TABLE,
                    INVENTORY_TABLE,
                    DEVICE_TABLE
                });

                await sendDailyReportEmail({
                    toEmails: recipients,
                    deviceId: devId,
                    deviceName: sched.deviceName || report.deviceName,
                    dateLabel: report.dateLabel,
                    csvContent: report.csvContent,
                    fileName: report.fileName,
                    summary: report.summary,
                    validActivities: report.validActivities,
                    inventoryMap: report.inventoryMap
                });

                dispatchedCount++;
                console.log(`Dispatched scheduled report for schedule ${sched.scheduleId} (${devId}) to ${recipients.join(', ')}`);

                try {
                    await docClient.send(new UpdateCommand({
                        TableName: REPORT_SCHEDULES_TABLE,
                        Key: { scheduleId: sched.scheduleId },
                        UpdateExpression: "SET lastRunAt = :now, lastStatus = :st, lastFileName = :fn",
                        ExpressionAttributeValues: {
                            ":now": new Date().toISOString(),
                            ":st": "SUCCESS",
                            ":fn": report.fileName
                        }
                    }));
                } catch (uErr) {
                    console.warn(`Failed to update schedule status for ${sched.scheduleId}:`, uErr.message);
                }
            } catch (err) {
                console.error(`Error sending report for schedule ${sched.scheduleId}:`, err);
                try {
                    await docClient.send(new UpdateCommand({
                        TableName: REPORT_SCHEDULES_TABLE,
                        Key: { scheduleId: sched.scheduleId },
                        UpdateExpression: "SET lastRunAt = :now, lastStatus = :st, lastError = :err",
                        ExpressionAttributeValues: {
                            ":now": new Date().toISOString(),
                            ":st": "FAILED",
                            ":err": err.message
                        }
                    }));
                } catch (ignore) {}
            }
        }
    } catch (schedErr) {
        console.warn("Could not query REPORT_SCHEDULES_TABLE (table might be initializing or empty):", schedErr.message);
    }

    // 2. Also process legacy user-level dailyEmailReport for backward compatibility
    try {
        const usersRes = await docClient.send(new ScanCommand({ TableName: USER_SETTINGS_TABLE }));
        const users = usersRes.Items || [];

        for (const user of users) {
            const reportCfg = user.dailyEmailReport;
            if (!reportCfg || reportCfg.enabled !== true || !reportCfg.recipientEmail) {
                continue;
            }

            const recipientEmail = reportCfg.recipientEmail;
            const targetDeviceId = reportCfg.selectedDeviceId;

            let deviceIds = [];
            if (targetDeviceId) {
                deviceIds = [targetDeviceId];
            } else {
                const devRes = await docClient.send(new ScanCommand({
                    TableName: DEVICE_TABLE,
                    FilterExpression: "ownerId = :o",
                    ExpressionAttributeValues: { ":o": user.userId }
                }));
                deviceIds = (devRes.Items || []).map(d => d.deviceId);
            }

            for (const devId of deviceIds) {
                try {
                    const y = new Date(Date.now() + IST_OFFSET_MS - 24 * 60 * 60 * 1000);
                    const yStr = formatD(y);
                    const report = await generateDailyCsv(devId, { startDate: yStr, endDate: yStr }, {
                        docClient,
                        ACTIVITY_TABLE,
                        INVENTORY_TABLE,
                        DEVICE_TABLE
                    });

                    await sendDailyReportEmail({
                        toEmails: recipientEmail,
                        deviceId: devId,
                        deviceName: report.deviceName,
                        dateLabel: report.dateLabel,
                        csvContent: report.csvContent,
                        fileName: report.fileName,
                        summary: report.summary,
                        validActivities: report.validActivities,
                        inventoryMap: report.inventoryMap
                    });

                    dispatchedCount++;
                    console.log(`Dispatched legacy daily CSV report for device ${devId} to ${recipientEmail}`);
                } catch (err) {
                    console.error(`Error sending legacy daily report for device ${devId} to ${recipientEmail}:`, err);
                }
            }
        }
    } catch (err) {
        console.error("Scheduled legacy daily report error:", err);
    }

    return {
        statusCode: 200,
        body: JSON.stringify({ message: "Daily report batch completed", dispatchedCount })
    };
}
