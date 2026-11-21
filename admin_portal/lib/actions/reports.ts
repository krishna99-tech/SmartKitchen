"use server";

import { revalidatePath } from "next/cache";
import { 
  ScanCommand, 
  QueryCommand, 
  PutCommand, 
  DeleteCommand, 
  GetCommand, 
  UpdateCommand 
} from "@aws-sdk/lib-dynamodb";
import { SendRawEmailCommand } from "@aws-sdk/client-ses";
import { CreateTableCommand } from "@aws-sdk/client-dynamodb";
import { ddb, rawDynamoClient, sesClient, isAwsConfigured, TABLE_NAMES } from "@/lib/aws";
import { ReportScheduleItem } from "@/lib/types";
import { generateReportPdfBuffer } from "./pdf_report";

// IST offset: UTC + 5:30
const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;

function escapeCsv(val: any): string {
  if (val === null || val === undefined) return '""';
  const s = String(val);
  if (s.includes('"') || s.includes(',') || s.includes('\n') || s.includes('\r')) {
    return `"${s.replace(/"/g, '""')}"`;
  }
  return `"${s}"`;
}

function formatIstDateTime(epochMs?: number): string {
  if (!epochMs) return "";
  const d = new Date(epochMs + IST_OFFSET_MS);
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, "0");
  const day = String(d.getUTCDate()).padStart(2, "0");
  const hh = String(d.getUTCHours()).padStart(2, "0");
  const mm = String(d.getUTCMinutes()).padStart(2, "0");
  const ss = String(d.getUTCSeconds()).padStart(2, "0");
  return `${y}-${m}-${day} ${hh}:${mm}:${ss}`;
}

function getIstDateRangeTimestamps(startDateStr?: string | null, endDateStr?: string | null) {
  const now = new Date();
  const istNow = new Date(now.getTime() + IST_OFFSET_MS);

  let startYear: number, startMonth: number, startDay: number;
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

  let endYear: number, endMonth: number, endDay: number;
  const targetEnd = endDateStr || startDateStr;
  if (targetEnd) {
    const parts = targetEnd.split("-").map(Number);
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

  const formattedStartDate = `${startYear}-${String(startMonth + 1).padStart(2, "0")}-${String(startDay).padStart(2, "0")}`;
  const formattedEndDate = `${endYear}-${String(endMonth + 1).padStart(2, "0")}-${String(endDay).padStart(2, "0")}`;

  const dateLabel = formattedStartDate === formattedEndDate 
    ? formattedStartDate 
    : `${formattedStartDate}_to_${formattedEndDate}`;

  return {
    startTs,
    endTs,
    formattedStartDate,
    formattedEndDate,
    dateLabel,
    isSingleDay: formattedStartDate === formattedEndDate,
  };
}

async function fetchReportActivitiesAndInventory(deviceId: string, startTs: number, endTs: number) {
  let activities: any[] = [];
  let inventoryMap: Record<string, any> = {};
  let deviceName = deviceId === "all" ? "All Fleet Appliances" : deviceId;

  if (isAwsConfigured) {
    try {
      if (deviceId === "all") {
        const actRes = await ddb.send(new ScanCommand({
          TableName: TABLE_NAMES.ACTIVITY,
          FilterExpression: "#ts BETWEEN :start AND :end",
          ExpressionAttributeNames: { "#ts": "timestamp" },
          ExpressionAttributeValues: { ":start": startTs, ":end": endTs }
        }));
        activities = actRes.Items || [];
      } else {
        const actRes = await ddb.send(new QueryCommand({
          TableName: TABLE_NAMES.ACTIVITY,
          KeyConditionExpression: "deviceId = :d AND #ts BETWEEN :start AND :end",
          ExpressionAttributeNames: { "#ts": "timestamp" },
          ExpressionAttributeValues: { ":d": deviceId, ":start": startTs, ":end": endTs }
        }));
        activities = actRes.Items || [];

        // Fetch device name
        try {
          const devRes = await ddb.send(new GetCommand({
            TableName: TABLE_NAMES.DEVICES,
            Key: { deviceId }
          }));
          if (devRes.Item?.name || devRes.Item?.deviceName) {
            deviceName = devRes.Item.name || devRes.Item.deviceName;
          }
        } catch (e) {}

        // Fetch inventory context
        try {
          const invRes = await ddb.send(new QueryCommand({
            TableName: TABLE_NAMES.INVENTORY,
            KeyConditionExpression: "deviceId = :d",
            ExpressionAttributeValues: { ":d": deviceId }
          }));
          (invRes.Items || []).forEach(item => {
            if (item.material || item.materialName) {
              inventoryMap[item.material || item.materialName] = item;
            }
          });
        } catch (e) {}
      }
    } catch (err) {
      console.warn("DynamoDB query failed for report:", err);
    }
  }

  // Fallback / mock events if empty or local dev
  if (activities.length === 0) {
    const midTs = Math.floor((startTs + endTs) / 2);
    activities = [
      {
        timestamp: midTs - 3600000,
        deviceId: deviceId === "all" ? "KITCHENOS_DEMO_001" : deviceId,
        sensorIndex: 0,
        material: "Turmeric Powder",
        type: "consumption",
        amount: 8.5,
        remainingWeight: 241.5,
        notes: "Automatic Dispense #142",
      },
      {
        timestamp: midTs - 1800000,
        deviceId: deviceId === "all" ? "KITCHENOS_DEMO_001" : deviceId,
        sensorIndex: 1,
        material: "Cumin Seeds",
        type: "consumption",
        amount: 14.0,
        remainingWeight: 310.0,
        notes: "Recipe: Garam Masala Base",
      },
      {
        timestamp: midTs - 900000,
        deviceId: deviceId === "all" ? "KITCHENOS_DEMO_002" : deviceId,
        sensorIndex: 2,
        material: "Red Chili Powder",
        type: "refill",
        amount: 250.0,
        remainingWeight: 450.0,
        notes: "Container Refill",
      },
    ];
  }

  return { activities, inventoryMap, deviceName };
}

function compileCsvData(activities: any[], inventoryMap: Record<string, any>, deviceId: string, deviceName: string, dateLabel: string) {
  let totalConsumed = 0;
  let totalRefilled = 0;
  const materialsSet = new Set<string>();

  // Sort chronologically first
  activities.sort((a, b) => (Number(a.timestamp) || 0) - (Number(b.timestamp) || 0));

  // Filter out presence events and deduplicate duplicate tare events within 5 seconds
  const validActivities: any[] = [];
  const lastTareMap = new Map<string, number>();

  activities.forEach(act => {
    const type = (act.type || act.eventType || "unknown").toLowerCase();
    const material = (act.material || act.materialName || "").toLowerCase();

    // Exclude presence events
    if (type === "presence" || type === "kitchen_entered" || type === "kitchen_vacated" || material === "kitchen area") {
      return;
    }

    // Deduplicate tare events within 5 seconds for the same material
    if (type === "tare") {
      const currentTs = Number(act.timestamp) || 0;
      const lastTs = lastTareMap.get(material) || 0;
      if (Math.abs(currentTs - lastTs) < 5000) {
        return; // Skip duplicate simulated tare
      }
      lastTareMap.set(material, currentTs);
    }

    validActivities.push(act);
  });

  // Calculate material consumption & refills for Section 1
  const materialStats: Record<string, { consumed: number; refilled: number; lastType: string; lastTime: number }> = {};

  validActivities.forEach(act => {
    const type = (act.type || act.eventType || "unknown").toLowerCase();
    const material = act.material || act.materialName || "General Ingredient";
    materialsSet.add(material);

    if (!materialStats[material]) {
      materialStats[material] = { consumed: 0, refilled: 0, lastType: "", lastTime: 0 };
    }

    const amount = Number(act.amount || act.weightDelta || 0);
    if (type === "consumption") {
      totalConsumed += Math.abs(amount);
      materialStats[material].consumed += Math.abs(amount);
    } else if (type === "refill") {
      totalRefilled += Math.abs(amount);
      materialStats[material].refilled += Math.abs(amount);
    }

    const ts = Number(act.timestamp || act.rawTimestamp || 0);
    if (ts >= materialStats[material].lastTime) {
      materialStats[material].lastTime = ts;
      materialStats[material].lastType = type.toUpperCase();
    }
  });

  // Build Dual-Section CSV
  const lines: string[] = [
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
  const reconstructedRemaining = new Map<number, number>();
  const materialEventMap: Record<string, Array<{ act: any; idx: number }>> = {};
  validActivities.forEach((act, idx) => {
    const mat = act.material || act.materialName || "General Ingredient";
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
          const type = (act.type || act.eventType || "").toLowerCase();
          if (type === "consumption") {
            runningW += amt;
          } else if (type === "refill") {
            runningW -= amt;
          }
        }
      }
    }
  }

  validActivities.forEach((act, idx) => {
    const type = (act.type || act.eventType || "unknown").toLowerCase();
    const material = act.material || act.materialName || "General Ingredient";
    const amount = Number(act.amount || act.weightDelta || 0);
    const remaining = act.remainingWeight !== undefined ? Number(act.remainingWeight) : (reconstructedRemaining.get(idx) ?? (inventoryMap[material]?.currentWeight ?? ""));
    const limit = inventoryMap[material]?.weeklyLimit || "";

    const row = [
      formatIstDateTime(Number(act.timestamp || act.rawTimestamp || 0)),
      act.deviceId || deviceId,
      deviceName,
      material,
      type.toUpperCase(),
      amount ? amount.toFixed(1) : "0.0",
      remaining !== "" ? Number(remaining).toFixed(1) : "",
      limit !== "" ? Number(limit).toFixed(1) : "",
      act.notes || act.details || (type === "tare" ? "Scale Zeroed" : type === "refill" ? "Container Refilled" : "")
    ];

    lines.push(row.map(escapeCsv).join(","));
  });

  const csvContent = lines.join("\r\n");
  const safeDev = deviceId === "all" ? "FLEET" : deviceId.replace(/[^a-zA-Z0-9_-]/g, "_");
  const fileName = `KitchenOS_Report_${safeDev}_${dateLabel}.csv`;

  return {
    csvContent,
    fileName,
    safeDev,
    totalConsumed,
    totalRefilled,
    totalEvents: validActivities.length,
    materialsCount: materialsSet.size,
    validActivities,
  };
}

/**
 * Server Action: Generate and email report (Executive PDF + CSV) directly via SES in us-east-1.
 * Supports multiple recipients and custom date range.
 */
export async function sendReportNow(params: {
  deviceId: string;
  deviceName?: string;
  startDate?: string | null;
  endDate?: string | null;
  recipients: string[];
}) {
  try {
    const { deviceId, startDate, endDate, recipients } = params;
    const cleanRecipients = recipients
      .flatMap(r => r.split(","))
      .map(r => r.trim())
      .filter(r => r.includes("@"));

    if (cleanRecipients.length === 0) {
      return { success: false, error: "Please enter at least one valid recipient email address." };
    }

    const { startTs, endTs, dateLabel, formattedStartDate, formattedEndDate } = getIstDateRangeTimestamps(startDate, endDate);
    const { activities, inventoryMap, deviceName } = await fetchReportActivitiesAndInventory(deviceId, startTs, endTs);
    const finalDevName = params.deviceName || deviceName;

    const { csvContent, fileName, safeDev, totalConsumed, totalRefilled, totalEvents, materialsCount, validActivities } = 
      compileCsvData(activities, inventoryMap, deviceId, finalDevName, dateLabel);

    // Generate Executive Vector PDF Buffer
    const pdfFileName = `KitchenOS_Report_${safeDev}_${dateLabel}.pdf`;
    const pdfBuffer = await generateReportPdfBuffer({
      deviceId,
      deviceName: finalDevName,
      dateLabel,
      activities: validActivities,
      inventoryMap,
      summary: {
        totalConsumed,
        totalRefilled,
        totalEvents,
        materialsCount,
      },
    });

    const boundary = "====_KitchenOS_Boundary_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");
    const base64Pdf = pdfBuffer.toString("base64");
    const sender = process.env.SES_SENDER_EMAIL || "info@thingsnxt.com";
    const sesRegion = process.env.SES_REGION || "us-east-1";
    const subject = `KitchenOS Activity & Inventory Audit — ${finalDevName} — ${dateLabel}`;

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
                      Delivered to: <strong style="color: #334155;">${cleanRecipients.join(", ")}</strong>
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
                        ${totalConsumed.toFixed(1)} <span style="font-size: 14px; font-weight: 600; color: #15803D;">g</span>
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Spice dispenses recorded</div>
                    </td>
                    <td width="4%">&nbsp;</td>
                    <!-- Refilled -->
                    <td width="48%" style="background-color: #F0F9FF; border: 1px solid #BAE6FD; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #075985; text-transform: uppercase; letter-spacing: 0.5px;">Total Refilled</div>
                      <div style="font-size: 26px; font-weight: 800; color: #0284C7; margin-top: 6px;">
                        ${totalRefilled.toFixed(1)} <span style="font-size: 14px; font-weight: 600; color: #0369A1;">g</span>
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
                        ${materialsCount}
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Monitored ingredients</div>
                    </td>
                    <td width="4%">&nbsp;</td>
                    <!-- Logged Events -->
                    <td width="48%" style="background-color: #FAF5FF; border: 1px solid #E9D5FF; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #6B21A8; text-transform: uppercase; letter-spacing: 0.5px;">Scale Events</div>
                      <div style="font-size: 26px; font-weight: 800; color: #7C3AED; margin-top: 6px;">
                        ${totalEvents}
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
</html>`;

    const rawMime = [
      `From: KitchenOS Reports <${sender}>`,
      `To: ${cleanRecipients.join(", ")}`,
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
      `Content-Type: application/pdf; name="${pdfFileName}"`,
      `Content-Description: ${pdfFileName}`,
      `Content-Disposition: attachment; filename="${pdfFileName}"; size=${pdfBuffer.length}`,
      `Content-Transfer-Encoding: base64`,
      ``,
      base64Pdf,
      ``,
      `--${boundary}`,
      `Content-Type: text/csv; name="${fileName}"`,
      `Content-Description: ${fileName}`,
      `Content-Disposition: attachment; filename="${fileName}"; size=${Buffer.byteLength(csvContent, "utf-8")}`,
      `Content-Transfer-Encoding: base64`,
      ``,
      base64Csv,
      ``,
      `--${boundary}--`,
    ].join("\r\n");

    const sesResult = await sesClient.send(new SendRawEmailCommand({
      Destinations: cleanRecipients,
      Source: sender,
      RawMessage: {
        Data: Buffer.from(rawMime),
      },
    }));

    return {
      success: true,
      message: `Report (${pdfFileName} & ${fileName}) dispatched successfully to ${cleanRecipients.length} recipient(s)! (SES Message ID: ${sesResult.MessageId})`,
      fileName: pdfFileName,
      csvFileName: fileName,
      totalEvents,
    };
  } catch (err: any) {
    console.error("Failed to send report email:", err);
    return { success: false, error: err.message || "Failed to dispatch report via SES." };
  }
}

/**
 * Server Action: Direct download of CSV data (returns raw CSV string and filename).
 */
export async function downloadReportCsv(params: {
  deviceId: string;
  deviceName?: string;
  startDate?: string | null;
  endDate?: string | null;
}) {
  try {
    const { deviceId, startDate, endDate } = params;
    const { startTs, endTs, dateLabel } = getIstDateRangeTimestamps(startDate, endDate);
    const { activities, inventoryMap, deviceName } = await fetchReportActivitiesAndInventory(deviceId, startTs, endTs);
    const finalDevName = params.deviceName || deviceName;

    const { csvContent, fileName, totalEvents } = compileCsvData(activities, inventoryMap, deviceId, finalDevName, dateLabel);

    return {
      success: true,
      csvContent,
      fileName,
      totalEvents,
    };
  } catch (err: any) {
    console.error("Failed to generate CSV for download:", err);
    return { success: false, error: err.message || "Could not generate CSV file." };
  }
}

/**
 * Server Action: Direct download of Executive PDF (returns base64 string and filename).
 */
export async function downloadReportPdf(params: {
  deviceId: string;
  deviceName?: string;
  startDate?: string | null;
  endDate?: string | null;
}) {
  try {
    const { deviceId, startDate, endDate } = params;
    const { startTs, endTs, dateLabel } = getIstDateRangeTimestamps(startDate, endDate);
    const { activities, inventoryMap, deviceName } = await fetchReportActivitiesAndInventory(deviceId, startTs, endTs);
    const finalDevName = params.deviceName || deviceName;

    const { safeDev, totalConsumed, totalRefilled, totalEvents, materialsCount, validActivities } = 
      compileCsvData(activities, inventoryMap, deviceId, finalDevName, dateLabel);

    const fileName = `KitchenOS_Report_${safeDev}_${dateLabel}.pdf`;
    const pdfBuffer = await generateReportPdfBuffer({
      deviceId,
      deviceName: finalDevName,
      dateLabel,
      activities: validActivities,
      inventoryMap,
      summary: {
        totalConsumed,
        totalRefilled,
        totalEvents,
        materialsCount,
      },
    });

    return {
      success: true,
      pdfBase64: pdfBuffer.toString("base64"),
      fileName,
      totalEvents,
    };
  } catch (err: any) {
    console.error("Failed to generate PDF for download:", err);
    return { success: false, error: err.message || "Could not generate PDF file." };
  }
}


// Persistent memory fallback for active schedules if table is being created
let localSchedulesFallback: ReportScheduleItem[] = [
  {
    scheduleId: "sched-default-daily",
    name: "Automated Daily Kitchen Report",
    deviceId: "all",
    deviceName: "All Fleet Appliances",
    frequency: "daily",
    recipients: ["electrogadgedc@gmail.com"],
    dateRangeType: "today",
    enabled: true,
    createdAt: new Date().toISOString(),
    lastRunAt: null,
    lastStatus: null,
  }
];

let tableCreationAttempted = false;

async function tryAutoCreateReportSchedulesTable() {
  if (tableCreationAttempted || !isAwsConfigured) return;
  tableCreationAttempted = true;
  try {
    console.log(`[AutoProvision] Requesting DynamoDB creation of ${TABLE_NAMES.REPORT_SCHEDULES}...`);
    await rawDynamoClient.send(new CreateTableCommand({
      TableName: TABLE_NAMES.REPORT_SCHEDULES,
      BillingMode: "PAY_PER_REQUEST",
      AttributeDefinitions: [{ AttributeName: "scheduleId", AttributeType: "S" }],
      KeySchema: [{ AttributeName: "scheduleId", KeyType: "HASH" }],
    }));
    console.log(`[AutoProvision] Table ${TABLE_NAMES.REPORT_SCHEDULES} creation initiated successfully.`);
  } catch (err: any) {
    if (err.name !== "ResourceInUseException") {
      console.warn("[AutoProvision] DynamoDB table creation note (SAM template handles deployment):", err.message);
    }
  }
}

/**
 * Server Action: Get all automated report schedules from KitchenOS_ReportSchedules table.
 */
export async function getReportSchedules(): Promise<{ success: boolean; schedules: ReportScheduleItem[]; error?: string }> {
  if (!isAwsConfigured) {
    return { success: true, schedules: localSchedulesFallback };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.REPORT_SCHEDULES,
    }));

    const items = (res.Items || []) as ReportScheduleItem[];
    const map = new Map<string, ReportScheduleItem>();
    localSchedulesFallback.forEach(s => map.set(s.scheduleId, s));
    items.forEach(s => map.set(s.scheduleId, s));

    const schedules = Array.from(map.values()).sort((a, b) => 
      new Date(b.createdAt || 0).getTime() - new Date(a.createdAt || 0).getTime()
    );

    return { success: true, schedules };
  } catch (err: any) {
    if (err.name === "ResourceNotFoundException" || err.message?.includes("not found")) {
      await tryAutoCreateReportSchedulesTable();
    }
    return { success: true, schedules: localSchedulesFallback };
  }
}

/**
 * Server Action: Save or Update a report schedule.
 */
export async function saveReportSchedule(input: {
  scheduleId?: string;
  name?: string;
  deviceId: string;
  deviceName?: string;
  frequency: "daily" | "weekly";
  recipients: string[];
  dateRangeType: "today" | "yesterday" | "last_7_days" | "custom";
  startDate?: string | null;
  endDate?: string | null;
  enabled?: boolean;
}) {
  try {
    const cleanRecipients = input.recipients
      .flatMap(r => r.split(","))
      .map(r => r.trim())
      .filter(r => r.includes("@"));

    if (cleanRecipients.length === 0) {
      return { success: false, error: "Please enter at least one valid recipient email address." };
    }

    const scheduleId = input.scheduleId || `sched_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`;
    const nowIso = new Date().toISOString();

    const scheduleItem: ReportScheduleItem = {
      scheduleId,
      name: input.name?.trim() || `Daily Report (${input.deviceId === "all" ? "Fleet" : input.deviceId})`,
      deviceId: input.deviceId,
      deviceName: input.deviceName || (input.deviceId === "all" ? "All Fleet Appliances" : input.deviceId),
      frequency: input.frequency || "daily",
      recipients: cleanRecipients,
      dateRangeType: input.dateRangeType || "today",
      startDate: input.startDate || null,
      endDate: input.endDate || null,
      enabled: input.enabled !== undefined ? input.enabled : true,
      createdAt: nowIso,
      updatedAt: nowIso,
      lastRunAt: null,
      lastStatus: null,
    };

    // Register in local store immediately so UI updates
    const existingIdx = localSchedulesFallback.findIndex(s => s.scheduleId === scheduleItem.scheduleId);
    if (existingIdx >= 0) {
      localSchedulesFallback[existingIdx] = scheduleItem;
    } else {
      localSchedulesFallback.unshift(scheduleItem);
    }

    if (isAwsConfigured) {
      try {
        await ddb.send(new PutCommand({
          TableName: TABLE_NAMES.REPORT_SCHEDULES,
          Item: scheduleItem,
        }));
      } catch (dbErr: any) {
        if (dbErr.name === "ResourceNotFoundException" || dbErr.message?.includes("not found")) {
          await tryAutoCreateReportSchedulesTable();
        } else {
          console.warn("Could not save to DynamoDB:", dbErr.message);
        }
      }
    }

    revalidatePath("/reports");
    return { success: true, schedule: scheduleItem, message: "Report schedule saved successfully!" };
  } catch (err: any) {
    console.error("Failed to save report schedule:", err);
    return { success: false, error: err.message || "Failed to save report schedule." };
  }
}

/**
 * Server Action: Delete a report schedule.
 */
export async function deleteReportSchedule(scheduleId: string) {
  try {
    localSchedulesFallback = localSchedulesFallback.filter(s => s.scheduleId !== scheduleId);
    if (isAwsConfigured) {
      try {
        await ddb.send(new DeleteCommand({
          TableName: TABLE_NAMES.REPORT_SCHEDULES,
          Key: { scheduleId },
        }));
      } catch (ignore) {}
    }

    revalidatePath("/reports");
    return { success: true, message: "Schedule deleted successfully." };
  } catch (err: any) {
    console.error("Failed to delete report schedule:", err);
    return { success: false, error: err.message || "Failed to delete schedule." };
  }
}

/**
 * Server Action: Toggle enabled / paused status of a report schedule.
 */
export async function toggleReportSchedule(scheduleId: string, enabled: boolean) {
  try {
    const item = localSchedulesFallback.find(s => s.scheduleId === scheduleId);
    if (item) {
      item.enabled = enabled;
      item.updatedAt = new Date().toISOString();
    }
    if (isAwsConfigured) {
      try {
        await ddb.send(new UpdateCommand({
          TableName: TABLE_NAMES.REPORT_SCHEDULES,
          Key: { scheduleId },
          UpdateExpression: "SET enabled = :en, updatedAt = :now",
          ExpressionAttributeValues: {
            ":en": enabled,
            ":now": new Date().toISOString(),
          },
        }));
      } catch (ignore) {}
    }

    revalidatePath("/reports");
    return { success: true, message: `Schedule ${enabled ? "resumed" : "paused"} successfully.` };
  } catch (err: any) {
    console.error("Failed to toggle report schedule:", err);
    return { success: false, error: err.message || "Failed to toggle schedule." };
  }
}

/**
 * Server Action: Manually execute a saved schedule right now.
 */
export async function triggerReportScheduleNow(scheduleId: string) {
  try {
    if (!isAwsConfigured) {
      return { success: true, message: "Simulated trigger: report sent successfully!" };
    }

    let sched: ReportScheduleItem | undefined;
    if (isAwsConfigured) {
      try {
        const res = await ddb.send(new GetCommand({
          TableName: TABLE_NAMES.REPORT_SCHEDULES,
          Key: { scheduleId },
        }));
        if (res.Item) sched = res.Item as ReportScheduleItem;
      } catch (e) {}
    }
    if (!sched) {
      sched = localSchedulesFallback.find(s => s.scheduleId === scheduleId);
    }
    if (!sched) {
      return { success: false, error: "Schedule not found." };
    }
    const sendRes = await sendReportNow({
      deviceId: sched.deviceId,
      deviceName: sched.deviceName,
      startDate: sched.startDate,
      endDate: sched.endDate,
      recipients: sched.recipients,
    });

    if (sendRes.success) {
      await ddb.send(new UpdateCommand({
        TableName: TABLE_NAMES.REPORT_SCHEDULES,
        Key: { scheduleId },
        UpdateExpression: "SET lastRunAt = :now, lastStatus = :st, lastFileName = :fn",
        ExpressionAttributeValues: {
          ":now": new Date().toISOString(),
          ":st": "SUCCESS",
          ":fn": sendRes.fileName || null,
        },
      }));
    } else {
      await ddb.send(new UpdateCommand({
        TableName: TABLE_NAMES.REPORT_SCHEDULES,
        Key: { scheduleId },
        UpdateExpression: "SET lastRunAt = :now, lastStatus = :st, lastError = :err",
        ExpressionAttributeValues: {
          ":now": new Date().toISOString(),
          ":st": "FAILED",
          ":err": sendRes.error || "Execution error",
        },
      }));
    }

    revalidatePath("/reports");
    return sendRes;
  } catch (err: any) {
    console.error("Failed to trigger schedule now:", err);
    return { success: false, error: err.message || "Failed to trigger schedule run." };
  }
}
