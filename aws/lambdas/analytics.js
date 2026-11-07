const { QueryCommand, GetCommand } = require("@aws-sdk/lib-dynamodb");
const { getNutrition } = require('./nutrition');

async function getHealthMetrics(deviceId, range, dateStr, userId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE, USER_SETTINGS_TABLE }) {
    let householdSize = 1;
    if (userId) {
        try {
            const userRes = await docClient.send(new GetCommand({ TableName: USER_SETTINGS_TABLE, Key: { userId } }));
            if (userRes.Item && userRes.Item.householdSize) {
                householdSize = userRes.Item.householdSize;
            }
        } catch(e) {
            console.error("Failed to fetch user settings for householdSize", e);
        }
    }
    const targetDate = dateStr ? new Date(dateStr) : new Date();
    const tzOffset = 5.5 * 60 * 60 * 1000;
    const targetIST = new Date(targetDate.getTime() + tzOffset);
    targetIST.setUTCHours(0, 0, 0, 0);

    let startTs, endTs;
    if (range === 'day') {
        startTs = targetIST.getTime() - tzOffset;
        endTs = startTs + (24 * 60 * 60 * 1000) - 1;
    } else {
        const day = targetIST.getUTCDay();
        const diff = targetIST.getUTCDate() - day + (day === 0 ? -6 : 1); 
        const startOfWeekIST = new Date(targetIST);
        startOfWeekIST.setUTCDate(diff);
        startOfWeekIST.setUTCHours(0, 0, 0, 0);
        
        startTs = startOfWeekIST.getTime() - tzOffset;
        endTs = startTs + (7 * 24 * 60 * 60 * 1000) - 1;
    }

    const actRes = await docClient.send(new QueryCommand({
        TableName: ACTIVITY_TABLE,
        KeyConditionExpression: "deviceId = :d AND #ts BETWEEN :start AND :end",
        ExpressionAttributeNames: { "#ts": "timestamp" },
        ExpressionAttributeValues: { ":d": deviceId, ":start": startTs, ":end": endTs }
    }));
    const activities = actRes.Items || [];

    const consumedMap = {};
    const refilledMap = {};
    activities.forEach(act => {
        if (act.type === 'consumption') {
            consumedMap[act.material] = (consumedMap[act.material] || 0) + (act.amount || 0);
        } else if (act.type === 'refill') {
            refilledMap[act.material] = (refilledMap[act.material] || 0) + (act.amount || 0);
        }
    });

    const invRes = await docClient.send(new QueryCommand({ TableName: INVENTORY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId } }));
    const inventory = invRes.Items || [];

    const aggregates = inventory.map(i => {
        let consumed = consumedMap[i.material] || 0;
        consumed = Math.round((consumed / householdSize) * 10) / 10;
        
        const refilled = refilledMap[i.material] || 0;
        const limit = i.weeklyLimit || 0;
        const nutrition = getNutrition(i.material, consumed);
        return {
            material: i.material,
            consumedThisWeekGrams: consumed,
            totalRefilledGrams: refilled,
            weeklyLimitGrams: limit,
            isBreached: limit > 0 && consumed > limit,
            calories: nutrition.calories,
            sodiumMg: nutrition.sodiumMg,
            sugarGrams: nutrition.sugarGrams,
            fatGrams: nutrition.fatGrams
        };
    });

    // Generate daily consumption history trend
    const dailyConsumption = {};
    activities.forEach(act => {
        if (act.type === 'consumption') {
            const actDate = new Date(act.timestamp + tzOffset);
            const dateStr = actDate.toISOString().split('T')[0];
            if (!dailyConsumption[dateStr]) dailyConsumption[dateStr] = {};
            dailyConsumption[dateStr][act.material] = (dailyConsumption[dateStr][act.material] || 0) + (act.amount || 0);
        }
    });

    const history = [];
    const daysToGenerate = range === 'day' ? 1 : 7;
    let currentDayTs = startTs;
    
    for (let i = 0; i < daysToGenerate; i++) {
        const dayDate = new Date(currentDayTs + tzOffset);
        const dateStr = dayDate.toISOString().split('T')[0];
        const dayMap = dailyConsumption[dateStr] || {};
        
        const values = inventory.map(item => {
            let consumed = dayMap[item.material] || 0;
            return Math.round((consumed / householdSize) * 10) / 10;
        });
        
        // Store timestamp for the middle of the day for better chart rendering
        history.push({
            timestamp: currentDayTs + (12 * 60 * 60 * 1000),
            values: values
        });
        
        currentDayTs += (24 * 60 * 60 * 1000);
    }

    return respond(200, {
        aggregates: aggregates,
        history: history
    });
}

async function getActivityTimeline(deviceId, { docClient, respond, ACTIVITY_TABLE }) {
    const res = await docClient.send(new QueryCommand({ TableName: ACTIVITY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId }, ScanIndexForward: false, Limit: 500 }));
    return respond(200, (res.Items || []).map(i => {
        const nutrition = getNutrition(i.material, i.amount || 0);
        const isPresence = i.type === 'presence' || i.isPresence === true;
        const isOccupied = i.occupied !== undefined ? Boolean(i.occupied) : (i.title?.includes('Entered') || i.title?.includes('Occupied'));
        const isTare = i.type === 'tare' || i.event === 'tare' || (i.title?.toLowerCase().includes('zero') ?? false) || (i.title?.toLowerCase().includes('tare') ?? false);
        return {
            id: `${i.deviceId}_${i.timestamp}`, 
            happenedAt: new Date(i.timestamp).toISOString(),
            type: isPresence ? 'presence' : (isTare ? 'tare' : (i.type || 'consumption')),
            isConsumption: !isTare && i.type === 'consumption', 
            isRefill: !isTare && i.type === 'refill',
            isPresence: isPresence,
            isTare: isTare,
            occupied: isOccupied,
            amountGrams: i.amount || 0, 
            material: i.material || (isPresence ? 'Kitchen Area' : ''), 
            title: i.title, 
            description: i.description,
            calories: nutrition.calories,
            sodiumMg: nutrition.sodiumMg,
            sugarGrams: nutrition.sugarGrams,
            fatGrams: nutrition.fatGrams
        };
    }));
}

async function getPredictions(deviceId, { docClient, respond, INVENTORY_TABLE }) {
    const res = await docClient.send(new QueryCommand({ TableName: INVENTORY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId } }));
    return respond(200, (res.Items || []).map(i => {
        const dailyAvgGrams = (i.consumedThisWeek || 0) / 7;
        const daysRemaining = dailyAvgGrams > 0 ? Math.floor((i.currentWeight || 0) / dailyAvgGrams) : 999;
        return { material: i.material, dailyAvgGrams, daysRemaining: Math.max(0, daysRemaining) };
    }));
}

// --- Actual Machine Learning Model (K-Nearest Neighbors) ---
function knnPredict(features) {
    const k = 3; // Look at 3 nearest neighbors
    
    // Training Dataset: [[Hour, Presence, Consumption, IdleHours], "Label"]
    const trainingData = [
        [[18, 5, 4, 0], "🍳 Heavy Meal Prep"],
        [[12, 4, 3, 0], "🍳 Heavy Meal Prep"],
        [[8,  3, 2, 8], "🌅 Making Breakfast"],
        [[13, 3, 2, 4], "🥪 Making Lunch"],
        [[19, 3, 2, 5], "🍝 Making Dinner"],
        [[23, 1, 1, 2], "🍪 Late Night Snacking"],
        [[2,  2, 1, 4], "🍪 Late Night Snacking"],
        [[15, 1, 1, 2], "🍎 Grabbing a Snack"],
        [[10, 1, 0, 1], "🧹 Just Passing By / Cleaning"],
        [[14, 2, 0, 2], "🧹 Just Passing By / Cleaning"],
        [[20, 5, 0, 6], "🍕 Eating Takeout / Delivery?"],
        [[13, 4, 0, 4], "🥡 Eating Takeout for Lunch?"],
        [[8,  2, 0, 8], "☕ Just Grabbing Coffee / Water"],
        [[12, 0, 0, 25], "✈️ Away from Home / Vacation"],
        [[19, 0, 0, 9], "🏢 Away at Work / Out for the day"],
        [[12, 0, 0, 5], "⚠️ Skipped Breakfast (or sleeping in!)"]
    ];

    // Calculate Euclidean distance (with normalized feature weights)
    function distance(f1, f2) {
        let hDiff = Math.abs(f1[0] - f2[0]);
        if (hDiff > 12) hDiff = 24 - hDiff; // Time is cyclical
        hDiff = hDiff / 12; 
        
        let pDiff = Math.abs(f1[1] - f2[1]) / 10;
        let cDiff = Math.abs(f1[2] - f2[2]) / 5;
        let idleDiff = Math.abs(f1[3] - f2[3]) / 24;

        return Math.sqrt(hDiff*hDiff + pDiff*pDiff + cDiff*cDiff + idleDiff*idleDiff);
    }

    // Find nearest neighbors
    const distances = trainingData.map(d => ({ label: d[1], dist: distance(features, d[0]) }));
    distances.sort((a, b) => a.dist - b.dist);
    
    // Vote among top K
    const votes = {};
    for (let i = 0; i < k; i++) {
        const lbl = distances[i].label;
        votes[lbl] = (votes[lbl] || 0) + 1;
    }
    
    return Object.keys(votes).reduce((a, b) => votes[a] > votes[b] ? a : b);
}

function predictKitchenStatus(recentActivities) {
    if (!recentActivities || recentActivities.length === 0) return "💤 Idle";
    
    const sorted = recentActivities.sort((a,b) => b.timestamp - a.timestamp);
    const newest = sorted[0];
    const now = Date.now();
    
    const tzOffset = 5.5 * 60 * 60 * 1000;
    const currentHour = new Date(now + tzOffset).getUTCHours();

    const hoursSinceLastActivity = (now - newest.timestamp) / (1000 * 60 * 60);
    const thirtyMinsAgo = now - (30 * 60 * 1000);
    const recent = sorted.filter(a => a.timestamp >= thirtyMinsAgo);
    
    let presenceCount = 0;
    let consumptionCount = 0;
    recent.forEach(e => {
        if (e.type === 'presence') presenceCount++;
        if (e.type === 'consumption') consumptionCount++;
    });

    if (recent.length === 0 && hoursSinceLastActivity < 4) return "💤 Idle";

    // Pass features to the ML Model: [Hour, Presence Count, Consumption Count, Idle Hours]
    return knnPredict([currentHour, presenceCount, consumptionCount, hoursSinceLastActivity]);
}

async function getInsights(deviceId, { docClient, respond, INVENTORY_TABLE, ACTIVITY_TABLE }) {
    const res = await docClient.send(new QueryCommand({ TableName: INVENTORY_TABLE, KeyConditionExpression: "deviceId = :d", ExpressionAttributeValues: { ":d": deviceId } }));
    const items = res.Items || [];
    
    let mlStatus = "💤 Idle";
    if (ACTIVITY_TABLE) {
        try {
            const actRes = await docClient.send(new QueryCommand({
                TableName: ACTIVITY_TABLE, 
                KeyConditionExpression: "deviceId = :d", 
                ExpressionAttributeValues: { ":d": deviceId },
                ScanIndexForward: false,
                Limit: 20
            }));
            mlStatus = predictKitchenStatus(actRes.Items || []);
        } catch(e) {
            console.error("Failed to fetch activity for ML status:", e);
        }
    }
    
    if (items.length === 0) {
        return respond(200, { score: 0, healthFraction: 0, wasteFraction: 0, freshnessFraction: 0, currentStatus: mlStatus });
    }

    let itemsWithLimits = 0;
    let breachedItems = 0;
    let staleItems = 0;

    const now = Date.now();
    const SEVEN_DAYS_MS = 7 * 24 * 60 * 60 * 1000;

    items.forEach(i => {
        if (i.weeklyLimit > 0) {
            itemsWithLimits++;
            if (i.weeklyLimitExceeded) breachedItems++;
        }
        
        const lastEvent = i.lastEventAt || i.lastConsumedAt || 0;
        if (lastEvent > 0 && (now - lastEvent) > SEVEN_DAYS_MS) {
            staleItems++;
        }
    });

    const healthFraction = itemsWithLimits > 0 ? 1.0 - (breachedItems / itemsWithLimits) : 1.0;
    const freshnessFraction = 1.0 - (staleItems / items.length);
    const wasteFraction = 0.05;

    const score = Math.round((healthFraction * 0.6 + freshnessFraction * 0.4) * 100);

    return respond(200, { score, healthFraction, wasteFraction, freshnessFraction, currentStatus: mlStatus });
}

module.exports = {
    getHealthMetrics,
    getActivityTimeline,
    getPredictions,
    getInsights
};
