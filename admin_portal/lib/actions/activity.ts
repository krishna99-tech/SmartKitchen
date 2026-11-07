"use server";

import { ScanCommand, QueryCommand, DeleteCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { ActivityEventItem } from "../types";
import { revalidatePath } from "next/cache";

function normalizeActivityItem(raw: any, index: number): ActivityEventItem {
  const eventType = raw.eventType || raw.type || raw.event || "activity";
  const details = raw.details || raw.description || raw.title || raw.message || "Activity recorded";
  const materialName = raw.materialName || raw.material || undefined;
  
  let timestampStr = new Date().toISOString();
  let rawTimestamp: number | undefined = undefined;

  if (raw.timestamp !== undefined && raw.timestamp !== null) {
    if (typeof raw.timestamp === "number") {
      rawTimestamp = raw.timestamp;
      timestampStr = new Date(raw.timestamp).toISOString();
    } else {
      const parsedNum = Number(raw.timestamp);
      if (!isNaN(parsedNum) && parsedNum > 100000) {
        rawTimestamp = parsedNum;
        timestampStr = new Date(parsedNum).toISOString();
      } else {
        const parsed = new Date(raw.timestamp);
        timestampStr = isNaN(parsed.getTime()) ? String(raw.timestamp) : parsed.toISOString();
        rawTimestamp = isNaN(parsed.getTime()) ? undefined : parsed.getTime();
      }
    }
  }

  const id = raw.id || `${raw.deviceId || "dev"}-${rawTimestamp || index}-${index}`;

  return {
    id,
    deviceId: raw.deviceId || "KitchenOS-Hardware",
    timestamp: timestampStr,
    rawTimestamp,
    eventType,
    materialName,
    details,
    weightDelta: raw.weightDelta ?? raw.amount ?? undefined,
    currentWeight: raw.currentWeight ?? undefined,
    sensorIndex: raw.sensorIndex ?? undefined,
  };
}

export async function getActivityEvents(deviceIdFilter?: string): Promise<{ events: ActivityEventItem[]; error?: string }> {
  if (!isAwsConfigured) {
    return { 
      events: [], 
      error: "AWS credentials not configured. Please add AWS_ACCESS_KEY_ID to admin_portal/.env.local." 
    };
  }

  try {
    let rawItems: any[] = [];

    if (deviceIdFilter && deviceIdFilter !== "ALL") {
      const res = await ddb.send(new QueryCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceIdFilter },
        ScanIndexForward: false,
        Limit: 250,
      }));
      rawItems = res.Items || [];
    } else {
      // Discover known fleet devices to query each partition directly in parallel
      const devScan = await ddb.send(new ScanCommand({
        TableName: TABLE_NAMES.DEVICES,
        ProjectionExpression: "deviceId",
      }));
      const deviceIds = (devScan.Items || []).map((d) => d.deviceId).filter(Boolean);

      if (deviceIds.length > 0) {
        const queries = deviceIds.map((dId) =>
          ddb.send(new QueryCommand({
            TableName: TABLE_NAMES.ACTIVITY,
            KeyConditionExpression: "deviceId = :d",
            ExpressionAttributeValues: { ":d": dId },
            ScanIndexForward: false,
            Limit: 80,
          })).then((r) => r.Items || []).catch(() => [])
        );

        const results = await Promise.all(queries);
        rawItems = results.flat();
      }

      // If no devices registered or empty results, fallback to a table scan
      if (rawItems.length === 0) {
        const scanRes = await ddb.send(new ScanCommand({
          TableName: TABLE_NAMES.ACTIVITY,
          Limit: 150,
        }));
        rawItems = scanRes.Items || [];
      }
    }

    const items: ActivityEventItem[] = rawItems.map(normalizeActivityItem);

    // Sort descending by timestamp (newest first)
    items.sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime());

    return { events: items };
  } catch (err: any) {
    console.error("Activity query error:", err);
    return { events: [], error: err.message || "Failed to query KitchenOS_Activity table." };
  }
}

export async function getActivityDeviceCounts(): Promise<Record<string, number>> {
  if (!isAwsConfigured) return {};

  try {
    const devScan = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.DEVICES,
      ProjectionExpression: "deviceId",
    }));
    const deviceIds = (devScan.Items || []).map((d) => d.deviceId).filter(Boolean);

    const counts: Record<string, number> = {};
    await Promise.all(
      deviceIds.map(async (dId) => {
        try {
          const res = await ddb.send(new QueryCommand({
            TableName: TABLE_NAMES.ACTIVITY,
            KeyConditionExpression: "deviceId = :d",
            ExpressionAttributeValues: { ":d": dId },
            Select: "COUNT",
          }));
          counts[dId] = res.Count || 0;
        } catch {
          counts[dId] = 0;
        }
      })
    );
    return counts;
  } catch (err) {
    console.error("Failed to count device activity:", err);
    return {};
  }
}

export async function deleteActivityEvent(
  deviceId: string,
  timestamp: number | string
): Promise<{ success: boolean; error?: string }> {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  const numericTimestamp = typeof timestamp === "number" ? timestamp : Number(timestamp);
  if (isNaN(numericTimestamp)) {
    return { success: false, error: "Invalid timestamp key provided." };
  }

  try {
    await ddb.send(
      new DeleteCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        Key: {
          deviceId,
          timestamp: numericTimestamp,
        },
      })
    );
    revalidatePath("/activity");
    return { success: true };
  } catch (err: any) {
    console.error("Failed to delete activity log from DynamoDB:", err);
    return { success: false, error: err.message || "Failed to delete activity item." };
  }
}

export async function deleteMultipleActivityEvents(
  items: { deviceId: string; timestamp: number | string }[]
): Promise<{ success: boolean; deletedCount: number; error?: string }> {
  if (!isAwsConfigured) {
    return { success: false, deletedCount: 0, error: "AWS credentials not configured." };
  }

  try {
    let deletedCount = 0;
    for (const item of items) {
      if (!item.deviceId || item.timestamp === undefined || item.timestamp === null) continue;
      const numTs = typeof item.timestamp === "number" ? item.timestamp : Number(item.timestamp);
      if (isNaN(numTs)) continue;

      await ddb.send(
        new DeleteCommand({
          TableName: TABLE_NAMES.ACTIVITY,
          Key: {
            deviceId: item.deviceId,
            timestamp: numTs,
          },
        })
      );
      deletedCount++;
    }
    revalidatePath("/activity");
    return { success: true, deletedCount };
  } catch (err: any) {
    console.error("Failed to delete batch activity logs:", err);
    return { success: false, deletedCount: 0, error: err.message || "Failed batch delete." };
  }
}

