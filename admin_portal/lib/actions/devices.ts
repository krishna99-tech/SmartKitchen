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
        ? `Daily report schedule saved for ${email} (Automated dispatch daily at Midnight / 12:00 AM IST).`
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

    // Sort chronologically first
    activities.sort((a: any, b: any) => (a.timestamp || 0) - (b.timestamp || 0));

    // Filter out presence events and deduplicate duplicate tare events within 5 seconds
    const validActivities: any[] = [];
    const lastTareMap = new Map<string, number>();

    activities.forEach((act: any) => {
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

    validActivities.forEach((act: any) => {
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

      rows.push([
        formatTime(act.timestamp),
        deviceId,
        deviceName,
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
    const sender = process.env.SES_SENDER_EMAIL || "info@thingsnxt.com";
    const sesRegion = process.env.SES_REGION || "us-east-1";
    const subject = `KitchenOS Daily Report — ${deviceName} — ${formattedDate}`;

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
                      📅 ${formattedDate}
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
                          <div style="font-size: 17px; font-weight: 700; color: #0F172A; margin-top: 3px;">${deviceName}</div>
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
                      Delivered to: <strong style="color: #334155;">${email}</strong>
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
                    <!-- Events -->
                    <td width="48%" style="background-color: #FAF5FF; border: 1px solid #E9D5FF; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #6B21A8; text-transform: uppercase; letter-spacing: 0.5px;">Scale Events</div>
                      <div style="font-size: 26px; font-weight: 800; color: #7C3AED; margin-top: 6px;">
                        ${validActivities.length}
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">Consumption & tare logs</div>
                    </td>
                    <td width="4%">&nbsp;</td>
                    <!-- Status -->
                    <td width="48%" style="background-color: #FFFBEB; border: 1px solid #FDE68A; border-radius: 12px; padding: 16px;" valign="top">
                      <div style="font-size: 11px; font-weight: 700; color: #92400E; text-transform: uppercase; letter-spacing: 0.5px;">Report Cycle</div>
                      <div style="font-size: 20px; font-weight: 800; color: #D97706; margin-top: 6px;">
                        Full 24h
                      </div>
                      <div style="font-size: 11px; color: #475569; margin-top: 4px;">00:00 – 23:59 IST</div>
                    </td>
                  </tr>
                </table>
              </div>

              <!-- Attachment Box -->
              <table role="presentation" width="100%" border="0" cellspacing="0" cellpadding="0" style="background-color: #F0F9FF; border: 1px solid #0284C7; border-radius: 12px; padding: 16px; margin-top: 20px;">
                <tr>
                  <td width="36" valign="middle">
                    <div style="width: 32px; height: 32px; background-color: #0284C7; border-radius: 8px; text-align: center; line-height: 32px; font-size: 16px; color: #FFFFFF;">
                      📎
                    </div>
                  </td>
                  <td style="padding-left: 12px;" valign="middle">
                    <div style="font-size: 14px; font-weight: 700; color: #0369A1;">${fileName}</div>
                    <div style="font-size: 11px; color: #475569; margin-top: 2px;">
                      Attached RFC-4180 CSV spreadsheet. Ready for Microsoft Excel, Apple Numbers, or Google Sheets.
                    </div>
                  </td>
                </tr>
              </table>

              <!-- Security & Domain Verification Notice -->
              <div style="margin-top: 22px; padding: 12px 14px; background-color: #F8FAFC; border-radius: 8px; border-left: 3px solid #059669; font-size: 11px; color: #475569; line-height: 1.5;">
                🔒 <strong>Authenticated Dispatch:</strong> Sent via Amazon SES (<span style="color: #0F172A;">${sesRegion}</span>) from verified domain <strong style="color: #059669;">notify.thingsnxt.com</strong>.
              </div>

              <!-- Footer -->
              <div style="margin-top: 24px; padding-top: 16px; border-top: 1px solid #E2E8F0; text-align: center; font-size: 11px; color: #94A3B8;">
                KitchenOS Fleet Platform • Automated Report Engine<br />
                Generated on-demand from KitchenOS Admin Portal.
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
