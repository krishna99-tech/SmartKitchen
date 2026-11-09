"use server";

import { ScanCommand, UpdateCommand, DeleteCommand, GetCommand, QueryCommand } from "@aws-sdk/lib-dynamodb";
import { PublishCommand } from "@aws-sdk/client-iot-data-plane";
import { SendRawEmailCommand } from "@aws-sdk/client-ses";
import { ddb, iotClient, sesClient, isAwsConfigured, TABLE_NAMES } from "../aws";
import { DeviceItem, DeviceScaleLabel } from "../types";
import { revalidatePath } from "next/cache";

function normalizeDevice(raw: any): DeviceItem {
  const isPaired = Boolean(raw.isPaired === 1 || raw.isPaired === true);

  // Extract REAL configured scales from DynamoDB labels
  const labels: DeviceScaleLabel[] = Array.isArray(raw.labels)
    ? raw.labels.map((l: any, i: number) => ({
        name: l.name || l.materialName || l.material || `Scale #${i + 1}`,
        capacity: typeof l.capacity === "number" ? l.capacity : 1000,
        weeklyLimit: typeof l.weeklyLimit === "number" ? l.weeklyLimit : 200,
      }))
    : [];

  const scaleCount = labels.length > 0 ? labels.length : (raw.dataCount || 3);

  // REAL ONLINE / OFFLINE STATUS:
  // Checked against AWS IoT Core presence attribute 'isOnline' in DynamoDB
  // or heartbeats received within the last 15 minutes.
  // We NEVER assume online simply because a device is paired.
  let isOnline = false;
  if (typeof raw.isOnline === "boolean") {
    isOnline = raw.isOnline;
  } else if (raw.lastSeenAt || raw.lastEventAt) {
    const lastTimestamp = Number(raw.lastSeenAt || raw.lastEventAt);
    const fifteenMinutes = 15 * 60 * 1000;
    isOnline = Date.now() - lastTimestamp < fifteenMinutes;
  }

  const status: "ONLINE" | "OFFLINE" | "PROVISIONING" = isOnline
    ? "ONLINE"
    : isPaired
    ? "OFFLINE"
    : "PROVISIONING";

  // Last seen timestamp
  let lastSeenStr = "Offline";
  if (raw.lastSeenAt || raw.lastEventAt) {
    const ts = Number(raw.lastSeenAt || raw.lastEventAt);
    lastSeenStr = new Date(ts).toISOString();
  } else if (raw.lastSeen) {
    lastSeenStr = String(raw.lastSeen);
  }

  // REAL calibration factors:
  // Firmware constant is 197.85f (from firmware Config.h)
  // Strictly matched to the number of CONFIGURED scales (scaleCount).
  const DEFAULT_FACTOR = 197.85;
  const calibrationFactors = Array.isArray(raw.calibrationFactors) && raw.calibrationFactors.length >= scaleCount
    ? raw.calibrationFactors.slice(0, scaleCount)
    : Array.from({ length: scaleCount }, (_, i) =>
        raw.calibrationFactors && typeof raw.calibrationFactors[i] === "number"
          ? raw.calibrationFactors[i]
          : DEFAULT_FACTOR
      );

  return {
    deviceId: raw.deviceId || "Unknown-Device",
    userId: raw.userId || raw.ownerId || null,
    deviceName: raw.deviceName || `KitchenOS Hardware (${scaleCount}-Ch)`,
    isPaired,
    isOnline,
    firmwareVersion: raw.firmwareVersion || "v2.0.4-unified",
    scaleCount,
    labels,
    lastSeen: lastSeenStr,
    wifiSsid: raw.wifiSsid || (isOnline ? "WiFi Connected" : "Not Connected"),
    ipAddress: raw.ipAddress || (isOnline ? "192.168.29.139" : "Offline"),
    calibrationFactors,
    batteryPercent: raw.batteryPercent,
    status,
    reportEmail: raw.reportEmail || "",
    dailyReportEnabled: Boolean(raw.dailyReportEnabled),
  };
}

export async function getDevices(): Promise<{ devices: DeviceItem[]; error?: string }> {
  if (!isAwsConfigured) {
    return { 
      devices: [], 
      error: "AWS credentials not configured. Please add AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, and AWS_REGION to admin_portal/.env.local." 
    };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.DEVICES,
    }));
    const rawItems = res.Items || [];
    return { devices: rawItems.map(normalizeDevice) };
  } catch (err: any) {
    console.error("DynamoDB devices scan error:", err);
    return { devices: [], error: err.message || "Failed to scan KitchenOS_Devices table." };
  }
}

export async function sendDeviceCommand(deviceId: string, action: "tare" | "buzzer" | "reboot" | "sync", sensorIndex = -1) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured in .env.local." };
  }

  const topic = `kitchenos/${deviceId}/command`;
  const payload = JSON.stringify({ action, sensorIndex, timestamp: Date.now() });

  try {
    await iotClient.send(new PublishCommand({
      topic,
      payload: Buffer.from(payload),
      qos: 1,
    }));
    return { success: true, message: `Command '${action}' published to topic ${topic}` };
  } catch (err: any) {
    console.error("Failed to publish IoT command:", err);
    return { success: false, error: err.message };
  }
}

export async function deleteDevice(deviceId: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    // 1. Delete device record from KitchenOS_Devices table
    await ddb.send(new DeleteCommand({
      TableName: TABLE_NAMES.DEVICES,
      Key: { deviceId },
    }));

    // 2. Cleanup associated inventory containers in KitchenOS_Inventory
    try {
      const invScan = await ddb.send(new ScanCommand({
        TableName: TABLE_NAMES.INVENTORY,
        FilterExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceId },
      }));
      for (const item of (invScan.Items || [])) {
        if (item.deviceId && item.material) {
          await ddb.send(new DeleteCommand({
            TableName: TABLE_NAMES.INVENTORY,
            Key: { deviceId: item.deviceId, material: item.material },
          }));
        }
      }
    } catch (e) {
      console.warn("Failed to purge device inventory:", e);
    }

    revalidatePath("/devices");
    revalidatePath("/inventory");
    revalidatePath("/overview");
    return { success: true };
  } catch (err: any) {
    console.error("Failed to delete device from DynamoDB:", err);
    return { success: false, error: err.message || "Failed to delete device." };
  }
}

export async function unpairDevice(deviceId: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    await ddb.send(new UpdateCommand({
      TableName: TABLE_NAMES.DEVICES,
      Key: { deviceId },
      UpdateExpression: "SET isPaired = :f, userId = :null, ownerId = :null",
      ExpressionAttributeValues: { ":f": 0, ":null": null },
    }));
    await sendDeviceCommand(deviceId, "reboot");
    revalidatePath("/devices");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function updateCalibrationFactor(deviceId: string, scaleIndex: number, newFactor: number) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    await ddb.send(new UpdateCommand({
      TableName: TABLE_NAMES.DEVICES,
      Key: { deviceId },
      UpdateExpression: `SET calibrationFactors[${scaleIndex}] = :val`,
      ExpressionAttributeValues: { ":val": newFactor },
    }));
    revalidatePath("/devices");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function saveDailyReportConfig(deviceId: string, recipientEmail: string, enabled: boolean) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  const email = (recipientEmail || "").trim();
  if (enabled && (!email || !email.includes("@"))) {
    return { success: false, error: "Please enter a valid recipient email address to enable daily reports." };
  }

  try {
    const devRes = await ddb.send(new UpdateCommand({
      TableName: TABLE_NAMES.DEVICES,
      Key: { deviceId },
      UpdateExpression: "SET reportEmail = :email, dailyReportEnabled = :en",
      ExpressionAttributeValues: {
        ":email": email,
        ":en": enabled,
      },
      ReturnValues: "ALL_NEW",
    }));

    const ownerId = devRes.Attributes?.userId || devRes.Attributes?.ownerId;
    if (ownerId) {
      try {
        await ddb.send(new UpdateCommand({
          TableName: TABLE_NAMES.USER_SETTINGS,
          Key: { userId: ownerId },
          UpdateExpression: "SET dailyEmailReport = :cfg",
          ExpressionAttributeValues: {
            ":cfg": {
              enabled,
              recipientEmail: email,
              selectedDeviceId: deviceId,
              updatedAt: Date.now(),
            },
          },
        }));
      } catch (err) {
        console.warn("Could not sync to UserSettings:", err);
      }
    }

    revalidatePath("/devices");
    return {
      success: true,
      message: enabled
        ? `Daily report schedule saved for ${email} (Automated dispatch every evening at 10:00 PM IST).`
        : `Daily automated report schedule disabled for ${deviceId}.`,
    };
  } catch (err: any) {
    console.error("Failed to save daily report config:", err);
    return { success: false, error: err.message || "Failed to update daily report settings." };
  }
}

export async function sendDailyReportNow(deviceId: string, recipientEmail: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  const email = (recipientEmail || "").trim();
  if (!email || !email.includes("@")) {
    return { success: false, error: "Please enter a valid recipient email address." };
  }

  try {
    const IST_OFFSET = 5.5 * 60 * 60 * 1000;
    const now = new Date();
    const istNow = new Date(now.getTime() + IST_OFFSET);
    const year = istNow.getUTCFullYear();
    const month = istNow.getUTCMonth();
    const day = istNow.getUTCDate();

    const startIst = new Date(Date.UTC(year, month, day, 0, 0, 0, 0));
    const startTs = startIst.getTime() - IST_OFFSET;
    const endTs = startTs + (24 * 60 * 60 * 1000) - 1;
    const formattedDate = `${year}-${String(month + 1).padStart(2, "0")}-${String(day).padStart(2, "0")}`;

    const actRes = await ddb.send(new QueryCommand({
      TableName: TABLE_NAMES.ACTIVITY,
      KeyConditionExpression: "deviceId = :d AND #ts BETWEEN :start AND :end",
      ExpressionAttributeNames: { "#ts": "timestamp" },
      ExpressionAttributeValues: { ":d": deviceId, ":start": startTs, ":end": endTs },
    }));
    const activities = actRes.Items || [];

    let inventoryMap: Record<string, any> = {};
    try {
      const invRes = await ddb.send(new QueryCommand({
        TableName: TABLE_NAMES.INVENTORY,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceId },
      }));
      (invRes.Items || []).forEach((item: any) => {
        inventoryMap[item.material] = item;
      });
    } catch (e) {}

    let deviceName = deviceId;
    try {
      const devRes = await ddb.send(new GetCommand({
        TableName: TABLE_NAMES.DEVICES,
        Key: { deviceId },
      }));
      if (devRes.Item?.deviceName) deviceName = devRes.Item.deviceName;
    } catch (e) {}

    const escapeCsv = (val: any) => {
      if (val === null || val === undefined) return '""';
      const s = String(val);
      if (s.includes('"') || s.includes(',') || s.includes('\n') || s.includes('\r')) {
        return `"${s.replace(/"/g, '""')}"`;
      }
      return `"${s}"`;
    };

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
      "Notes",
    ];

    const rows = [headers.map(escapeCsv).join(",")];
    let totalConsumed = 0;
    let totalRefilled = 0;

    activities.sort((a: any, b: any) => (a.timestamp || 0) - (b.timestamp || 0));

    activities.forEach((act: any) => {
      const type = (act.type || act.eventType || "unknown").toLowerCase();
      const material = act.material || act.materialName || "Unknown";
      const amount = Number(act.amount || 0);
      const remaining = act.remainingWeight !== undefined ? Number(act.remainingWeight) : (inventoryMap[material]?.currentWeight ?? "");
      const limit = inventoryMap[material]?.weeklyLimit || "";

      if (type === "consumption") totalConsumed += amount;
      if (type === "refill") totalRefilled += amount;

      const formatTime = (ts: number) => {
        const d = new Date(ts + IST_OFFSET);
        return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, "0")}-${String(d.getUTCDate()).padStart(2, "0")} ${String(d.getUTCHours()).padStart(2, "0")}:${String(d.getUTCMinutes()).padStart(2, "0")}:${String(d.getUTCSeconds()).padStart(2, "0")}`;
      };

      const slot = act.slot !== undefined ? `CH ${Number(act.slot) + 1}` : (act.sensorIndex !== undefined ? `CH ${Number(act.sensorIndex) + 1}` : "");

      rows.push([
        formatTime(act.timestamp),
        deviceId,
        deviceName,
        slot,
        material,
        type.toUpperCase(),
        amount ? amount.toFixed(1) : "0.0",
        remaining !== "" ? Number(remaining).toFixed(1) : "",
        limit !== "" ? Number(limit).toFixed(1) : "",
        act.notes || "",
      ].map(escapeCsv).join(","));
    });

    const csvContent = rows.join("\r\n");
    const fileName = `KitchenOS_Report_${deviceId}_${formattedDate}.csv`;

    const boundary = "====_KitchenOS_Admin_" + Date.now().toString(16) + "_====";
    const base64Csv = Buffer.from(csvContent, "utf-8").toString("base64");
    const sender = process.env.SES_SENDER_EMAIL || "reports@smartkitchen.io";
    const subject = `KitchenOS Daily Report — ${deviceName} — ${formattedDate}`;

    const htmlBody = `
<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; background-color: #0b0f17; color: #f8fafc; padding: 24px; margin: 0;">
  <div style="max-width: 600px; margin: 0 auto; background-color: #151c28; border: 1px solid #263244; border-radius: 12px; padding: 28px;">
    <h2 style="color: #10b981; margin: 0 0 8px 0;">KitchenOS Daily Activity Report</h2>
    <p style="color: #94a3b8; margin: 0 0 16px 0; font-size: 13px;">Device: <strong style="color: #f59e0b;">${deviceName} (${deviceId})</strong> | Date: <strong>${formattedDate}</strong></p>
    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin: 16px 0;">
      <div style="background-color: #0d131d; padding: 12px; border-radius: 8px; border: 1px solid #1e293b;">
        <span style="font-size: 11px; color: #94a3b8;">Total Consumed</span>
        <div style="font-size: 22px; font-weight: bold; color: #10b981;">${totalConsumed.toFixed(1)} g</div>
      </div>
      <div style="background-color: #0d131d; padding: 12px; border-radius: 8px; border: 1px solid #1e293b;">
        <span style="font-size: 11px; color: #94a3b8;">Total Refilled</span>
        <div style="font-size: 22px; font-weight: bold; color: #38bdf8;">${totalRefilled.toFixed(1)} g</div>
      </div>
    </div>
    <div style="background-color: #0d1824; border: 1px solid #0284c7; border-radius: 8px; padding: 12px; margin-top: 16px;">
      <p style="margin: 0; font-size: 13px; color: #38bdf8; font-weight: bold;">📎 Attached: ${fileName}</p>
      <p style="margin: 4px 0 0 0; font-size: 11px; color: #94a3b8;">(${activities.length} total events recorded today in IST)</p>
    </div>
    <p style="font-size: 11px; color: #64748b; margin-top: 20px; border-top: 1px solid #263244; padding-top: 12px;">Dispatched on-demand from KitchenOS Admin Portal via Amazon SES (${process.env.SES_REGION || "us-east-1"}).</p>
  </div>
</body>
</html>`;

    const rawMime = [
      `From: KitchenOS Reports <${sender}>`,
      `To: ${email}`,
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
      RawMessage: {
        Data: Buffer.from(rawMime),
      },
    }));

    return {
      success: true,
      message: `Daily CSV report (${fileName}) sent successfully to ${email}! (SES Message ID: ${sesResult.MessageId})`,
    };
  } catch (err: any) {
    console.error("Failed to send daily report email now:", err);
    return { success: false, error: err.message || "Failed to dispatch report via SES." };
  }
}
