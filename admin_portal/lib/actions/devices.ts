"use server";

import { ScanCommand, UpdateCommand, DeleteCommand, PutCommand } from "@aws-sdk/lib-dynamodb";
import { PublishCommand } from "@aws-sdk/client-iot-data-plane";
import { ddb, iotClient, isAwsConfigured, TABLE_NAMES } from "../aws";
import { MOCK_DEVICES } from "../mock-data";
import { DeviceItem } from "../types";
import { revalidatePath } from "next/cache";

// In-memory fallback state for mock mode changes during session
let inMemoryDevices = [...MOCK_DEVICES];

export async function getDevices(): Promise<{ devices: DeviceItem[]; isMock: boolean }> {
  if (!isAwsConfigured) {
    return { devices: inMemoryDevices, isMock: true };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.DEVICES,
    }));
    const items = (res.Items as DeviceItem[]) || [];
    return { devices: items.length > 0 ? items : inMemoryDevices, isMock: items.length === 0 };
  } catch (err) {
    console.warn("DynamoDB scan failed, falling back to mock devices:", err);
    return { devices: inMemoryDevices, isMock: true };
  }
}

export async function sendDeviceCommand(deviceId: string, action: "tare" | "buzzer" | "reboot" | "sync", sensorIndex = -1) {
  const topic = `kitchenos/${deviceId}/command`;
  const payload = JSON.stringify({ action, sensorIndex, timestamp: Date.now() });

  if (isAwsConfigured) {
    try {
      await iotClient.send(new PublishCommand({
        topic,
        payload: Buffer.from(payload),
        qos: 1,
      }));
      return { success: true, message: `Command '${action}' published to ${topic}` };
    } catch (err: any) {
      console.warn("Failed to publish IoT command:", err);
      return { success: false, error: err.message };
    }
  }

  // Mock behavior
  return { success: true, message: `[Simulated] Sent '${action}' command to ${deviceId}` };
}

export async function unpairDevice(deviceId: string) {
  if (isAwsConfigured) {
    try {
      await ddb.send(new UpdateCommand({
        TableName: TABLE_NAMES.DEVICES,
        Key: { deviceId },
        UpdateExpression: "SET isPaired = :f, userId = :null",
        ExpressionAttributeValues: { ":f": false, ":null": null },
      }));
      await sendDeviceCommand(deviceId, "reboot");
      revalidatePath("/devices");
      return { success: true };
    } catch (err: any) {
      return { success: false, error: err.message };
    }
  }

  inMemoryDevices = inMemoryDevices.map(d =>
    d.deviceId === deviceId ? { ...d, isPaired: false, userId: null, status: "PROVISIONING" } : d
  );
  revalidatePath("/devices");
  return { success: true };
}

export async function updateCalibrationFactor(deviceId: string, scaleIndex: number, newFactor: number) {
  if (isAwsConfigured) {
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

  inMemoryDevices = inMemoryDevices.map(d => {
    if (d.deviceId === deviceId && d.calibrationFactors) {
      const copy = [...d.calibrationFactors];
      copy[scaleIndex] = newFactor;
      return { ...d, calibrationFactors: copy };
    }
    return d;
  });
  revalidatePath("/devices");
  return { success: true };
}

