"use server";

import { ScanCommand, UpdateCommand, DeleteCommand } from "@aws-sdk/lib-dynamodb";
import { PublishCommand } from "@aws-sdk/client-iot-data-plane";
import { ddb, iotClient, isAwsConfigured, TABLE_NAMES } from "../aws";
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
