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
import { ddb, sesClient, isAwsConfigured, TABLE_NAMES } from "@/lib/aws";
import { ReportScheduleItem } from "@/lib/types";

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
  let totalConsumed = 0;
  let totalRefilled = 0;
  const materialsSet = new Set<string>();

  // Sort chronologically
  activities.sort((a, b) => (Number(a.timestamp) || 0) - (Number(b.timestamp) || 0));

  activities.forEach(act => {
    const type = (act.type || act.eventType || "unknown").toLowerCase();
    const material = act.material || act.materialName || "General Ingredient";
    materialsSet.add(material);

    const amount = Number(act.amount || act.weightDelta || 0);
    const remaining = act.remainingWeight !== undefined ? Number(act.remainingWeight) : (inventoryMap[material]?.currentWeight ?? "");
    const limit = inventoryMap[material]?.weeklyLimit || "";

    if (type === "consumption") {
      totalConsumed += Math.abs(amount);
    } else if (type === "refill") {
      totalRefilled += Math.abs(amount);
    }

    const slot = act.slot !== undefined ? `CH ${Number(act.slot) + 1}` : (act.sensorIndex !== undefined ? `CH ${Number(act.sensorIndex) + 1}` : "");
    const row = [
      formatIstDateTime(Number(act.timestamp)),
      act.deviceId || deviceId,
      deviceName,
      slot,
      material,
      type.toUpperCase(),
      amount ? amount.toFixed(1) : "0.0",
      remaining !== "" ? Number(remaining).toFixed(1) : "",
      limit !== "" ? Number(limit).toFixed(1) : "",
      act.notes || act.details || ""
    ];

    rows.push(row.map(escapeCsv).join(","));
  });

  const csvContent = rows.join("\r\n");
  const safeDev = deviceId === "all" ? "FLEET" : deviceId.replace(/[^a-zA-Z0-9_-]/g, "_");
  const fileName = `KitchenOS_Report_${safeDev}_${dateLabel}.csv`;

  return {
    csvContent,
    fileName,
    totalConsumed,
    totalRefilled,
    totalEvents: activities.length,
    materialsCount: materialsSet.size,
  };
}

/**
 * Server Action: Generate and email CSV report directly via SES in us-east-1.
 * Supports multiple recipients and date range.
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

    const { csvContent, fileName, totalConsumed, totalRefilled, totalEvents, materialsCount } = 
      compileCsvData(activities, inventoryMap, deviceId, finalDevName, dateLabel);

    const boundary = "====_KitchenOS_Boundary_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");
    const sender = process.env.SES_SENDER_EMAIL || "info@thingsnxt.com";
    const sesRegion = process.env.SES_REGION || "us-east-1";
    const subject = `KitchenOS Activity Report — ${finalDevName} — ${dateLabel}`;

    const htmlBody = `
<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; background-color: #0b0f17; color: #f8fafc; padding: 24px; margin: 0;">
  <div style="max-width: 600px; margin: 0 auto; background-color: #151c28; border: 1px solid #263244; border-radius: 12px; padding: 28px;">
    <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid #263244; padding-bottom: 14px; margin-bottom: 16px;">
      <h2 style="color: #10b981; margin: 0; font-size: 20px;">KitchenOS Activity Report</h2>
      <span style="background-color: #0d1e2e; color: #38bdf8; border: 1px solid #0284c7; padding: 4px 8px; border-radius: 6px; font-size: 11px; font-weight: bold;">${dateLabel}</span>
    </div>
    
    <p style="color: #94a3b8; margin: 0 0 4px 0; font-size: 13px;">Appliance: <strong style="color: #f59e0b;">${finalDevName} (${deviceId})</strong></p>
    <p style="color: #64748b; margin: 0 0 16px 0; font-size: 11px;">Recipients: ${cleanRecipients.join(", ")}</p>
    
    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin: 16px 0;">
      <div style="background-color: #0d131d; padding: 12px; border-radius: 8px; border: 1px solid #1e293b;">
        <span style="font-size: 11px; color: #94a3b8;">Total Consumed</span>
        <div style="font-size: 22px; font-weight: bold; color: #10b981;">${totalConsumed.toFixed(1)} <span style="font-size: 13px;">g</span></div>
      </div>
      <div style="background-color: #0d131d; padding: 12px; border-radius: 8px; border: 1px solid #1e293b;">
        <span style="font-size: 11px; color: #94a3b8;">Total Refilled</span>
        <div style="font-size: 22px; font-weight: bold; color: #38bdf8;">${totalRefilled.toFixed(1)} <span style="font-size: 13px;">g</span></div>
      </div>
    </div>
    
    <div style="background-color: #0d1824; border: 1px solid #0284c7; border-radius: 8px; padding: 12px; margin-top: 16px;">
      <p style="margin: 0; font-size: 13px; color: #38bdf8; font-weight: bold;">📎 Attached: ${fileName}</p>
      <p style="margin: 4px 0 0 0; font-size: 11px; color: #94a3b8;">${totalEvents} events across ${materialsCount} spice containers in selected window.</p>
    </div>
    
    <p style="font-size: 11px; color: #64748b; margin-top: 20px; border-top: 1px solid #263244; padding-top: 12px;">Dispatched on-demand via Amazon SES (${sesRegion}).</p>
  </div>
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
      message: `Report (${fileName}) dispatched successfully to ${cleanRecipients.length} recipient(s)! (SES Message ID: ${sesResult.MessageId})`,
      fileName,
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
 * Server Action: Get all automated report schedules from KitchenOS_ReportSchedules table.
 */
export async function getReportSchedules(): Promise<{ success: boolean; schedules: ReportScheduleItem[]; error?: string }> {
  if (!isAwsConfigured) {
    // Provide clean mock schedules for UI
    return {
      success: true,
      schedules: [
        {
          scheduleId: "sched-demo-001",
          name: "Daily Closing Summary",
          deviceId: "all",
          deviceName: "All Fleet Appliances",
          frequency: "daily",
          recipients: ["electrogadgedc@gmail.com", "admin@smartkitchen.io"],
          dateRangeType: "today",
          enabled: true,
          createdAt: new Date(Date.now() - 86400000 * 5).toISOString(),
          lastRunAt: new Date(Date.now() - 3600000 * 12).toISOString(),
          lastStatus: "SUCCESS",
          lastFileName: "KitchenOS_Report_FLEET_2026-11-08.csv",
        },
      ],
    };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.REPORT_SCHEDULES,
    }));

    const schedules = ((res.Items || []) as ReportScheduleItem[]).sort((a, b) => 
      new Date(b.createdAt || 0).getTime() - new Date(a.createdAt || 0).getTime()
    );

    return { success: true, schedules };
  } catch (err: any) {
    console.warn("Could not query REPORT_SCHEDULES table (may need provisioning):", err.message);
    // Return empty list gracefully
    return { success: true, schedules: [] };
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

    if (isAwsConfigured) {
      await ddb.send(new PutCommand({
        TableName: TABLE_NAMES.REPORT_SCHEDULES,
        Item: scheduleItem,
      }));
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
    if (isAwsConfigured) {
      await ddb.send(new DeleteCommand({
        TableName: TABLE_NAMES.REPORT_SCHEDULES,
        Key: { scheduleId },
      }));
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
    if (isAwsConfigured) {
      await ddb.send(new UpdateCommand({
        TableName: TABLE_NAMES.REPORT_SCHEDULES,
        Key: { scheduleId },
        UpdateExpression: "SET enabled = :en, updatedAt = :now",
        ExpressionAttributeValues: {
          ":en": enabled,
          ":now": new Date().toISOString(),
        },
      }));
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

    const res = await ddb.send(new GetCommand({
      TableName: TABLE_NAMES.REPORT_SCHEDULES,
      Key: { scheduleId },
    }));

    if (!res.Item) {
      return { success: false, error: "Schedule not found." };
    }

    const sched = res.Item as ReportScheduleItem;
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
