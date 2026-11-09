/**
 * KitchenOS — Daily Report & CSV Export Engine
 * 
 * Features:
 * 1. Queries DynamoDB ACTIVITY_TABLE & INVENTORY_TABLE for a selected device and day (IST).
 * 2. Compiles an RFC-4180 compliant .csv spreadsheet of all spice consumption, refills, tares, and limits.
 * 3. Packages a MIME multipart email with the .csv file attached.
 * 4. Dispatches the email via Amazon SES configured in the production region (us-east-1).
 * 5. Supports on-demand API generation, custom recipient emails, and scheduled EventBridge triggers.
 */

const { QueryCommand, GetCommand, ScanCommand } = require("@aws-sdk/lib-dynamodb");
const { SESClient, SendRawEmailCommand } = require("@aws-sdk/client-ses");

// Configuration: SES in production region (us-east-1)
const SES_REGION = process.env.SES_REGION || "us-east-1";
const SES_SENDER_EMAIL = process.env.SES_SENDER_EMAIL || "info@thingsnxt.com";

const sesClient = new SESClient({ region: SES_REGION });

// Timezone offset for IST (+5:30)
const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;

/**
 * Calculates start and end timestamps (epoch ms) for a given date string in IST.
 * @param {string} [dateStr] 'YYYY-MM-DD' or null for today
 */
function getIstDayWindow(dateStr) {
    const baseDate = dateStr ? new Date(dateStr) : new Date();
    // Shift to IST
    const istTime = new Date(baseDate.getTime() + IST_OFFSET_MS);
    
    // Set to 00:00:00.000 in IST
    const year = istTime.getUTCFullYear();
    const month = istTime.getUTCMonth();
    const day = istTime.getUTCDate();
    
    const startIst = new Date(Date.UTC(year, month, day, 0, 0, 0, 0));
    const startTs = startIst.getTime() - IST_OFFSET_MS;
    const endTs = startTs + (24 * 60 * 60 * 1000) - 1;
    
    const formattedDate = `${year}-${String(month + 1).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
    return { startTs, endTs, formattedDate };
}

/**
 * Formats epoch timestamp into readable IST string: 'YYYY-MM-DD HH:mm:ss'
 */
function formatIstDateTime(epochMs) {
    if (!epochMs) return '';
    const d = new Date(epochMs + IST_OFFSET_MS);
    const y = d.getUTCFullYear();
    const m = String(d.getUTCMonth() + 1).padStart(2, '0');
    const day = String(d.getUTCDate()).padStart(2, '0');
    const hh = String(d.getUTCHours()).padStart(2, '0');
    const mm = String(d.getUTCMinutes()).padStart(2, '0');
    const ss = String(d.getUTCSeconds()).padStart(2, '0');
    return `${y}-${m}-${day} ${hh}:${mm}:${ss}`;
}

/**
 * Escapes a string for safe CSV output (RFC 4180).
 */
function escapeCsv(val) {
    if (val === null || val === undefined) return '""';
    const s = String(val);
    if (s.includes('"') || s.includes(',') || s.includes('\n') || s.includes('\r')) {
        return `"${s.replace(/"/g, '""')}"`;
    }
    return `"${s}"`;
}

/**
 * Generates CSV content and summary for a selected device and day.
 */
async function generateDailyCsv(deviceId, dateStr, { docClient, ACTIVITY_TABLE, INVENTORY_TABLE, DEVICE_TABLE }) {
    const { startTs, endTs, formattedDate } = getIstDayWindow(dateStr);

    // 1. Fetch Day's Activity Events
    const actRes = await docClient.send(new QueryCommand({
        TableName: ACTIVITY_TABLE,
        KeyConditionExpression: "deviceId = :d AND #ts BETWEEN :start AND :end",
        ExpressionAttributeNames: { "#ts": "timestamp" },
        ExpressionAttributeValues: { ":d": deviceId, ":start": startTs, ":end": endTs }
    }));
    const activities = actRes.Items || [];

    // 2. Fetch Device Inventory & Configuration for context (Limits, container weights)
    let inventoryMap = {};
    try {
        const invRes = await docClient.send(new QueryCommand({
            TableName: INVENTORY_TABLE,
            KeyConditionExpression: "deviceId = :d",
            ExpressionAttributeValues: { ":d": deviceId }
        }));
        (invRes.Items || []).forEach(item => {
            inventoryMap[item.material] = item;
        });
    } catch (e) {
        console.warn("Could not query INVENTORY_TABLE for report context:", e.message);
    }

    // 3. Fetch Device Name
    let deviceName = deviceId;
    try {
        if (DEVICE_TABLE) {
            const devRes = await docClient.send(new GetCommand({
                TableName: DEVICE_TABLE,
                Key: { deviceId }
            }));
            if (devRes.Item && devRes.Item.name) {
                deviceName = devRes.Item.name;
            }
        }
    } catch (e) {
        // Fallback to deviceId
    }

    // 4. Build CSV Rows
    const headers = [
        "Timestamp (IST)",
        "Device ID",
        "Device Name",
        "Channel / Slot",
        "Spice / Material",
        "Event Type",
        "Amount (g)",
        "Remaining Weight (g)",
        "Weekly Budget Limit (g)",
        "Notes"
    ];

    const rows = [headers.map(escapeCsv).join(",")];

    let totalConsumedGrams = 0;
    let totalRefilledGrams = 0;
    let eventCounts = { consumption: 0, refill: 0, tare: 0, alert: 0 };
    const materialsSet = new Set();

    // Sort chronologically
    activities.sort((a, b) => (a.timestamp || 0) - (b.timestamp || 0));

    activities.forEach(act => {
        const type = (act.type || act.eventType || 'unknown').toLowerCase();
        const material = act.material || act.materialName || 'Unknown';
        materialsSet.add(material);

        const amount = Number(act.amount || 0);
        const remaining = act.remainingWeight !== undefined ? Number(act.remainingWeight) : (inventoryMap[material]?.currentWeight ?? '');
        const limit = inventoryMap[material]?.weeklyLimit || '';

        if (type === 'consumption') {
            totalConsumedGrams += amount;
            eventCounts.consumption++;
        } else if (type === 'refill') {
            totalRefilledGrams += amount;
            eventCounts.refill++;
        } else if (type === 'tare') {
            eventCounts.tare++;
        } else {
            eventCounts.alert++;
        }

        const slot = act.slot !== undefined ? `CH ${Number(act.slot) + 1}` : (act.sensorIndex !== undefined ? `CH ${Number(act.sensorIndex) + 1}` : '');

        let notes = act.notes || '';
        if (type === 'consumption' && limit > 0 && totalConsumedGrams > limit) {
            notes = 'Budget Exceeded Warning';
        }

        const row = [
            formatIstDateTime(act.timestamp),
            deviceId,
            deviceName,
            slot,
            material,
            type.toUpperCase(),
            amount ? amount.toFixed(1) : '0.0',
            remaining !== '' ? Number(remaining).toFixed(1) : '',
            limit !== '' ? Number(limit).toFixed(1) : '',
            notes
        ];

        rows.push(row.map(escapeCsv).join(","));
    });

    const csvContent = rows.join("\r\n");
    const fileName = `KitchenOS_Report_${deviceId}_${formattedDate}.csv`;

    return {
        csvContent,
        fileName,
        date: formattedDate,
        deviceId,
        deviceName,
        summary: {
            totalEvents: activities.length,
            totalConsumedGrams: Math.round(totalConsumedGrams * 10) / 10,
            totalRefilledGrams: Math.round(totalRefilledGrams * 10) / 10,
            materialsCount: materialsSet.size,
            eventCounts
        }
    };
}

/**
 * Builds a MIME multipart raw email string with attached CSV.
 */
function buildMimeMessage({ toEmail, fromEmail, subject, htmlBody, fileName, csvContent }) {
    const boundary = "====_KitchenOS_Boundary_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");

    const lines = [
        `From: KitchenOS Reports <${fromEmail}>`,
        `To: ${toEmail}`,
        `Subject: =?UTF-8?B?${Buffer.from(subject).toString("base64")}?=`,
        `MIME-Version: 1.0`,
        `Content-Type: multipart/mixed; boundary="${boundary}"`,
        ``,
        `--${boundary}`,
        `Content-Type: text/html; charset="UTF-8"`,
        `Content-Transfer-Encoding: 7bit`,
        ``,
        htmlBody,
        ``,
        `--${boundary}`,
        `Content-Type: text/csv; name="${fileName}"`,
        `Content-Description: ${fileName}`,
        `Content-Disposition: attachment; filename="${fileName}"; size=${Buffer.byteLength(csvContent, "utf-8")}`,
        `Content-Transfer-Encoding: base64`,
        ``,
        base64Csv,
        ``,
        `--${boundary}--`
    ];

    return lines.join("\r\n");
}

/**
 * Dispatches the daily report email to the custom recipient via Amazon SES in us-east-1.
 */
async function sendDailyReportEmail({ toEmail, fromEmail, deviceId, deviceName, dateStr, csvContent, fileName, summary }) {
    const sender = fromEmail || SES_SENDER_EMAIL;
    const subject = `KitchenOS Daily Report — ${deviceName || deviceId} — ${dateStr}`;

    const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif; background-color: #0b0f17; color: #f8fafc; margin: 0; padding: 24px; }
    .card { max-width: 600px; margin: 0 auto; background-color: #151c28; border: 1px solid #263244; border-radius: 12px; padding: 28px; }
    .header { border-bottom: 1px solid #263244; padding-bottom: 16px; margin-bottom: 20px; display: flex; align-items: center; justify-content: space-between; }
    .brand { color: #10b981; font-size: 22px; font-weight: 800; letter-spacing: -0.5px; }
    .badge { background-color: #101622; color: #38bdf8; border: 1px solid #0284c7; padding: 4px 10px; border-radius: 6px; font-size: 11px; font-weight: bold; }
    .metric-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin: 20px 0; }
    .metric-box { background-color: #0d131d; border: 1px solid #1e293b; border-radius: 8px; padding: 14px; }
    .metric-label { font-size: 11px; color: #94a3b8; text-transform: uppercase; letter-spacing: 0.5px; }
    .metric-val { font-size: 24px; font-weight: bold; color: #10b981; margin-top: 4px; }
    .note { font-size: 12px; color: #94a3b8; line-height: 1.5; margin-top: 20px; border-top: 1px solid #263244; padding-top: 14px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="header">
      <div class="brand">KitchenOS</div>
      <div class="badge">${dateStr}</div>
    </div>
    
    <h2 style="margin: 0 0 6px 0; font-size: 18px; color: #ffffff;">Daily Consumption & Activity Report</h2>
    <p style="margin: 0; font-size: 13px; color: #94a3b8;">Device: <strong style="color: #f59e0b;">${deviceName} (${deviceId})</strong></p>
    
    <div class="metric-grid">
      <div class="metric-box">
        <div class="metric-label">Total Consumed</div>
        <div class="metric-val">${summary.totalConsumedGrams} <span style="font-size: 14px; color: #6ee7b7;">g</span></div>
      </div>
      <div class="metric-box">
        <div class="metric-label">Total Refilled</div>
        <div class="metric-val" style="color: #38bdf8;">${summary.totalRefilledGrams} <span style="font-size: 14px; color: #93c5fd;">g</span></div>
      </div>
      <div class="metric-box">
        <div class="metric-label">Spices Active</div>
        <div class="metric-val" style="color: #f59e0b;">${summary.materialsCount}</div>
      </div>
      <div class="metric-box">
        <div class="metric-label">Scale Events Logged</div>
        <div class="metric-val" style="color: #c084fc;">${summary.totalEvents}</div>
      </div>
    </div>
    
    <div style="background-color: #0d1824; border: 1px solid #0284c7; border-radius: 8px; padding: 12px; margin-top: 16px;">
      <p style="margin: 0; font-size: 13px; color: #38bdf8; font-weight: 600;">📎 Attached: ${fileName}</p>
      <p style="margin: 4px 0 0 0; font-size: 11px; color: #94a3b8;">Open with Microsoft Excel, Apple Numbers, or Google Sheets.</p>
    </div>
    
    <div class="note">
      This is an automated notification from your KitchenOS Smart Appliance System. Report generated via Amazon SES (${SES_REGION}).
    </div>
  </div>
</body>
</html>
    `;

    const rawMime = buildMimeMessage({
        toEmail,
        fromEmail: sender,
        subject,
        htmlBody,
        fileName,
        csvContent
    });

    const command = new SendRawEmailCommand({
        RawMessage: {
            Data: Buffer.from(rawMime)
        }
    });

    const sesResult = await sesClient.send(command);
    return {
        success: true,
        messageId: sesResult.MessageId,
        recipient: toEmail,
        fileName,
        date: dateStr
    };
}

module.exports = {
    generateDailyCsv,
    sendDailyReportEmail,
    getIstDayWindow,
    SES_REGION,
    SES_SENDER_EMAIL
};
