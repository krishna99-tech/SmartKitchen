/**
 * KitchenOS — Daily & Custom Date Range CSV Report Engine
 * 
 * Features:
 * 1. Queries DynamoDB ACTIVITY_TABLE & INVENTORY_TABLE for a selected device and custom date or date range (IST).
 * 2. Compiles an RFC-4180 compliant .csv spreadsheet of all spice consumption, refills, tares, and limits.
 * 3. Packages a MIME multipart email with the .csv file attached.
 * 4. Dispatches the email via Amazon SES in production region (us-east-1) to multiple recipient emails.
 * 5. Supports on-demand API generation, multiple recipient tags, and scheduled EventBridge triggers.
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
 * Calculates start and end timestamps (epoch ms) for a single date string in IST.
 * @param {string} [dateStr] 'YYYY-MM-DD' or null for today
 */
function getIstDayWindow(dateStr) {
    return getIstDateRangeWindow(dateStr, dateStr);
}

/**
 * Calculates start and end timestamps (epoch ms) for a custom date range in IST.
 * @param {string} [startDateStr] 'YYYY-MM-DD' or null for today
 * @param {string} [endDateStr] 'YYYY-MM-DD' or null (defaults to startDateStr)
 */
function getIstDateRangeWindow(startDateStr, endDateStr) {
    const now = new Date();
    const istNow = new Date(now.getTime() + IST_OFFSET_MS);

    let startYear, startMonth, startDay;
    if (startDateStr) {
        const parts = startDateStr.split("-").map(Number);
        startYear = parts[0];
        startMonth = parts[1] - 1;
        startDay = parts[2];
    } else {
        startYear = istNow.getUTCFullYear();
        startMonth = istNow.getUTCMonth();
        startDay = istNow.getUTCDate();
    }

    let endYear, endMonth, endDay;
    const targetEndStr = endDateStr || startDateStr;
    if (targetEndStr) {
        const parts = targetEndStr.split("-").map(Number);
        endYear = parts[0];
        endMonth = parts[1] - 1;
        endDay = parts[2];
    } else {
        endYear = startYear;
        endMonth = startMonth;
        endDay = startDay;
    }

    // Start of day in IST (00:00:00.000)
    const startIst = new Date(Date.UTC(startYear, startMonth, startDay, 0, 0, 0, 0));
    const startTs = startIst.getTime() - IST_OFFSET_MS;

    // End of day in IST (23:59:59.999)
    const endIst = new Date(Date.UTC(endYear, endMonth, endDay, 23, 59, 59, 999));
    const endTs = endIst.getTime() - IST_OFFSET_MS;

    const formattedStartDate = `${startYear}-${String(startMonth + 1).padStart(2, '0')}-${String(startDay).padStart(2, '0')}`;
    const formattedEndDate = `${endYear}-${String(endMonth + 1).padStart(2, '0')}-${String(endDay).padStart(2, '0')}`;

    const dateLabel = formattedStartDate === formattedEndDate 
        ? formattedStartDate 
        : `${formattedStartDate}_to_${formattedEndDate}`;

    return {
        startTs,
        endTs,
        formattedStartDate,
        formattedEndDate,
        dateLabel,
        isSingleDay: formattedStartDate === formattedEndDate
    };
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
 * Generates CSV content and summary for a selected device and date range.
 * @param {string} deviceId Appliance deviceId, or 'all' for fleet-wide
 * @param {string|object} dateOrRange 'YYYY-MM-DD' or { startDate, endDate, dateStr }
 */
async function generateDailyCsv(deviceId, dateOrRange, { docClient, ACTIVITY_TABLE, INVENTORY_TABLE, DEVICE_TABLE }) {
    let startDateStr = null;
    let endDateStr = null;

    if (typeof dateOrRange === "string") {
        startDateStr = dateOrRange;
        endDateStr = dateOrRange;
    } else if (dateOrRange && typeof dateOrRange === "object") {
        startDateStr = dateOrRange.startDate || dateOrRange.dateStr || null;
        endDateStr = dateOrRange.endDate || dateOrRange.startDate || dateOrRange.dateStr || null;
    }

    const { startTs, endTs, formattedStartDate, formattedEndDate, dateLabel, isSingleDay } = getIstDateRangeWindow(startDateStr, endDateStr);

    // 1. Fetch Activity Events
    let activities = [];
    if (!deviceId || deviceId.toLowerCase() === "all") {
        // Fleet-wide scan with timestamp filter
        const actRes = await docClient.send(new ScanCommand({
            TableName: ACTIVITY_TABLE,
            FilterExpression: "#ts BETWEEN :start AND :end",
            ExpressionAttributeNames: { "#ts": "timestamp" },
            ExpressionAttributeValues: { ":start": startTs, ":end": endTs }
        }));
        activities = actRes.Items || [];
    } else {
        const actRes = await docClient.send(new QueryCommand({
            TableName: ACTIVITY_TABLE,
            KeyConditionExpression: "deviceId = :d AND #ts BETWEEN :start AND :end",
            ExpressionAttributeNames: { "#ts": "timestamp" },
            ExpressionAttributeValues: { ":d": deviceId, ":start": startTs, ":end": endTs }
        }));
        activities = actRes.Items || [];
    }

    // 2. Fetch Device Inventory & Configuration for context (Limits, container weights)
    let inventoryMap = {};
    try {
        if (deviceId && deviceId.toLowerCase() !== "all") {
            const invRes = await docClient.send(new QueryCommand({
                TableName: INVENTORY_TABLE,
                KeyConditionExpression: "deviceId = :d",
                ExpressionAttributeValues: { ":d": deviceId }
            }));
            (invRes.Items || []).forEach(item => {
                inventoryMap[item.material] = item;
            });
        }
    } catch (e) {
        console.warn("Could not query INVENTORY_TABLE for report context:", e.message);
    }

    // 3. Fetch Device Name
    let deviceName = deviceId;
    if (deviceId && deviceId.toLowerCase() !== "all") {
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
    } else {
        deviceName = "All Fleet Appliances";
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
            act.deviceId || deviceId,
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
    const safeDevTag = (!deviceId || deviceId.toLowerCase() === "all") ? "FLEET" : deviceId.replace(/[^a-zA-Z0-9_-]/g, "_");
    const fileName = `KitchenOS_Report_${safeDevTag}_${dateLabel}.csv`;

    return {
        csvContent,
        fileName,
        dateLabel,
        startDate: formattedStartDate,
        endDate: formattedEndDate,
        isSingleDay,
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
 * Supports multiple recipient emails in To header.
 */
function buildMimeMessage({ toEmails, fromEmail, subject, htmlBody, fileName, csvContent }) {
    const boundary = "====_KitchenOS_Boundary_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");
    const toHeader = Array.isArray(toEmails) ? toEmails.join(", ") : toEmails;

    const lines = [
        `From: KitchenOS Reports <${fromEmail}>`,
        `To: ${toHeader}`,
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
 * Dispatches the report email to one or multiple recipients via Amazon SES in us-east-1.
 * @param {object} params
 * @param {string|string[]} params.toEmails Recipient email address(es)
 * @param {string} [params.fromEmail]
 * @param {string} params.deviceId
 * @param {string} params.deviceName
 * @param {string} params.dateLabel
 * @param {string} params.csvContent
 * @param {string} params.fileName
 * @param {object} params.summary
 */
async function sendDailyReportEmail({ toEmails, fromEmail, deviceId, deviceName, dateLabel, csvContent, fileName, summary }) {
    // Normalize recipients
    const recipientList = (Array.isArray(toEmails) ? toEmails : [toEmails])
        .flatMap(e => String(e).split(','))
        .map(e => e.trim())
        .filter(e => e.includes('@'));

    if (recipientList.length === 0) {
        throw new Error("No valid recipient email addresses provided.");
    }

    const sender = fromEmail || SES_SENDER_EMAIL;
    const subject = `KitchenOS Activity Report — ${deviceName || deviceId} — ${dateLabel}`;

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
    .recipients-tag { font-size: 11px; color: #64748b; margin-top: 8px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="header">
      <div class="brand">KitchenOS</div>
      <div class="badge">${dateLabel}</div>
    </div>
    
    <h2 style="margin: 0 0 6px 0; font-size: 18px; color: #ffffff;">Consumption & Kitchen Activity Report</h2>
    <p style="margin: 0; font-size: 13px; color: #94a3b8;">Target Appliance: <strong style="color: #f59e0b;">${deviceName} (${deviceId})</strong></p>
    <p class="recipients-tag">Delivered to: ${recipientList.join(", ")}</p>
    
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
      <p style="margin: 4px 0 0 0; font-size: 11px; color: #94a3b8;">Open directly in Microsoft Excel, Apple Numbers, Google Sheets, or any CSV viewer.</p>
    </div>
    
    <div class="note">
      This is an automated report dispatched by your KitchenOS System via Amazon SES Production (${SES_REGION}).
    </div>
  </div>
</body>
</html>
    `;

    const rawMime = buildMimeMessage({
        toEmails: recipientList,
        fromEmail: sender,
        subject,
        htmlBody,
        fileName,
        csvContent
    });

    const command = new SendRawEmailCommand({
        Destinations: recipientList,
        Source: sender,
        RawMessage: {
            Data: Buffer.from(rawMime)
        }
    });

    const sesResult = await sesClient.send(command);
    return {
        success: true,
        messageId: sesResult.MessageId,
        recipients: recipientList,
        fileName,
        dateLabel
    };
}

module.exports = {
    generateDailyCsv,
    sendDailyReportEmail,
    getIstDayWindow,
    getIstDateRangeWindow,
    SES_REGION,
    SES_SENDER_EMAIL
};
