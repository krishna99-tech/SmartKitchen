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
const { generateReportPdfBuffer } = require("./pdf_report");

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

    // 4. Build CSV Rows with Section 1 (Inventory Balance) & Section 2 (Activity Timeline)
    let totalConsumedGrams = 0;
    let totalRefilledGrams = 0;
    let eventCounts = { consumption: 0, refill: 0, tare: 0, alert: 0 };
    const materialsSet = new Set();

    // Sort chronologically first
    activities.sort((a, b) => (Number(a.timestamp) || 0) - (Number(b.timestamp) || 0));

    // Filter out presence events and deduplicate duplicate tare events within 5 seconds
    const validActivities = [];
    const lastTareMap = new Map();

    activities.forEach(act => {
        const type = (act.type || act.eventType || 'unknown').toLowerCase();
        const material = (act.material || act.materialName || '').toLowerCase();

        // Exclude presence events
        if (type === 'presence' || type === 'kitchen_entered' || type === 'kitchen_vacated' || material === 'kitchen area') {
            return;
        }

        // Deduplicate tare events within 5 seconds for the same material
        if (type === 'tare') {
            const currentTs = Number(act.timestamp) || 0;
            const lastTs = lastTareMap.get(material) || 0;
            if (Math.abs(currentTs - lastTs) < 5000) {
                return; // Skip duplicate simulated tare
            }
            lastTareMap.set(material, currentTs);
        }

        validActivities.push(act);
    });

    // Material balance statistics for Section 1
    const materialStats = {};

    validActivities.forEach(act => {
        const type = (act.type || act.eventType || 'unknown').toLowerCase();
        const material = act.material || act.materialName || 'Unknown';
        materialsSet.add(material);

        if (!materialStats[material]) {
            materialStats[material] = { consumed: 0, refilled: 0, lastType: '', lastTime: 0 };
        }

        const amount = Number(act.amount || act.weightDelta || 0);
        if (type === 'consumption') {
            totalConsumedGrams += Math.abs(amount);
            materialStats[material].consumed += Math.abs(amount);
            eventCounts.consumption++;
        } else if (type === 'refill') {
            totalRefilledGrams += Math.abs(amount);
            materialStats[material].refilled += Math.abs(amount);
            eventCounts.refill++;
        } else if (type === 'tare') {
            eventCounts.tare++;
        } else {
            eventCounts.alert++;
        }

        const ts = Number(act.timestamp || act.rawTimestamp || 0);
        if (ts >= materialStats[material].lastTime) {
            materialStats[material].lastTime = ts;
            materialStats[material].lastType = type.toUpperCase();
        }
    });

    // Construct Dual-Section CSV
    const lines = [
        "# ==============================================================================================================",
        "# KITCHENOS MASTER INVENTORY & ACTIVITY AUDIT REPORT",
        `# Appliance: ${deviceId} | Device Name: ${deviceName} | Period: ${dateLabel} (IST)`,
        "# ==============================================================================================================",
        "",
        "# --------------------------------------------------------------------------------------------------------------",
        "# SECTION 1: INVENTORY STOCK & BALANCE SHEET",
        "# --------------------------------------------------------------------------------------------------------------",
        [
            "Spice / Material",
            "Remaining Stock (g)",
            "Capacity (g)",
            "Stock Level (%)",
            "Consumed in Period (g)",
            "Refilled in Period (g)",
            "Weekly Limit (g)",
            "Budget Status",
            "Restock Health",
            "Last Event Type",
            "Last Event (IST)"
        ].map(escapeCsv).join(",")
    ];

    const spiceList = Object.keys(inventoryMap).length > 0 
        ? Object.keys(inventoryMap) 
        : Object.keys(materialStats).length > 0 
            ? Object.keys(materialStats) 
            : ["Sugar", "Jaggery", "Salt", "Ghee", "Coconut Oil", "Till Oil"];

    spiceList.forEach(spice => {
        const inv = inventoryMap[spice] || {};
        const remaining = inv.currentWeight !== undefined ? Number(inv.currentWeight) : 0;
        const capacity = Number(inv.containerCapacity || 1000.0);
        const stockPct = capacity > 0 ? Math.round((remaining / capacity) * 100) : 0;
        const consumed = materialStats[spice]?.consumed || 0;
        const refilled = materialStats[spice]?.refilled || 0;
        const limit = Number(inv.weeklyLimit || 50.0);

        let budgetStatus = `NORMAL (${limit > 0 ? Math.round((consumed / limit) * 100) : 0}%)`;
        if (consumed > limit && limit > 0) {
            budgetStatus = `BUDGET EXCEEDED (${Math.round((consumed / limit) * 100)}%)`;
        }

        let restockHealth = "HEALTHY";
        if (stockPct <= 10) {
            restockHealth = "DEPLETED / REFILL NEEDED";
        } else if (stockPct <= 25) {
            restockHealth = "LOW STOCK";
        }

        const lastType = materialStats[spice]?.lastType || "INITIAL";
        const lastTimeStr = materialStats[spice]?.lastTime ? formatIstDateTime(materialStats[spice].lastTime) : "-";

        lines.push([
            spice,
            remaining.toFixed(1),
            capacity.toFixed(1),
            `${stockPct}%`,
            consumed.toFixed(1),
            refilled.toFixed(1),
            limit.toFixed(1),
            budgetStatus,
            restockHealth,
            lastType,
            lastTimeStr
        ].map(escapeCsv).join(","));
    });

    lines.push("");
    lines.push("# --------------------------------------------------------------------------------------------------------------");
    lines.push("# SECTION 2: DETAILED ACTIVITY TIMELINE LOG (CHRONOLOGICAL)");
    lines.push("# --------------------------------------------------------------------------------------------------------------");
    lines.push([
        "Timestamp (IST)",
        "Device ID",
        "Device Name",
        "Spice / Material",
        "Event Type",
        "Amount (g)",
        "Remaining Weight (g)",
        "Weekly Budget Limit (g)",
        "Notes"
    ].map(escapeCsv).join(","));

    // Reconstruct dynamic point-in-time remaining weight for legacy activities
    const reconstructedRemaining = new Map();
    const materialEventMap = {};
    validActivities.forEach((act, idx) => {
        const mat = act.material || act.materialName || 'Unknown';
        if (!materialEventMap[mat]) materialEventMap[mat] = [];
        materialEventMap[mat].push({ act, idx });
    });

    for (const [mat, matEvents] of Object.entries(materialEventMap)) {
        const allHaveRem = matEvents.every(item => item.act.remainingWeight !== undefined && item.act.remainingWeight !== null);
        if (!allHaveRem) {
            const finalW = inventoryMap[mat]?.currentWeight !== undefined ? Number(inventoryMap[mat].currentWeight) : 0;
            let runningW = finalW;
            for (let k = matEvents.length - 1; k >= 0; k--) {
                const { act, idx } = matEvents[k];
                if (act.remainingWeight !== undefined && act.remainingWeight !== null) {
                    runningW = Number(act.remainingWeight);
                    reconstructedRemaining.set(idx, runningW);
                } else {
                    reconstructedRemaining.set(idx, Math.round(runningW * 10) / 10);
                    const amt = Number(act.amount || act.weightDelta || 0);
                    const type = (act.type || act.eventType || '').toLowerCase();
                    if (type === 'consumption') {
                        runningW += amt;
                    } else if (type === 'refill') {
                        runningW -= amt;
                    }
                }
            }
        }
    }

    validActivities.forEach((act, idx) => {
        const type = (act.type || act.eventType || 'unknown').toLowerCase();
        const material = act.material || act.materialName || 'Unknown';
        const amount = Number(act.amount || act.weightDelta || 0);
        const remaining = act.remainingWeight !== undefined ? Number(act.remainingWeight) : (reconstructedRemaining.get(idx) ?? (inventoryMap[material]?.currentWeight ?? ''));
        const limit = inventoryMap[material]?.weeklyLimit || '';

        const row = [
            formatIstDateTime(act.timestamp),
            act.deviceId || deviceId,
            deviceName,
            material,
            type.toUpperCase(),
            amount ? amount.toFixed(1) : '0.0',
            remaining !== '' ? Number(remaining).toFixed(1) : '',
            limit !== '' ? Number(limit).toFixed(1) : '',
            act.notes || (type === "tare" ? "Scale Zeroed" : type === "refill" ? "Container Refilled" : "")
        ];

        lines.push(row.map(escapeCsv).join(","));
    });

    const csvContent = lines.join("\r\n");
    const safeDevTag = (!deviceId || deviceId.toLowerCase() === "all") ? "FLEET" : deviceId.replace(/[^a-zA-Z0-9_-]/g, "_");
    const fileName = `KitchenOS_Report_${safeDevTag}_${dateLabel}.csv`;

    return {
        csvContent,
        fileName,
        safeDevTag,
        dateLabel,
        startDate: formattedStartDate,
        endDate: formattedEndDate,
        isSingleDay,
        deviceId,
        deviceName,
        validActivities,
        inventoryMap,
        summary: {
            totalEvents: validActivities.length,
            totalConsumedGrams: Math.round(totalConsumedGrams * 10) / 10,
            totalRefilledGrams: Math.round(totalRefilledGrams * 10) / 10,
            materialsCount: materialsSet.size,
            eventCounts
        }
    };
}

/**
 * Builds a MIME multipart raw email string with attached PDF and CSV.
 * Supports multiple recipient emails in To header.
 */
function buildMimeMessage({ toEmails, fromEmail, subject, htmlBody, fileName, csvContent, pdfFileName, pdfBuffer }) {
    const boundary = "====_KitchenOS_Boundary_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");
    const toHeader = Array.isArray(toEmails) ? toEmails.join(", ") : toEmails;

    const parts = [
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
    ];

    if (pdfBuffer && pdfFileName) {
        parts.push(
            `--${boundary}`,
            `Content-Type: application/pdf; name="${pdfFileName}"`,
            `Content-Description: ${pdfFileName}`,
            `Content-Disposition: attachment; filename="${pdfFileName}"; size=${pdfBuffer.length}`,
            `Content-Transfer-Encoding: base64`,
            ``,
            pdfBuffer.toString("base64"),
            ``
        );
    }

    parts.push(
        `--${boundary}`,
        `Content-Type: text/csv; name="${fileName}"`,
        `Content-Description: ${fileName}`,
        `Content-Disposition: attachment; filename="${fileName}"; size=${Buffer.byteLength(csvContent, "utf-8")}`,
        `Content-Transfer-Encoding: base64`,
        ``,
        base64Csv,
        ``,
        `--${boundary}--`
    );

    return parts.join("\r\n");
}

/**
 * Dispatches the report email to one or multiple recipients via Amazon SES in us-east-1.
 * Attaches both Executive PDF and CSV spreadsheet.
 */
async function sendDailyReportEmail({ toEmails, fromEmail, deviceId, deviceName, dateLabel, csvContent, fileName, summary, validActivities = [], inventoryMap = {} }) {
    const recipientList = (Array.isArray(toEmails) ? toEmails : [toEmails])
        .flatMap(e => String(e).split(','))
        .map(e => e.trim())
        .filter(e => e.includes('@'));

    if (recipientList.length === 0) {
        throw new Error("No valid recipient email addresses provided.");
    }

    const sender = fromEmail || SES_SENDER_EMAIL;
    const finalDevName = deviceName || deviceId;
    const subject = `KitchenOS Activity & Inventory Audit — ${finalDevName} — ${dateLabel}`;

    const safeDevTag = (!deviceId || deviceId.toLowerCase() === "all") ? "FLEET" : deviceId.replace(/[^a-zA-Z0-9_-]/g, "_");
    const pdfFileName = `KitchenOS_Report_${safeDevTag}_${dateLabel}.pdf`;

    let pdfBuffer = null;
    try {
        pdfBuffer = await generateReportPdfBuffer({
            deviceId,
            deviceName: finalDevName,
            dateLabel,
            activities: validActivities,
            inventoryMap,
            summary
        });
    } catch (e) {
        console.warn("Could not generate PDF buffer in sendDailyReportEmail, proceeding with CSV only:", e.message);
    }

    const htmlBody = `
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml" lang="en">
<head>
  <meta http-equiv="Content-Type" content="text/html; charset=UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>KitchenOS Report</title>
</head>
<body style="margin: 0; padding: 0; background-color: #F1F5F9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1E293B;">
  <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0" style="background-color: #F1F5F9; padding: 32px 12px;">
    <tr>
      <td align="center">
        <!-- Main Card (600px max) -->
        <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #FFFFFF; border: 1px solid #E2E8F0; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 15px -2px rgba(0,0,0,0.06);">
          <!-- Top Accent Gradient Bar -->
          <tr>
            <td height="4" style="background: linear-gradient(90deg, #059669 0%, #0284C7 50%, #7C3AED 100%); line-height: 4px; font-size: 0px;">&nbsp;</td>
          </tr>

          <!-- Header Padding -->
          <tr>
            <td style="padding: 28px 28px 24px 28px;">
              <!-- Header Row -->
              <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0">
                <tr>
                  <td valign="middle">
                    <span style="font-size: 22px; font-weight: 800; color: #0F172A; letter-spacing: -0.5px;">Kitchen<span style="color: #059669;">OS</span></span>
                    <span style="display: block; font-size: 11px; font-weight: 600; color: #64748B; text-transform: uppercase; letter-spacing: 1px; margin-top: 2px;">Smart Kitchen Intelligence</span>
                  </td>
                  <td align="right" valign="middle">
                    <div style="display: inline-block; background-color: #F0FDF4; border: 1px solid #BBF7D0; border-radius: 20px; padding: 6px 14px; font-size: 12px; font-weight: 700; color: #15803D;">
                      📅 ${dateLabel}
                    </div>
                  </td>
                </tr>
              </table>

              <!-- Divider -->
              <div style="height: 1px; background-color: #E2E8F0; margin: 20px 0;"></div>

              <!-- Title & Appliance Context -->
              <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0" style="background-color: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 12px; padding: 16px;">
                <tr>
                  <td>
                    <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0">
                      <tr>
                        <td valign="top">
                          <span style="font-size: 11px; font-weight: 700; color: #64748B; text-transform: uppercase; letter-spacing: 0.8px;">Target Appliance</span>
                          <div style="font-size: 17px; font-weight: 700; color: #0F172A; margin-top: 3px;">${finalDevName}</div>
                          <div style="font-size: 12px; font-family: monospace; color: #D97706; margin-top: 2px;">ID: ${deviceId}</div>
                        </td>
                        <td align="right" valign="top">
                          <span style="display: inline-block; background-color: #ECFDF5; border: 1px solid #A7F3D0; border-radius: 12px; padding: 4px 10px; font-size: 11px; font-weight: 700; color: #059669;">
                            ● Active
                          </span>
                        </td>
                      </tr>
                    </table>
                    <div style="margin-top: 10px; font-size: 11px; color: #64748B;">
                      Delivered to: <strong style="color: #334155;">${recipientList.join(", ")}</strong>
                    </div>
                  </td>
                </tr>
              </table>

              <!-- KPI Metrics Grid (2x2 Table) -->
              <div style="margin-top: 20px;">
                <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0">
                  <tr>
                    <!-- Consumed -->
                    <td width="48%" style="background-color: #F0FDF4; border: 1px solid #BBF7D0; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #166534; text-transform: uppercase; letter-spacing: 0.5px;">Total Consumed</div>
                      <div style="font-size: 26px; font-weight: 800; color: #059669; margin-top: 6px;">
                        ${summary.totalConsumedGrams} <span style="font-size: 14px; font-weight: 600; color: #15803D;">g</span>
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Spice dispenses recorded</div>
                    </td>
                    <td width="4%">&nbsp;</td>
                    <!-- Refilled -->
                    <td width="48%" style="background-color: #F0F9FF; border: 1px solid #BAE6FD; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #075985; text-transform: uppercase; letter-spacing: 0.5px;">Total Refilled</div>
                      <div style="font-size: 26px; font-weight: 800; color: #0284C7; margin-top: 6px;">
                        ${summary.totalRefilledGrams} <span style="font-size: 14px; font-weight: 600; color: #0369A1;">g</span>
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Container refills logged</div>
                    </td>
                  </tr>
                  <tr><td height="12" colspan="3"></td></tr>
                  <tr>
                    <!-- Active Spices -->
                    <td width="48%" style="background-color: #FFFBEB; border: 1px solid #FDE68A; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #92400E; text-transform: uppercase; letter-spacing: 0.5px;">Active Spices</div>
                      <div style="font-size: 26px; font-weight: 800; color: #D97706; margin-top: 6px;">
                        ${summary.materialsCount}
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Monitored ingredients</div>
                    </td>
                    <td width="4%">&nbsp;</td>
                    <!-- Logged Events -->
                    <td width="48%" style="background-color: #FAF5FF; border: 1px solid #E9D5FF; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #6B21A8; text-transform: uppercase; letter-spacing: 0.5px;">Scale Events</div>
                      <div style="font-size: 26px; font-weight: 800; color: #7C3AED; margin-top: 6px;">
                        ${summary.totalEvents}
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Consumption & tare logs</div>
                    </td>
                  </tr>
                </table>
              </div>

              <!-- Attachments Box (Dual Attachments) -->
              <div style="margin-top: 20px; background-color: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 12px; padding: 16px;">
                <div style="font-size: 12px; font-weight: 700; color: #0F172A; margin-bottom: 10px;">ATTACHED AUDIT REPORTS (2 FILES)</div>
                <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0">
                  <tr>
                    <td width="36" valign="middle">
                      <div style="width: 32px; height: 32px; background-color: #DC2626; border-radius: 8px; text-align: center; line-height: 32px; font-size: 14px; color: #FFFFFF; font-weight: bold;">
                        PDF
                      </div>
                    </td>
                    <td style="padding-left: 12px;" valign="middle">
                      <div style="font-size: 13px; font-weight: 700; color: #0F172A;">${pdfFileName}</div>
                      <div style="font-size: 11px; color: #64748B; margin-top: 1px;">
                        Executive Summary PDF with Inventory Balance Sheet & Activity Log.
                      </div>
                    </td>
                  </tr>
                  <tr><td height="10" colspan="2"></td></tr>
                  <tr>
                    <td width="36" valign="middle">
                      <div style="width: 32px; height: 32px; background-color: #059669; border-radius: 8px; text-align: center; line-height: 32px; font-size: 14px; color: #FFFFFF; font-weight: bold;">
                        CSV
                      </div>
                    </td>
                    <td style="padding-left: 12px;" valign="middle">
                      <div style="font-size: 13px; font-weight: 700; color: #0F172A;">${fileName}</div>
                      <div style="font-size: 11px; color: #64748B; margin-top: 1px;">
                        RFC-4180 Spreadsheet compatible with Microsoft Excel, Apple Numbers & Google Sheets.
                      </div>
                    </td>
                  </tr>
                </table>
              </div>

              <!-- Footer -->
              <div style="margin-top: 24px; padding-top: 16px; border-top: 1px solid #E2E8F0; text-align: center; font-size: 11px; color: #94A3B8;">
                KitchenOS Fleet Platform • Automated Report Engine<br />
                Generated on-schedule for complete 24-hr day cycle (00:00 – 23:59 IST).
              </div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
    `;

    const rawMime = buildMimeMessage({
        toEmails: recipientList,
        fromEmail: sender,
        subject,
        htmlBody,
        fileName,
        csvContent,
        pdfFileName,
        pdfBuffer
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
        pdfFileName,
        dateLabel
    };
}

module.exports = {
    generateDailyCsv,
    generateReportPdfBuffer,
    sendDailyReportEmail,
    getIstDayWindow,
    getIstDateRangeWindow,
    SES_REGION,
    SES_SENDER_EMAIL
};
