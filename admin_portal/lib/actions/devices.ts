"use server";

import { ScanCommand, UpdateCommand } from "@aws-sdk/lib-dynamodb";
import { PublishCommand } from "@aws-sdk/client-iot-data-plane";
import { ddb, iotClient, isAwsConfigured, TABLE_NAMES } from "../aws";
import { DeviceItem } from "../types";
import { revalidatePath } from "next/cache";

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
    return { devices: (res.Items as DeviceItem[]) || [] };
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

export async function unpairDevice(deviceId: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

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
