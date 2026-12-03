const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, QueryCommand, PutCommand, ScanCommand, UpdateCommand, GetCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");
const { IoTDataPlaneClient, PublishCommand } = require("@aws-sdk/client-iot-data-plane");
const { ApiGatewayManagementApiClient, PostToConnectionCommand } = require("@aws-sdk/client-apigatewaymanagementapi");
const { LambdaClient, InvokeCommand } = require("@aws-sdk/client-lambda");

// Firebase Admin SDK moved to user.js

const REGION = process.env.AWS_REGION || "ap-southeast-1";

// Configure Clients
const dynamoClient = new DynamoDBClient({ region: REGION });
const docClient = DynamoDBDocumentClient.from(dynamoClient);
const lambdaClient = new LambdaClient({});

const INVENTORY_TABLE = process.env.INVENTORY_TABLE || "KitchenOS_Inventory";
const ACTIVITY_TABLE = process.env.ACTIVITY_TABLE || "KitchenOS_Activity";
const DEVICE_TABLE = process.env.DEVICE_TABLE || "KitchenOS_Devices";

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || "KitchenOS_Connections";
const FCM_TOKEN_TABLE = process.env.FCM_TOKEN_TABLE || "KitchenOS_FcmTokens"; // still needed for sending pushes in index.js
const USER_SETTINGS_TABLE = process.env.USER_SETTINGS_TABLE || "KitchenOS_UserSettings";
const REPORT_SCHEDULES_TABLE = process.env.REPORT_SCHEDULES_TABLE || "KitchenOS_ReportSchedules";

const { getNutrition } = require('./nutrition');
const { getHealthMetrics, getActivityTimeline, getPredictions, getInsights } = require('./analytics');
const { generateDailyCsv, sendDailyReportEmail } = require('./reports');

/**
 * UNIFIED LAMBDA HANDLER
 * Handles BOTH API Gateway requests AND IoT Core MQTT events
 */
exports.handler = async (event, context) => {
    // console.log("Received Event:", JSON.stringify(event));

    // ROUTER: If the event has an HTTP Method, it came from API Gateway (REST)
    if (event.httpMethod) {
        return await handleApiRequest(event);
    }
    // ROUTER: If the event has an info object, it came from AppSync
    else if (event.info && event.info.fieldName) {
        return await handleAppSyncRequest(event);
    }
    // ROUTER: If it doesn't have an HTTP method but has a device ID, it came from IoT Core
    else if (event.device || event.deviceId) {
        return await handleIotEvent(event);
    }
    // Unknown event type
    else {
        console.error("Unknown event source");
        return { statusCode: 400, body: "Unknown event source" };
    }
};

// ========================================================================
// 2. APPSYNC GRAPHQL PROCESSING LOGIC
// ========================================================================
async function handleAppSyncRequest(event) {
    const fieldName = event.info.fieldName;
    const args = event.arguments;

    // In Cognito user pools, the user ID is in identity.sub
    const userId = event.identity ? event.identity.sub : null;

    const respond = (statusCode, body) => ({
        statusCode,
        body: JSON.stringify(body)
    });

    try {
        if (fieldName === 'getInventoryStatus') {
            // AppSync expects the raw object/array, not a stringified JSON body
            const res = await getInventoryStatus(args.deviceId);
            return JSON.parse(res.body);
        } else if (fieldName === 'getActivityTimeline') {
            const res = await getActivityTimeline(args.deviceId, { docClient, respond, ACTIVITY_TABLE });
            return JSON.parse(res.body);
        } else if (fieldName === 'getDevices') {
            const res = await getDevices(userId);
            return JSON.parse(res.body);
        } else if (fieldName === 'getHealthMetrics') {
            const res = await getHealthMetrics(args.deviceId, args.range || 'week', args.dateStr || null, userId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE, USER_SETTINGS_TABLE });
            return JSON.parse(res.body);
        } else if (fieldName === 'getShoppingList') {
            const res = await getShoppingList(args.deviceId);
            return JSON.parse(res.body);
        } else if (fieldName === 'getPredictions') {
            const res = await getPredictions(args.deviceId, { docClient, respond, INVENTORY_TABLE });
            return JSON.parse(res.body);
        } else if (fieldName === 'getInsights') {
            const res = await getInsights(args.deviceId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE });
            return JSON.parse(res.body);
        } else if (fieldName === 'pairDevice') {
            const res = await pairDevice(args.deviceId, args.dataCount, userId);
            if (res.statusCode !== 200) {
                const body = JSON.parse(res.body);
                throw new Error(body.error || "Failed to pair device");
            }
            return true;
        } else if (fieldName === 'saveDeviceConfig') {
            const res = await saveDeviceConfig(args.deviceId, args.labels);
            return true;
        } else if (fieldName === 'triggerDeviceCommand') {
            await sendMqtt(`kitchen/${args.deviceId}/commands`, { action: args.action });
            return true;
        } else if (fieldName === 'publishInventoryUpdate') {
            // Just return the arguments to be broadcasted by the subscription
            return {
                deviceId: args.deviceId,
                name: args.name,
                currentGrams: args.currentGrams
            };
        } else if (fieldName === 'publishDeviceAlert') {
            // Push alert to the physical ESP32 device via MQTT
            await sendMqtt(`kitchen/${args.deviceId}/commands`, {
                action: 'alert',
                message: args.message,
                sensorIndex: args.sensorIndex !== undefined ? args.sensorIndex : -1
            });
            return {
                deviceId: args.deviceId,
                message: args.message,
                timestamp: new Date().toISOString()
            };
        } else if (fieldName === 'publishShoppingListUpdate') {
            return {
                deviceId: args.deviceId,
                updatedAt: new Date().toISOString()
            };
        } else {
            throw new Error(`Unknown AppSync field name: ${fieldName}`);
        }
    } catch (err) {
        console.error("AppSync Error:", err);
        throw err;
    }
}

// ========================================================================
// 1. IOT CORE EVENT PROCESSING LOGIC
// ========================================================================
async function handleIotEvent(event) {
    try {
        const deviceId = event.device || event.deviceId;

        // Presence lifecycle event intercept
        if (event.eventType === 'connected' || event.eventType === 'disconnected') {
            // Ignore AWS IoT Web Console test clients and internal AWS tooling
            if (!deviceId || deviceId.startsWith('iotconsole-') || deviceId.startsWith('AWS_') || deviceId.includes('console')) {
                return { statusCode: 200, body: "Ignored non-device presence event" };
            }

            const isOnline = event.eventType === 'connected';

            // 1. Persist status in DynamoDB DEVICE_TABLE only if the device already exists (prevent dummy entries)
            try {
                await docClient.send(new UpdateCommand({
                    TableName: DEVICE_TABLE,
                    Key: { deviceId },
                    UpdateExpression: "SET isOnline = :o, lastSeenAt = :ls",
                    ConditionExpression: "attribute_exists(deviceId)",
                    ExpressionAttributeValues: {
                        ":o": isOnline,
                        ":ls": Date.now()
                    }
                }));
            } catch (err) {
                if (err.name !== 'ConditionalCheckFailedException') {
                    console.error("Failed to update device online status in DynamoDB:", err);
                }
            }

            // 2. Broadcast via WebSocket for instant live UI update
            await broadcastWebSocketMessage(deviceId, {
                type: 'hardware_status',
                status: isOnline ? 'online' : 'offline',
                timestamp: Date.now()
            });

            if (event.eventType === 'connected') {
                try {
                    const configResp = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
                    if (configResp.Item && configResp.Item.labels && configResp.Item.labels.length > 0) {
                        const labels = configResp.Item.labels;

                        // Query INVENTORY_TABLE to fetch historical consumption & timestamps
                        const invResp = await docClient.send(new QueryCommand({
                            TableName: INVENTORY_TABLE,
                            KeyConditionExpression: "deviceId = :d",
                            ExpressionAttributeValues: { ":d": deviceId }
                        })).catch(() => ({ Items: [] }));

                        const invMap = {};
                        let latestConsumedAt = 0;
                        (invResp.Items || []).forEach(item => {
                            if (item.material) invMap[item.material] = item;
                            if (item.lastConsumedAt && item.lastConsumedAt > latestConsumedAt) {
                                latestConsumedAt = item.lastConsumedAt;
                            }
                        });

                        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
                        let lastDayStr = "--";
                        let lastTimeStr = "--:--";
                        if (latestConsumedAt > 0) {
                            const tzOffset = 5.5 * 60 * 60 * 1000;
                            const lastDate = new Date(latestConsumedAt + tzOffset);
                            lastDayStr = days[lastDate.getUTCDay()];
                            lastTimeStr = `${String(lastDate.getUTCHours()).padStart(2, '0')}:${String(lastDate.getUTCMinutes()).padStart(2, '0')}`;
                        }

                        const materialsList = labels.map((l, i) => {
                            const mName = l.name || l.material || l.materialName || `Sensor ${i}`;
                            const invItem = invMap[mName] || {};
                            return {
                                sensorIndex: i,
                                name: mName,
                                lastConsumed: invItem.lastConsumedAmount || 0,
                                lastWeight: invItem.lastConsumedAmount || 0,
                                minConsumption: l.minConsumptionDelta !== undefined ? Number(l.minConsumptionDelta) : (l.minDelta !== undefined ? Number(l.minDelta) : 1.5)
                            };
                        });
                        const mqttPayload = {
                            action: "config_update",
                            scaleCount: labels.length,
                            materials: materialsList,
                            lastDay: lastDayStr,
                            lastTime: lastTimeStr
                        };
                        await sendMqtt(`kitchen/${deviceId}/commands`, mqttPayload);
                        console.log(`[Config Sync] Sent config_update with historical data to ${deviceId}`);
                    }
                } catch (e) {
                    console.error("Failed to push config on connect:", e);
                }
            }

            return { statusCode: 200, body: "Presence broadcasted" };
        }

        // Intercept calibration events from ESP32 and broadcast them to the app
        if (event.event && event.event.startsWith('calibration_')) {
            const sIdx = event.sensorIndex !== undefined ? Number(event.sensorIndex) : 0;
            await broadcastWebSocketMessage(deviceId, {
                deviceId: deviceId,
                type: event.event,
                sensorIndex: sIdx,
                material: event.material || '',
                factor: event.factor || 1.0,
                timestamp: Date.now()
            });
            return { statusCode: 200, body: "Calibration event broadcasted" };
        }


        // Intercept presence events from Node B
        if (event.event === 'presence' || event.event === 'presence_update' || event.type === 'presence') {
            const isOccupied = event.occupied !== undefined ? Boolean(event.occupied) : true;
            let prevOccupied;

            // Persist current presence state to Device Table and capture previous state for deduplication
            try {
                const devRes = await docClient.send(new UpdateCommand({
                    TableName: DEVICE_TABLE,
                    Key: { deviceId },
                    UpdateExpression: "SET isOccupied = :occ, lastPresenceAt = :ts",
                    ExpressionAttributeValues: {
                        ":occ": isOccupied,
                        ":ts": Date.now()
                    },
                    ReturnValues: "UPDATED_OLD"
                }));
                if (devRes && devRes.Attributes && devRes.Attributes.isOccupied !== undefined) {
                    prevOccupied = Boolean(devRes.Attributes.isOccupied);
                }
            } catch (devErr) {
                console.warn(`[Presence Error] Failed to update device presence state:`, devErr);
            }

            if (prevOccupied === isOccupied) {
                console.log(`[Presence Dedup] Device ${deviceId} is already ${isOccupied ? 'occupied' : 'vacant'}; skipping duplicate Activity row.`);
                return { statusCode: 200, body: "Duplicate presence state ignored" };
            }

            // Save to Activity Timeline with standard presence fields
            await docClient.send(new PutCommand({
                TableName: ACTIVITY_TABLE,
                Item: {
                    deviceId,
                    timestamp: Date.now(),
                    type: 'presence',
                    material: 'Kitchen Area',
                    amount: 0,
                    title: isOccupied ? "User Entered" : "User Left",
                    description: isOccupied ? "Motion detected in the kitchen." : "No motion for 1 minute.",
                    occupied: isOccupied,
                    isPresence: true
                }
            }));
            
            // Broadcast via WebSockets for instant app UI updates
            await broadcastWebSocketMessage(deviceId, {
                deviceId,
                type: 'presence',
                occupied: isOccupied,
                isPresence: true,
                timestamp: Date.now()
            });
            
            return { statusCode: 200, body: "Presence event logged" };
        }

        const incomingWeight = event.weight;

        if (!deviceId || incomingWeight === undefined) {
            throw new Error("Missing required fields");
        }

        // Explicit flag from firmware: "device just woke up, here's current
        // state" — NOT a real consumption/refill/tare event. Older firmware
        // doesn't send this field at all, so isBootSync is simply undefined
        // for those devices and this has no effect on them.
        const isBootSync = event.event === 'boot_sync';

        // 1. Fetch material name from device config
        const configResp = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
        const deviceData = configResp.Item || {};
        const labels = deviceData.labels || [];

        const incomingSeq = event.seq;

        // Detect sensor index from event
        let sIdx = 0;
        if (event.sensorIndex !== undefined) {
            sIdx = parseInt(event.sensorIndex);
        } else if (event.index !== undefined) {
            sIdx = parseInt(event.index);
        }

        const sensorConfig = labels[sIdx] || {};
        const incomingMaterial = event.name || event.material;

        // Canonical Material Resolution:
        // Prioritize custom name in DEVICE_TABLE (e.g. "Coffee") over generic defaults ("Scale 1", "Sensor 0")
        let material = "";
        const cfgName = (sensorConfig.name || sensorConfig.materialName || "").trim();
        const incName = (incomingMaterial || "").trim();
        const isGeneric = (n) => !n || n.startsWith("Sensor ") || n.startsWith("Scale ") || n === "Sensor" || n === "Material";

        if (!isGeneric(cfgName)) {
            material = cfgName;
        } else if (!isGeneric(incName)) {
            material = incName;
        } else {
            material = cfgName || incName || `Scale_${sIdx + 1}`;
        }

        const weeklyLimit = sensorConfig.weeklyLimit || sensorConfig.weeklyHealthLimit || 0;
        const configuredCapacity = sensorConfig.capacity || sensorConfig.containerCapacity || 0;

        if (!material) {
            console.log("Material not specified in event or config.");
            return { statusCode: 200, body: "Material unknown" };
        }

        // Retry loop for optimistic locking
        let retries = 0;
        const MAX_RETRIES = 5;
        let updatedInventory = null;
        let type = null;
        let amount = 0;
        let isConsumption = false;
        let isSettleCorrection = false;
        let oldWeight = 0;
        let newCurrentWeight = 0;
        let stockPercentValue = 0;
        let resetToday = false;
        let resetWeek = false;
        let isHumanPresent = event.occupied !== undefined ? Boolean(event.occupied) : true;
        let isUnattended = false;

        while (retries < MAX_RETRIES) {
            // 2. Fetch current inventory state
            const invResp = await docClient.send(new GetCommand({ TableName: INVENTORY_TABLE, Key: { deviceId, material } }));
            const itemExists = Boolean(invResp.Item);
            let currentInv = invResp.Item || {
                currentWeight: 0,
                consumedToday: 0,
                consumedYesterday: 0,
                consumedThisWeek: 0,
                capacity: 0,
                lastConsumedAt: 0,
                lastConsumedAmount: 0,
                dailyHistory: {}
            };

            // Dedupe check per-material instead of per-device to handle rapid parallel boot_syncs
            const lastSeenSeq = currentInv.lastSeq || 0;
            if (incomingSeq !== undefined && incomingSeq <= lastSeenSeq) {
                console.log(`Warning: Event seq=${incomingSeq} is <= lastSeen=${lastSeenSeq}. Device may have been reflashed. Allowing event to proceed.`);
                // return { statusCode: 200, body: "Duplicate event ignored" };
            }

            oldWeight = currentInv.currentWeight || 0;
            const currentVersion = currentInv.version || 0;
            const delta = incomingWeight - oldWeight;
            const absoluteDelta = Math.abs(delta);

            type = null;
            amount = 0;
            isConsumption = false;
            isSettleCorrection = false;
            let skipWeightUpdate = false;

            const isExplicitConsumption = event.action === 'consumption' || event.type === 'consumption' || event.event === 'consumption';
            const isExplicitRefill = event.action === 'refill' || event.type === 'refill' || event.event === 'refill';
            const isLiftCycle = event.event === 'lift_cycle' || isExplicitConsumption || isExplicitRefill ||
                                (event.delta !== undefined && Math.abs(Number(event.delta)) >= 1.0);

            const isTare = event.event === 'tare' || event.isTare === true;

            // Physical Container Removal / Lift Gate:
            // If the tared container was physically removed or lifted from the scale:
            // Model A (tared with container): incomingWeight < -5.0g
            // Model B (tared empty/raw scale): container lifted off, weight drops to near zero (<= 5.0g) while oldWeight was >= 15.0g
            // This is a PHYSICAL LIFT (in-air), NOT a consumption!
            const isContainerLifted = !isTare && !isLiftCycle && (incomingWeight < -5.0 || (oldWeight >= 15.0 && incomingWeight <= 5.0));

            if (isContainerLifted) {
                console.log(`[Container Lifted] Physical removal detected on ${material}: incoming=${incomingWeight}g, baseline=${oldWeight}g. Not a consumption.`);
                if (itemExists) {
                    try {
                        await docClient.send(new UpdateCommand({
                            TableName: INVENTORY_TABLE,
                            Key: { deviceId, material },
                            UpdateExpression: "SET lastLiftedAt = :lla",
                            ExpressionAttributeValues: { ":lla": Date.now() }
                        }));
                    } catch (liftErr) {
                        console.warn(`[Container Lifted] Failed to record lastLiftedAt for ${material}:`, liftErr);
                    }
                }
                updatedInventory = currentInv;
                break;
            }

            const lastLiftedAt = currentInv.lastLiftedAt || 0;
            const hadRecentPhysicalLift = lastLiftedAt > 0 && (Date.now() - lastLiftedAt) < 5 * 60 * 1000;
            const effectiveCap = configuredCapacity > 0 ? configuredCapacity : (currentInv.capacity || 1000);

            // Hard ceiling guard: reject readings above 110% of container capacity
            if (!isTare && incomingWeight > effectiveCap * 1.1) {
                console.warn(`[Spike Guard] Reading ${incomingWeight}g on ${material} exceeds 110% capacity (${effectiveCap}g); ignoring.`);
                type = null;
                amount = 0;
                isConsumption = false;
                updatedInventory = currentInv;
                break;
            }

            // Clear stale pending spike if incoming weight returned near baseline
            const hasPendingSpike = (currentInv.pendingSpikeAt || 0) > 0 && (Date.now() - currentInv.pendingSpikeAt) <= 30000;
            const spikeConfirmed = hasPendingSpike && Math.abs(incomingWeight - currentInv.pendingSpikeWeight) <= 5.0;
            let clearPendingSpike = hasPendingSpike && !spikeConfirmed;

            if (isBootSync) {
                // Explicit boot-sync event: the device just rebooted and is
                // reporting its current state.
                const syncDelta = Math.round((incomingWeight - oldWeight) * 10) / 10;
                const isImplausibleSpike = incomingWeight > effectiveCap * 1.1 || incomingWeight < -5.0;
                if (isImplausibleSpike) {
                    console.warn(`[BootSync Warning] Implausible offline shift of ${syncDelta}g on ${material} (old=${oldWeight}g, incoming=${incomingWeight}g); ignoring to prevent phantom inventory spike.`);
                    skipWeightUpdate = true;
                } else if (Math.abs(syncDelta) > 300.0 && !spikeConfirmed) {
                    console.warn(`[Spike Guard] Holding >300g boot_sync jump (${oldWeight}g -> ${incomingWeight}g) on ${material} for 2nd reading confirmation.`);
                    if (itemExists) {
                        try {
                            await docClient.send(new UpdateCommand({
                                TableName: INVENTORY_TABLE,
                                Key: { deviceId, material },
                                UpdateExpression: "SET pendingSpikeWeight = :psw, pendingSpikeAt = :psa",
                                ExpressionAttributeValues: { ":psw": incomingWeight, ":psa": Date.now() }
                            }));
                        } catch (psErr) {
                            console.warn(`[Spike Guard] Failed to save pendingSpike for ${material}:`, psErr);
                        }
                    }
                    updatedInventory = currentInv;
                    break;
                } else if (Math.abs(syncDelta) >= 5.0) {
                    const syncType = syncDelta > 0 ? 'refill' : 'consumption';
                    try {
                        await docClient.send(new PutCommand({
                            TableName: ACTIVITY_TABLE,
                            Item: {
                                deviceId,
                                timestamp: Date.now(),
                                type: syncType,
                                material,
                                amount: Math.abs(syncDelta),
                                remainingWeight: Math.round(incomingWeight * 10) / 10,
                                occupied: true,
                                isUnattended: false,
                                isBootSync: true,
                                title: `Hardware Sync (${material})`,
                                description: `Appliance boot sync reconciled an offline weight shift of ${syncDelta > 0 ? '+' : ''}${syncDelta}g.`
                            }
                        }));
                        console.log(`[BootSync] Logged offline shift of ${syncDelta}g for ${material}`);
                    } catch (bsErr) {
                        console.error("[BootSync Error] Failed to log boot sync activity:", bsErr);
                    }
                    if (spikeConfirmed) clearPendingSpike = true;
                } else {
                    skipWeightUpdate = true;
                }
                type = null;
                amount = 0;
            } else if (isTare) {
                if (currentInv.lastEventType === 'tare' && (Date.now() - (currentInv.lastEventAt || 0)) < 10000) {
                    console.log(`[Cloud Brain: Dedup Tare] Tare already logged for ${material} within 10s; skipping duplicate Activity row.`);
                    type = null;
                    amount = 0;
                    skipWeightUpdate = true;
                } else {
                    type = 'tare';
                    amount = 0;
                }
                clearPendingSpike = true;
            } else if (event.event === 'live_weight') {
                // If a >300g pending spike was held, confirm it on matching live_weight
                if (spikeConfirmed && Math.abs(incomingWeight - oldWeight) > 300.0) {
                    const confDelta = Math.round((incomingWeight - oldWeight) * 10) / 10;
                    type = confDelta > 0 ? 'refill' : 'consumption';
                    isConsumption = confDelta < 0;
                    amount = Math.abs(confDelta);
                    clearPendingSpike = true;
                    console.log(`[Spike Guard] Confirmed >300g ${type} of ${amount}g on ${material} via 2nd reading.`);
                } else if (oldWeight <= 5.0 && incomingWeight >= 10.0 && incomingWeight <= effectiveCap * 1.1) {
                    // Catch missed initial/post-tare refill if live_weight jumps from empty/tared (<= 5g) to >= 10g
                    type = 'refill';
                    isConsumption = false;
                    amount = Math.round((incomingWeight - oldWeight) * 10) / 10;
                    console.log(`[Cloud Brain: LiveWeight Refill] Detected post-tare/empty refill of ${amount}g on ${material} (${oldWeight}g -> ${incomingWeight}g).`);
                } else {
                    // Normal live_weight telemetry must NEVER overwrite Inventory.currentWeight or log activity
                    type = null;
                    amount = 0;
                    isConsumption = false;
                    skipWeightUpdate = true;
                }
            } else if ((event.event && event.event.startsWith('calib')) || event.event === 'calibration') {
                // Calibration sequences must NEVER generate activity events or drift inventory weight
                type = null;
                amount = 0;
                isConsumption = false;
                skipWeightUpdate = true;
            } else {
                // STRICT PHYSICAL EVENT CONTRACT & UNIVERSAL WEIGHT CLASSIFICATION:
                // When no physical container lift was observed recently, enforce a symmetric 3.0g minimum
                // to filter out stationary load-cell oscillation (±1.5g–1.8g).
                const baseMinConsumption = sensorConfig.minConsumptionDelta !== undefined ? Number(sensorConfig.minConsumptionDelta) : (sensorConfig.minDelta !== undefined ? Number(sensorConfig.minDelta) : 1.5);
                const baseMinRefill = sensorConfig.minRefillDelta !== undefined ? Number(sensorConfig.minRefillDelta) : 2.0;
                const minConsumption = hadRecentPhysicalLift ? baseMinConsumption : Math.max(3.0, baseMinConsumption);
                const minRefill = hadRecentPhysicalLift ? baseMinRefill : Math.max(3.0, baseMinRefill);

                // Evaluate against the Cloud Brain's min consumption/refill thresholds
                if (isExplicitRefill) {
                    const recentRefill = currentInv.lastEventType === 'refill' && (Date.now() - (currentInv.lastEventAt || 0)) < 10000;
                    if (recentRefill && Math.abs(incomingWeight - oldWeight) < minRefill) {
                        console.log(`[Cloud Brain: Dedup Refill] Refill on ${material} already logged within 10s (old=${oldWeight}g -> incoming=${incomingWeight}g); skipping duplicate Activity row.`);
                        type = null;
                        isConsumption = false;
                        amount = 0;
                        skipWeightUpdate = true;
                    } else {
                        const rawRefill = event.delta !== undefined ? Math.round(Math.abs(Number(event.delta)) * 10) / 10 : Math.round(Math.abs(incomingWeight - (event.preLiftWeight || oldWeight)) * 10) / 10;
                        if (rawRefill >= minRefill) {
                            type = 'refill';
                            isConsumption = false;
                            amount = rawRefill;
                        } else {
                            console.log(`[Cloud Brain: Sub-threshold Refill] Refill delta of ${rawRefill}g on ${material} below minRefill (${minRefill}g); absorbed without activity log.`);
                            type = null;
                            isConsumption = false;
                            amount = 0;
                            skipWeightUpdate = true;
                        }
                    }
                } else if (isExplicitConsumption) {
                    const recentCons = currentInv.lastEventType === 'consumption' && (Date.now() - (currentInv.lastEventAt || 0)) < 10000;
                    if (recentCons && Math.abs(oldWeight - incomingWeight) < minConsumption) {
                        console.log(`[Cloud Brain: Dedup Consumption] Consumption on ${material} already logged within 10s (old=${oldWeight}g -> incoming=${incomingWeight}g); skipping duplicate Activity row.`);
                        type = null;
                        isConsumption = false;
                        amount = 0;
                        skipWeightUpdate = true;
                    } else {
                        const rawConsumption = event.delta !== undefined ? Math.round(Math.abs(Number(event.delta)) * 10) / 10 : Math.round(Math.abs((event.preLiftWeight || oldWeight) - incomingWeight) * 10) / 10;
                        if (rawConsumption >= minConsumption) {
                            type = 'consumption';
                            isConsumption = true;
                            amount = rawConsumption;
                        } else {
                            console.log(`[Cloud Brain: Sub-threshold Consumption] Consumption delta of ${rawConsumption}g on ${material} below minConsumption (${minConsumption}g); absorbed without activity log.`);
                            type = null;
                            isConsumption = false;
                            amount = 0;
                            skipWeightUpdate = true;
                        }
                    }
                } else {
                    // Unannotated weight change:
                    // Positive weightDrop means material was removed (consumption)
                    // Negative weightDrop means material was added (refill)
                    let weightDrop = 0;
                    if (isLiftCycle && event.preLiftWeight !== undefined && Number(event.preLiftWeight) > 0) {
                        weightDrop = Number(event.preLiftWeight) - incomingWeight;
                    } else {
                        weightDrop = oldWeight - incomingWeight;
                    }

                    if (weightDrop <= -minRefill) {
                        type = 'refill';
                        isConsumption = false;
                        amount = Math.round(Math.abs(weightDrop) * 10) / 10;
                    } else if (weightDrop >= minConsumption) {
                        // Guard against container lift masquerading as consumption
                        if (oldWeight >= 15.0 && incomingWeight <= 5.0) {
                            console.log(`[Container Lifted] Skipping consumption on ${material}: dropped to ${incomingWeight}g from ${oldWeight}g.`);
                            type = null;
                            amount = 0;
                            isConsumption = false;
                            skipWeightUpdate = true;
                        } else {
                            type = 'consumption';
                            isConsumption = true;
                            amount = Math.round(Math.abs(weightDrop) * 10) / 10;
                        }
                    } else {
                        // Stationary baseline or drift below threshold (< minConsumption):
                        console.log(`[Stationary Baseline] Reading received for ${material} (${incomingWeight}g, baseline: ${oldWeight}g). Delta ${Math.round(weightDrop*10)/10}g below threshold; skipping activity logging.`);
                        type = null;
                        amount = 0;
                        isConsumption = false;
                        skipWeightUpdate = true;
                    }
                }
            }

            // --- 2-READING SPIKE CONFIRMATION FOR LARGE NORMAL-EVENT JUMPS (> 300g) ---
            if ((type === 'refill' || type === 'consumption') && amount > 300.0) {
                if (spikeConfirmed) {
                    console.log(`[Spike Guard] Confirmed >300g ${type} of ${amount}g on ${material} via 2nd reading.`);
                    clearPendingSpike = true;
                } else {
                    console.warn(`[Spike Guard] Holding >300g ${type} (${oldWeight}g -> ${incomingWeight}g) on ${material} for 2nd reading confirmation.`);
                    if (itemExists) {
                        try {
                            await docClient.send(new UpdateCommand({
                                TableName: INVENTORY_TABLE,
                                Key: { deviceId, material },
                                UpdateExpression: "SET pendingSpikeWeight = :psw, pendingSpikeAt = :psa",
                                ExpressionAttributeValues: { ":psw": incomingWeight, ":psa": Date.now() }
                            }));
                        } catch (psErr) {
                            console.warn(`[Spike Guard] Failed to save pendingSpike for ${material}:`, psErr);
                        }
                    }
                    type = null;
                    amount = 0;
                    isConsumption = false;
                    updatedInventory = currentInv;
                    break;
                }
            }

            // --- RAPID REVERSAL & MECHANICAL BOUNCE FILTER ---
            // Apply ghost filter to small jitter (<= 10g) whenever no recent physical lift was observed.
            const lastEventTime = currentInv.lastEventAt || 0;
            const timeSinceLastEvent = Date.now() - lastEventTime;
            const lastAmount = currentInv.lastEventAmount || currentInv.lastConsumedAmount || 0;
            const lastType = currentInv.lastEventType || (currentInv.lastConsumedAmount ? 'consumption' : '');

            const isRapidReversal = !hadRecentPhysicalLift && type && lastType && timeSinceLastEvent < 45000 &&
                                    amount <= 10.0 && lastAmount <= 10.0 &&
                                    Math.abs(amount - lastAmount) <= 3.0 &&
                                    ((lastType === 'refill' && type === 'consumption') ||
                                     (lastType === 'consumption' && type === 'refill'));

            // Mechanical settle bounce: e.g. platform vibration causes an initial delta
            // followed within 15 seconds by a partial settle rebound (<= 60% of original delta)
            const isMechanicalBounce = !hadRecentPhysicalLift && type && lastType && timeSinceLastEvent < 15000 &&
                                       amount <= 10.0 && lastAmount <= 10.0 &&
                                       ((lastType === 'consumption' && type === 'refill' && amount <= lastAmount * 0.6) ||
                                        (lastType === 'refill' && type === 'consumption' && amount <= lastAmount * 0.6));

            if (isRapidReversal) {
                console.log(`[Ghost Filter] Rapid reversal detected on ${material}: ${lastType} ${lastAmount}g followed by ${type} ${amount}g in ${Math.round(timeSinceLastEvent/1000)}s. Neutralizing.`);
                if (lastType === 'consumption') {
                    currentInv.consumedToday = Math.max(0, (currentInv.consumedToday || 0) - lastAmount);
                    currentInv.consumedThisWeek = Math.max(0, (currentInv.consumedThisWeek || 0) - lastAmount);
                }
                isSettleCorrection = true;
                type = null;
                isConsumption = false;
                skipWeightUpdate = true;
            } else if (isMechanicalBounce) {
                console.log(`[Ghost Filter] Mechanical settle bounce detected on ${material}: ${lastType} ${lastAmount}g followed by ${type} ${amount}g in ${Math.round(timeSinceLastEvent/1000)}s.`);
                if (lastType === 'consumption' && type === 'refill') {
                    currentInv.consumedToday = Math.max(0, (currentInv.consumedToday || 0) - amount);
                    currentInv.consumedThisWeek = Math.max(0, (currentInv.consumedThisWeek || 0) - amount);
                    isSettleCorrection = true;
                    type = null;
                    isConsumption = false;
                    skipWeightUpdate = true;
                } else if (lastType === 'refill' && type === 'consumption') {
                    isSettleCorrection = true;
                    type = null;
                    isConsumption = false;
                    skipWeightUpdate = true;
                }
            }

            // --- UNATTENDED PRESENCE GATE (Both Consumption & Refill) ---
            // Determine human presence from event payload, device record, or fallback
            if (event.occupied !== undefined) {
                isHumanPresent = Boolean(event.occupied);
            } else if (deviceData.isOccupied !== undefined) {
                isHumanPresent = Boolean(deviceData.isOccupied);
            } else {
                isHumanPresent = true; // Fallback only if no PIR presence telemetry configured
            }

            // Flag unattended shifts for analytics, but do NOT discard valid consumption/refill
            isUnattended = !isTare && !isHumanPresent;
            if (isUnattended && Boolean(type)) {
                console.log(`[Unattended Event] Shift of ${amount}g on ${material} (${type}) detected without active PIR presence.`);
            }

            const now = new Date();
            const tzOffset = 5.5 * 60 * 60 * 1000;
            const nowIST = new Date(now.getTime() + tzOffset);

            const lastIST = new Date(lastEventTime > 0 ? lastEventTime + tzOffset : 0);

            resetToday = false;
            resetWeek = false;

            if (lastEventTime > 0) {
                if (nowIST.getUTCDate() !== lastIST.getUTCDate() || nowIST.getUTCMonth() !== lastIST.getUTCMonth() || nowIST.getUTCFullYear() !== lastIST.getUTCFullYear()) {
                    resetToday = true;
                }

                const currentDay = nowIST.getUTCDay();
                const currentDiff = nowIST.getUTCDate() - currentDay + (currentDay === 0 ? -6 : 1);
                const startOfWeek = new Date(nowIST);
                startOfWeek.setUTCDate(currentDiff);
                startOfWeek.setUTCHours(0, 0, 0, 0);

                if (lastIST.getTime() < startOfWeek.getTime()) {
                    resetWeek = true;
                }
            }

            let newConsumedYesterday = currentInv.consumedYesterday || 0;
            if (resetToday) {
                const yesterdayIST = new Date(nowIST.getTime() - 24 * 60 * 60 * 1000);
                if (lastEventTime > 0 &&
                    yesterdayIST.getUTCFullYear() === lastIST.getUTCFullYear() &&
                    yesterdayIST.getUTCMonth() === lastIST.getUTCMonth() &&
                    yesterdayIST.getUTCDate() === lastIST.getUTCDate()) {
                    newConsumedYesterday = currentInv.consumedToday || 0;
                } else {
                    newConsumedYesterday = 0;
                }
            }
            newConsumedYesterday = Math.round(newConsumedYesterday * 10) / 10;

            // Count valid consumption towards metrics immediately
            const shouldCountConsumption = isConsumption;
            const newConsumedToday = Math.round(((resetToday ? 0 : (currentInv.consumedToday || 0)) + (shouldCountConsumption ? amount : 0)) * 10) / 10;
            const newConsumedThisWeek = Math.round(((resetWeek ? 0 : (currentInv.consumedThisWeek || 0)) + (shouldCountConsumption ? amount : 0)) * 10) / 10;
            // Persist live weight only for real events (not live_weight/sub-threshold drift)
            newCurrentWeight = skipWeightUpdate
                ? Math.max(0, Math.round(oldWeight * 10) / 10)
                : Math.max(0, Math.round(incomingWeight * 10) / 10);

            // Update permanent daily history map
            const dailyHistory = currentInv.dailyHistory || {};
            if (shouldCountConsumption && amount > 0) {
                const todayStr = nowIST.toISOString().split('T')[0];
                dailyHistory[todayStr] = Math.round(((dailyHistory[todayStr] || 0) + amount) * 10) / 10;
            }

            // Container Capacity: Rated volume configured by user/device, or defaults to 1000g.
            // NEVER inflated by transient weight or calibration containers (such as 1452.8g).
            let capacity = 1000;
            if (configuredCapacity > 0) {
                capacity = configuredCapacity;
            } else if (currentInv.capacity && currentInv.capacity > 0 && Math.abs(currentInv.capacity - 1452.8) > 0.1) {
                capacity = currentInv.capacity;
            } else {
                capacity = 1000;
            }

            let weeklyLimitExceeded = false;
            let weeklyPercent = 0;
            if (weeklyLimit > 0) {
                weeklyPercent = (newConsumedThisWeek / weeklyLimit) * 100;
                if (newConsumedThisWeek > weeklyLimit) weeklyLimitExceeded = true;
            }

            stockPercentValue = capacity > 0 ? Math.max(0, Math.min(100, Math.round((newCurrentWeight / capacity) * 100))) : 0;

            let extraUpdateExp = "";
            let extraExpValues = {};
            if (shouldCountConsumption) {
                extraUpdateExp += ", lastConsumedAmount = :lca, lastConsumedAt = :lcat";
                extraExpValues[":lca"] = amount;
                extraExpValues[":lcat"] = Date.now();
            } else if (type === 'tare') {
                extraUpdateExp += ", lastConsumedAmount = :lca, lastConsumedAt = :lcat";
                extraExpValues[":lca"] = 0;
                extraExpValues[":lcat"] = 0;
            }
            if (type) {
                extraUpdateExp += ", lastEventType = :let, lastEventAmount = :leam, lastLiftedAt = :llaReset";
                extraExpValues[":let"] = type;
                extraExpValues[":leam"] = amount;
                extraExpValues[":llaReset"] = 0;
            }
            if (clearPendingSpike || spikeConfirmed) {
                extraUpdateExp += ", pendingSpikeWeight = :pswReset, pendingSpikeAt = :psaReset";
                extraExpValues[":pswReset"] = 0;
                extraExpValues[":psaReset"] = 0;
            }
            if (type || isBootSync) {
                extraUpdateExp += ", lastEventAt = :lea";
                extraExpValues[":lea"] = Date.now();
            }
            if (incomingSeq !== undefined) {
                extraUpdateExp += ", lastSeq = :seq";
                extraExpValues[":seq"] = incomingSeq;
            }

            const updateParams = {
                TableName: INVENTORY_TABLE,
                Key: { deviceId, material },
                UpdateExpression: "SET currentWeight = :cw, consumedToday = :ct, consumedYesterday = :cy, consumedThisWeek = :ctw, #cap = :c, weeklyLimit = :wl, stockPercent = :sp, weeklyLimitExceeded = :wle, weeklyPercent = :wp, dailyHistory = :dh, version = :newVer" + extraUpdateExp,
                ExpressionAttributeNames: {
                    "#cap": "capacity"
                },
                ExpressionAttributeValues: {
                    ":cw": newCurrentWeight,
                    ":ct": newConsumedToday,
                    ":cy": newConsumedYesterday,
                    ":ctw": newConsumedThisWeek,
                    ":c": capacity,
                    ":wl": weeklyLimit,
                    ":sp": stockPercentValue,
                    ":wle": weeklyLimitExceeded,
                    ":wp": Math.max(0, weeklyPercent),
                    ":dh": dailyHistory,
                    ":newVer": currentVersion + 1,
                    ...extraExpValues
                },
                ReturnValues: "ALL_NEW"
            };

            // Conditionally update if version exists, or insert if new item
            if (itemExists && currentInv.version !== undefined && retries < 3) {
                updateParams.ConditionExpression = "version = :expectedVer";
                updateParams.ExpressionAttributeValues[":expectedVer"] = currentVersion;
            } else if (!itemExists) {
                updateParams.ConditionExpression = "attribute_not_exists(deviceId)";
            }

            try {
                const updateResult = await docClient.send(new UpdateCommand(updateParams));
                updatedInventory = updateResult.Attributes;
                break; // Success! Break out of the retry loop.
            } catch (err) {
                if (err.name === 'ConditionalCheckFailedException') {
                    console.warn(`Concurrency conflict detected on attempt ${retries + 1}. Retrying...`);
                    retries++;
                    // Add jitter
                    await new Promise(resolve => setTimeout(resolve, Math.random() * 100));
                } else {
                    console.error("Error executing UpdateCommand on InventoryTable:", err);
                    break;
                }
            }
        }

        if (!updatedInventory) {
            console.warn(`Inventory optimistic update did not return attributes after ${retries} attempts; using synthesized state.`);
            updatedInventory = {
                ...currentInv,
                currentWeight: newCurrentWeight,
                consumedToday: newConsumedToday,
                consumedThisWeek: newConsumedThisWeek,
                capacity: capacity,
                weeklyLimit: weeklyLimit,
                stockPercent: stockPercentValue
            };
        }



        if (type) {
            // Guarantee unique millisecond timestamp for DynamoDB sort key (deviceId, timestamp)
            const evTs = Number(event.timestamp || 0);
            const nowMs = Date.now();
            let finalTs = nowMs;
            if (evTs > 1600000000 && evTs < 2000000000) {
                const evMs = evTs * 1000;
                // If event timestamp is recent (within 10 minutes), use high-precision nowMs to avoid rounded second overwrites
                finalTs = (Math.abs(nowMs - evMs) < 600000) ? nowMs : evMs;
            } else if (evTs >= 2000000000) {
                finalTs = evTs;
            }

            try {
                await docClient.send(new PutCommand({
                    TableName: ACTIVITY_TABLE,
                    Item: {
                        deviceId,
                        timestamp: finalTs,
                        type,
                        material,
                        amount: Math.round(Math.abs(amount) * 10) / 10,
                        remainingWeight: Math.round(((updatedInventory && updatedInventory.currentWeight !== undefined) ? updatedInventory.currentWeight : newCurrentWeight) * 10) / 10,
                        occupied: isHumanPresent,
                        isUnattended: isUnattended,
                        title: type === 'tare' ? `Scale Zeroed` : (isConsumption ? (isUnattended ? `Unattended Shift (${material})` : `Used ${material}`) : `Refilled ${material}`),
                        description: type === 'tare' ? `The container was zeroed (Tared).` : `${Math.round(Math.abs(amount) * 10) / 10}g was ${isConsumption ? (isUnattended ? 'shifted without human presence.' : 'consumed.') : 'added.'}`
                    }
                }));
                console.log(`[Activity] Successfully logged ${type} of ${amount}g for ${material} on ${deviceId} to ${ACTIVITY_TABLE}`);
            } catch (actErr) {
                console.error(`[Activity Error] Failed to write to ${ACTIVITY_TABLE}:`, actErr);
            }

            const currentCapacity = updatedInventory.capacity || 1000;
            const previousStockPercent = currentCapacity > 0 ? Math.max(0, Math.round((oldWeight / currentCapacity) * 100)) : 0;
            const justBecameLowStock = previousStockPercent >= 10 && stockPercentValue < 10;
            const previousConsumedWeek = isConsumption ? updatedInventory.consumedThisWeek - amount : updatedInventory.consumedThisWeek;
            const currentWeeklyLimit = updatedInventory.weeklyLimit || 0;
            const justBreachedHealth = currentWeeklyLimit > 0 && previousConsumedWeek <= currentWeeklyLimit && updatedInventory.consumedThisWeek > currentWeeklyLimit;

            await checkAndSendPushNotifications(deviceId, material, justBecameLowStock, justBreachedHealth, type, amount);

            if (resetWeek) {
                await sendMqtt(`kitchen/${deviceId}/commands`, {
                    action: "alert",
                    message: "clear",
                    sensorIndex: sIdx
                });
            }

            if (isConsumption && currentWeeklyLimit > 0 && updatedInventory.consumedThisWeek > currentWeeklyLimit) {
                // The ESP32's drawCloudAlert splits blindly at 18 characters.
                // We pad the first line to exactly 18 chars so the material name starts cleanly on line 2.
                const line1 = "Limit Exceeded: "; // exactly 18 chars
                const excess = Math.round(updatedInventory.consumedThisWeek - currentWeeklyLimit);
                await sendMqtt(`kitchen/${deviceId}/commands`, {
                    action: "alert",
                    message: `${line1}${material} by ${excess}g`,
                    sensorIndex: sIdx,
                    toneId: 1
                });
            }

        }

        // Live WebSocket Broadcast for ALL readings (consumption, refill, tare, boot sync, or live weight)
        // This ensures the Flutter app's liveReadings stream updates in real-time without polling!
        const wsPayload = {
            deviceId,
            type: type || (isBootSync ? 'boot_sync' : 'live_weight'),
            material,
            amountGrams: amount || 0,
            currentWeightGrams: updatedInventory.currentWeight,
            occupied: isHumanPresent,
            isUnattended: isUnattended,
            timestamp: (type && typeof finalTs !== 'undefined') ? finalTs : Date.now()
        };
        await broadcastWebSocketMessage(deviceId, wsPayload);

        // Send MQTT back to device for OLED update only when an actual event occurs (consumption/refill/tare) or on boot sync.
        // Routine live_weight telemetry is broadcast to the mobile app via WebSocket above, and does NOT echo back to the device.
        if (type || isBootSync) {
            let lastConsumedAmount = updatedInventory.lastConsumedAmount || (isConsumption ? amount : 0);
            let lastConsumedAt = updatedInventory.lastConsumedAt || (isConsumption ? Date.now() : 0);
            let dayName = "--";
            let timeStr = "--:--";
            if (lastConsumedAt > 0) {
                const tzOffset = 5.5 * 60 * 60 * 1000;
                const dt = new Date(lastConsumedAt + tzOffset);
                const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
                dayName = days[dt.getUTCDay()];
                const hh = String(dt.getUTCHours()).padStart(2, '0');
                const mm = String(dt.getUTCMinutes()).padStart(2, '0');
                timeStr = `${hh}:${mm}`;
            }

            const oledPayload = {
                action: "update_dashboard",
                sensorIndex: sIdx,
                materialName: material,
                currentWeight: updatedInventory.currentWeight,
                lastConsumedWeight: lastConsumedAmount,
                lastConsumedDay: dayName,
                lastConsumedTime: timeStr,
                isNewConsumption: Boolean(isConsumption && amount > 0),
                consumedDelta: isConsumption ? amount : 0.0,
                isRefill: Boolean(type === 'refill'),
                refillDelta: type === 'refill' ? amount : 0.0
            };

            await sendMqtt(`kitchen/${deviceId}/commands`, oledPayload);
        } else {
            console.log(`[Hardware Suppression] Device ${deviceId} unoccupied; skipping OLED update_dashboard to keep hardware in sleep/quiet mode.`);
        }

        return { statusCode: 200, body: "IoT Event processed successfully" };
    } catch (err) {
        console.error("Error processing IoT event:", err);
        return { statusCode: 500, body: "Failed to process event" };
    }
}

async function checkAndSendPushNotifications(deviceId, material, isLowStock, isHealthBreach, eventType, amount) {
    if (!isLowStock && !isHealthBreach && !eventType) return;

    try {
        const payload = {
            type: 'alert',
            deviceId,
            material,
            isLowStock,
            isHealthBreach,
            eventType,
            amount
        };
        await lambdaClient.send(new InvokeCommand({
            FunctionName: process.env.REMINDERS_FUNCTION_NAME,
            InvocationType: "Event",
            Payload: JSON.stringify(payload)
        }));
    } catch (e) {
        console.error("Push Invocation error:", e);
    }
}

async function broadcastWebSocketMessage(deviceId, payload) {
    const wssEndpoint = process.env.WSS_ENDPOINT || `https://api.execute-api.${REGION}.amazonaws.com/production`;
    const apiGwClient = new ApiGatewayManagementApiClient({ endpoint: wssEndpoint });

    let connections = [];
    try {
        const res = await docClient.send(new QueryCommand({
            TableName: CONNECTIONS_TABLE,
            IndexName: "DeviceIdIndex",
            KeyConditionExpression: "deviceId = :d",
            ExpressionAttributeValues: { ":d": deviceId }
        }));
        connections = res.Items || [];
    } catch (e) {
        console.error("Failed to query connections:", e);
        return; // Don't crash the handler if WS fails
    }

    for (const conn of connections) {
        try {
            await apiGwClient.send(new PostToConnectionCommand({
                ConnectionId: conn.connectionId,
                Data: Buffer.from(JSON.stringify(payload))
            }));
        } catch (e) {
            if (e.name === 'GoneException') {
                // Remove stale connection
                await docClient.send(new DeleteCommand({ TableName: CONNECTIONS_TABLE, Key: { connectionId: conn.connectionId } }));
            } else {
                console.error("Failed to post to connection:", conn.connectionId, e);
            }
        }
    }
}

// ========================================================================
// 3. API GATEWAY HTTP ROUTING LOGIC
// ========================================================================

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

function extractUserEmail(event) {
    const authHeader = (event.headers && (event.headers.Authorization || event.headers.authorization)) || '';
    if (!authHeader) return null;
    const token = authHeader.replace('Bearer ', '');
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    try {
        const base64Str = parts[1].replace(/-/g, '+').replace(/_/g, '/');
        const payloadStr = Buffer.from(base64Str, 'base64').toString('utf8');
        const payload = JSON.parse(payloadStr);
        return payload.email || null;
    } catch (err) {
        return null;
    }
}

async function handleApiRequest(event) {
    const path = event.path || '';
    const method = event.httpMethod || 'GET';

    if (method === 'OPTIONS') return respond(200, {});

    try {
        let deviceId = (event.headers && event.headers['x-device-id']) || (event.queryStringParameters && event.queryStringParameters.deviceId) || 'default_device';

        // Authenticate all requests
        const userId = extractUserId(event);
        if (!userId) {
            return respond(401, { error: "Unauthorized. Missing or invalid token." });
        }

        // Enforce ownership for device-specific calls
        if (deviceId !== 'default_device' && path.includes('/devices/pair') === false) {
            const devRes = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
            if (!devRes.Item || devRes.Item.ownerId !== userId) {
                return respond(403, { error: "Forbidden. Device not owned by user." });
            }
        }

        if (path.includes('/kitchenos/v1/inventory/status') && method === 'GET') return await getInventoryStatus(deviceId);
        if (path.includes('/kitchenos/v1/health/metrics') && method === 'GET') {
            const range = (event.queryStringParameters && event.queryStringParameters.range) || 'week';
            const dateStr = (event.queryStringParameters && event.queryStringParameters.date) || null;
            return await getHealthMetrics(deviceId, range, dateStr, userId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE, USER_SETTINGS_TABLE });
        }
        if (path.includes('/kitchenos/v1/activity/timeline') && method === 'GET') return await getActivityTimeline(deviceId, { docClient, respond, ACTIVITY_TABLE });
        if (path.includes('/kitchenos/v1/inventory/shopping-list') && method === 'GET') return await getShoppingList(deviceId);
        if (path.includes('/kitchenos/v1/devices/pair') && method === 'POST') {
            const body = JSON.parse(event.body || '{}');
            return await pairDevice(body.deviceId, body.dataCount, userId);
        }
        if (path.includes('/kitchenos/v1/devices/command') && method === 'POST') {
            return await handleDeviceCommand(event);
        }
        if (path.includes('/kitchenos/v1/devices/config') && method === 'PUT') {
            const body = JSON.parse(event.body || '{}');
            return await saveDeviceConfig(body.deviceId, body.labels);
        }
        if (path.includes('/kitchenos/v1/devices') && method === 'GET') return await getDevices(userId);
        if (path.includes('/kitchenos/v1/predictions') && method === 'GET') return await getPredictions(deviceId, { docClient, respond, INVENTORY_TABLE });
        if (path.includes('/kitchenos/v1/insights') && method === 'GET') return await getInsights(deviceId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE });

        // Daily CSV Report - Direct Download
        if (path.includes('/kitchenos/v1/reports/download-csv') && method === 'GET') {
            const q = event.queryStringParameters || {};
            const startDate = q.startDate || q.date || null;
            const endDate = q.endDate || startDate;
            const targetDevice = q.deviceId || deviceId;
            const report = await generateDailyCsv(targetDevice, { startDate, endDate }, { docClient, ACTIVITY_TABLE, INVENTORY_TABLE, DEVICE_TABLE });
            return {
                statusCode: 200,
                headers: {
                    "Content-Type": "text/csv; charset=utf-8",
                    "Content-Disposition": `attachment; filename="${report.fileName}"`,
                    "Access-Control-Allow-Origin": "*",
                    "Access-Control-Expose-Headers": "Content-Disposition"
                },
                body: report.csvContent
            };
        }

        // CSV Report - Send via SES (Production us-east-1)
        if (path.includes('/kitchenos/v1/reports/send-email') && method === 'POST') {
            const body = JSON.parse(event.body || '{}');
            const targetDevice = body.deviceId || deviceId;
            const startDate = body.startDate || body.date || null;
            const endDate = body.endDate || startDate;

            let recipients = body.recipients || body.recipientEmails || (body.recipientEmail ? [body.recipientEmail] : []);
            if (!Array.isArray(recipients)) {
                recipients = String(recipients).split(',').map(s => s.trim()).filter(Boolean);
            }

            if (recipients.length === 0) {
                const userRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId } }));
                const savedEmail = userRes.Item?.dailyEmailReport?.recipientEmail;
                if (savedEmail) recipients.push(savedEmail);
            }
            if (recipients.length === 0) {
                const extracted = extractUserEmail(event);
                if (extracted) recipients.push(extracted);
            }
            if (recipients.length === 0) {
                return respond(400, { error: "Missing recipient email address." });
            }

            const report = await generateDailyCsv(targetDevice, { startDate, endDate }, { docClient, ACTIVITY_TABLE, INVENTORY_TABLE, DEVICE_TABLE });
            const result = await sendDailyReportEmail({
                toEmails: recipients,
                deviceId: targetDevice,
                deviceName: report.deviceName,
                dateLabel: report.dateLabel,
                csvContent: report.csvContent,
                fileName: report.fileName,
                summary: report.summary,
                validActivities: report.validActivities,
                inventoryMap: report.inventoryMap
            });

            return respond(200, {
                success: true,
                message: `Report successfully dispatched to ${recipients.join(', ')}`,
                messageId: result.messageId,
                fileName: report.fileName,
                dateLabel: report.dateLabel,
                summary: report.summary
            });
        }

        // Report Schedules Management API
        if (path.includes('/kitchenos/v1/reports/schedules')) {
            if (method === 'GET') {
                const schedulesRes = await docClient.send(new ScanCommand({ TableName: REPORT_SCHEDULES_TABLE }));
                return respond(200, { schedules: schedulesRes.Items || [] });
            }
            if (method === 'POST') {
                const body = JSON.parse(event.body || '{}');
                const scheduleId = body.scheduleId || `sched_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`;
                const item = {
                    scheduleId,
                    deviceId: body.deviceId || "all",
                    deviceName: body.deviceName || "All Fleet Appliances",
                    frequency: body.frequency || "daily",
                    recipients: Array.isArray(body.recipients) ? body.recipients : [body.recipients].filter(Boolean),
                    dateRangeType: body.dateRangeType || "today",
                    startDate: body.startDate || null,
                    endDate: body.endDate || null,
                    enabled: body.enabled !== false,
                    createdAt: body.createdAt || new Date().toISOString(),
                    updatedAt: new Date().toISOString(),
                    lastRunAt: body.lastRunAt || null,
                    lastStatus: body.lastStatus || null
                };
                await docClient.send(new PutCommand({ TableName: REPORT_SCHEDULES_TABLE, Item: item }));
                return respond(200, { success: true, schedule: item });
            }
            if (method === 'DELETE') {
                const q = event.queryStringParameters || {};
                const body = event.body ? JSON.parse(event.body) : {};
                const schedId = q.scheduleId || body.scheduleId;
                if (!schedId) return respond(400, { error: "scheduleId is required" });
                await docClient.send(new DeleteCommand({ TableName: REPORT_SCHEDULES_TABLE, Key: { scheduleId: schedId } }));
                return respond(200, { success: true, deletedScheduleId: schedId });
            }
        }

        return respond(404, { error: "Endpoint not found" });
    } catch (err) {
        console.error("API Error:", err);
        return respond(500, { error: "Internal Server Error", details: err.message });
    }
}

async function getInventoryStatus(deviceId) {
    const res = await docClient.send(new QueryCommand({ TableName: INVENTORY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId }, ConsistentRead: true }));

    const now = new Date();
    const tzOffset = 5.5 * 60 * 60 * 1000;
    const nowIST = new Date(now.getTime() + tzOffset);

    return respond(200, (res.Items || []).map(item => {
        let consumedToday = item.consumedToday || 0;
        let consumedYesterday = item.consumedYesterday || 0;
        let consumedThisWeek = item.consumedThisWeek || 0;

        const lastEventTime = item.lastEventAt || item.lastConsumedAt;
        if (lastEventTime) {
            const lastDate = new Date(lastEventTime);
            const lastIST = new Date(lastDate.getTime() + tzOffset);

            const isDifferentDay = nowIST.getUTCFullYear() !== lastIST.getUTCFullYear() ||
                                   nowIST.getUTCMonth() !== lastIST.getUTCMonth() ||
                                   nowIST.getUTCDate() !== lastIST.getUTCDate();

            if (nowIST.getTime() > lastIST.getTime() && isDifferentDay) {
                const yesterdayIST = new Date(nowIST.getTime() - 24 * 60 * 60 * 1000);
                if (yesterdayIST.getUTCFullYear() === lastIST.getUTCFullYear() &&
                    yesterdayIST.getUTCMonth() === lastIST.getUTCMonth() &&
                    yesterdayIST.getUTCDate() === lastIST.getUTCDate()) {
                    consumedYesterday = consumedToday;
                } else {
                    consumedYesterday = 0;
                }
                consumedToday = 0;
            }

            const currentDay = nowIST.getUTCDay();
            const currentDiff = nowIST.getUTCDate() - currentDay + (currentDay === 0 ? -6 : 1);
            const currentWeekStart = new Date(nowIST);
            currentWeekStart.setUTCDate(currentDiff);
            currentWeekStart.setUTCHours(0, 0, 0, 0);

            if (lastIST < currentWeekStart) {
                consumedThisWeek = 0;
            }
        }

        const nutrition = getNutrition(item.material, item.currentWeight || 0);

        return {
            deviceId: deviceId, // Required by AppSync schema (ID!)
            name: item.material, currentGrams: item.currentWeight || 0, capacityGrams: item.capacity || 1000,
            usedTodayGrams: consumedToday, usedYesterdayGrams: consumedYesterday, usedThisWeekGrams: consumedThisWeek,
            healthLimitGrams: item.weeklyLimit || 0, weeklyLimitBreached: item.weeklyLimitExceeded || false,
            lastConsumedGrams: item.lastConsumedAmount || null,
            lastConsumedAt: item.lastConsumedAt || null,
            calories: nutrition.calories,
            sodiumMg: nutrition.sodiumMg,
            sugarGrams: nutrition.sugarGrams,
            fatGrams: nutrition.fatGrams,
            // Legacy keys for REST compatibility and flutter app json parsing
            material: item.material,
            currentWeight: item.currentWeight || 0,
            capacity: item.capacity || 1000,
            consumedToday: consumedToday,
            consumedYesterday: consumedYesterday,
            consumedThisWeek: consumedThisWeek,
            weeklyLimit: item.weeklyLimit || 0,
            weeklyLimitExceeded: item.weeklyLimitExceeded || false,
            stockPercent: (item.capacity || 1000) > 0 ? ((item.currentWeight || 0) / (item.capacity || 1000)) * 100 : 0,
            weeklyPercent: (item.weeklyLimit || 0) > 0 ? (consumedThisWeek / item.weeklyLimit) * 100 : 0,
        };
    }));
}



async function getShoppingList(deviceId) {
    const res = await docClient.send(new QueryCommand({ TableName: INVENTORY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId } }));
    return respond(200, (res.Items || []).map(i => {
        let status = 'OK';
        if (i.stockPercent < 10) status = 'Critical';
        else if (i.stockPercent < 25) status = 'Low';
        return { name: i.material, currentGrams: i.currentWeight || 0, capacityGrams: i.capacity || 1000, urgency: status };
    }).filter(i => i.urgency !== 'OK'));
}



async function pairDevice(deviceId, dataCount, userId) {
    const existing = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
    if (existing.Item && existing.Item.ownerId && existing.Item.ownerId !== userId) {
        return respond(400, { error: "This device is already allocated. Try to pair with a different device!" });
    }

    await docClient.send(new PutCommand({ TableName: DEVICE_TABLE, Item: { deviceId, ownerId: userId, isPaired: 1, configured: false, dataCount: dataCount || 1, labels: existing.Item ? (existing.Item.labels || []) : [] } }));
    return respond(200, { success: true });
}

async function saveDeviceConfig(deviceId, labels) {
    let wasConfigured = false;
    try {
        const devResp = await docClient.send(new GetCommand({ TableName: DEVICE_TABLE, Key: { deviceId } }));
        wasConfigured = !!(devResp.Item && (devResp.Item.configured || devResp.Item.isPaired));

        await docClient.send(new UpdateCommand({
            TableName: DEVICE_TABLE,
            Key: { deviceId },
            UpdateExpression: "SET isPaired = :p, configured = :c, labels = :l, dataCount = :d",
            ExpressionAttributeValues: {
                ":p": 1,
                ":c": true,
                ":l": labels || [],
                ":d": (labels && labels.length > 0) ? labels.length : 1
            }
        }));
    } catch (e) {
        console.error("saveDeviceConfig DynamoDB Update failed:", e);
        throw new Error("saveDeviceConfig DynamoDB Update failed: " + e.message);
    }

    // Initialize/Update Inventory for each configured label with real-time limit check
    const labelList = labels || [];
    for (let idx = 0; idx < labelList.length; idx++) {
        const label = labelList[idx];
        const name = label.name || label.material || label.materialName;
        const capacity = label.capacity || label.containerCapacity;
        const weeklyLimit = label.weeklyLimit !== undefined ? label.weeklyLimit : (label.weeklyHealthLimit || 0);

        if (label && name) {
            try {
                // Fetch current inventory state to evaluate live breach against new limit
                const invResp = await docClient.send(new GetCommand({
                    TableName: INVENTORY_TABLE,
                    Key: { deviceId, material: name }
                }));
                const currentInv = invResp.Item || {};
                const consumedThisWeek = currentInv.consumedThisWeek || 0;
                const wasBreached = !!currentInv.weeklyLimitExceeded;

                let isBreachedNow = false;
                let weeklyPercent = 0;
                if (weeklyLimit > 0) {
                    weeklyPercent = (consumedThisWeek / weeklyLimit) * 100;
                    if (consumedThisWeek > weeklyLimit) {
                        isBreachedNow = true;
                    }
                }

                await docClient.send(new UpdateCommand({
                    TableName: INVENTORY_TABLE,
                    Key: { deviceId, material: name },
                    UpdateExpression: "SET #cap = :cap, weeklyLimit = :wl, currentWeight = if_not_exists(currentWeight, :zero), consumedToday = if_not_exists(consumedToday, :zero), consumedThisWeek = if_not_exists(consumedThisWeek, :zero), stockPercent = if_not_exists(stockPercent, :zero), weeklyLimitExceeded = :wle, weeklyPercent = :wp",
                    ExpressionAttributeNames: {
                        "#cap": "capacity"
                    },
                    ExpressionAttributeValues: {
                        ":cap": capacity || 1000,
                        ":wl": weeklyLimit || 0,
                        ":zero": 0,
                        ":wle": isBreachedNow,
                        ":wp": Math.max(0, weeklyPercent)
                    }
                }));

                // Immediately sync alert state to hardware nodes
                if (isBreachedNow) {
                    const line1 = "Limit Exceeded: ";
                    const excess = Math.round(consumedThisWeek - weeklyLimit);
                    await sendMqtt(`kitchen/${deviceId}/commands`, {
                        action: "alert",
                        message: `${line1}${name} by ${excess}g`,
                        sensorIndex: idx
                    });
                } else if (wasBreached && !isBreachedNow) {
                    // Limit was increased above consumed or set to 0 -> Clear node alert
                    await sendMqtt(`kitchen/${deviceId}/commands`, {
                        action: "alert",
                        message: "clear",
                        sensorIndex: idx
                    });
                }
            } catch (e) {
                console.error("Failed to update inventory for label:", e);
            }
        }
    }

    const topic = `kitchen/${deviceId}/commands`;

    // If already paired/configured, send lightweight config_update so Node A doesn't re-trigger pair screen
    const materialsList = labelList.map((l, i) => ({
        sensorIndex: i,
        name: l.name || l.material || l.materialName || `Sensor ${i}`,
        minConsumption: l.minConsumptionDelta !== undefined ? Number(l.minConsumptionDelta) : (l.minDelta !== undefined ? Number(l.minDelta) : 1.5)
    }));

    const mqttPayload = {
        action: wasConfigured ? "config_update" : "pair_confirm",
        scaleCount: labelList.length,
        materials: materialsList
    };

    await sendMqtt(topic, mqttPayload);
    return respond(200, { success: true });
}

async function handleDeviceCommand(event) {
    const body = JSON.parse(event.body || '{}');
    const deviceId = body.deviceId;
    const action = body.action;
    if (!deviceId || !action) return respond(400, { error: "Missing deviceId or action" });
    const payload = { action };
    if (body.sensorIndex !== undefined) payload.sensorIndex = Number(body.sensorIndex);
    await sendMqtt(`kitchen/${deviceId}/commands`, payload);
    return respond(200, { success: true });
}

const { IoTClient, DescribeEndpointCommand } = require("@aws-sdk/client-iot");

let cachedIotEndpoint = null;
async function getIotEndpoint() {
    if (cachedIotEndpoint) return cachedIotEndpoint;
    try {
        const client = new IoTClient({});
        const res = await client.send(new DescribeEndpointCommand({ endpointType: "iot:Data-ATS" }));
        cachedIotEndpoint = `https://${res.endpointAddress}`;
        return cachedIotEndpoint;
    } catch (e) {
        console.error("Failed to get IoT endpoint:", e);
        return null; // fallback
    }
}

async function sendMqtt(topic, payload) {
    try {
        const endpoint = await getIotEndpoint();
        const clientConfig = endpoint ? { endpoint } : {};
        const tempClient = new IoTDataPlaneClient(clientConfig);
        await tempClient.send(new PublishCommand({ topic, payload: Buffer.from(JSON.stringify(payload)) }));
    } catch (e) { console.error("MQTT Publish failed:", e); }
}

async function getDevices(userId) {
    let scanParams = {
        TableName: DEVICE_TABLE,
        ConsistentRead: true
    };
    if (userId) {
        scanParams.FilterExpression = "ownerId = :u OR attribute_not_exists(ownerId)";
        scanParams.ExpressionAttributeValues = { ":u": userId };
    }
    const res = await docClient.send(new ScanCommand(scanParams));
    return respond(200, (res.Items || []).map(i => ({
        id: i.deviceId, name: "Kitchen Scale", isConfigured: i.configured || false,
        dataCount: i.dataCount || 1,
        isOnline: Boolean(i.isOnline),
        lastSeenAt: i.lastSeenAt || null,
        sensors: (i.labels || []).map((l, idx) => ({ sensorIndex: idx, index: idx, materialName: l.name || l.materialName, containerCapacity: l.capacity || l.containerCapacity, weeklyHealthLimit: l.weeklyLimit || l.weeklyHealthLimit }))
    })));
}


function respond(statusCode, bodyObj) {
    return { statusCode, headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" }, body: JSON.stringify(bodyObj) };
}