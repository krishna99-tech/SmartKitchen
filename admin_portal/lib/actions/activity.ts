"use server";

import { ScanCommand, QueryCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { ActivityEventItem } from "../types";

function normalizeActivityItem(raw: any, index: number): ActivityEventItem {
  const eventType = raw.eventType || raw.type || raw.event || "activity";
  const details = raw.details || raw.description || raw.title || raw.message || "Activity recorded";
  const materialName = raw.materialName || raw.material || undefined;
  
  let timestampStr = new Date().toISOString();
  if (raw.timestamp !== undefined && raw.timestamp !== null) {
    if (typeof raw.timestamp === "number") {
      timestampStr = new Date(raw.timestamp).toISOString();
    } else {
      const parsed = new Date(raw.timestamp);
      timestampStr = isNaN(parsed.getTime()) ? String(raw.timestamp) : parsed.toISOString();
    }
  }

  const id = raw.id || `${raw.deviceId || "dev"}-${raw.timestamp || index}-${index}`;

  return {
    id,
    deviceId: raw.deviceId || "KitchenOS-Hardware",
    timestamp: timestampStr,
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

    if (deviceIdFilter) {
      const res = await ddb.send(new QueryCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceIdFilter },
        ScanIndexForward: false,
        Limit: 60,
      }));
      rawItems = res.Items || [];
    } else {
      const res = await ddb.send(new ScanCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        Limit: 100,
      }));
      rawItems = res.Items || [];
    }

    const items: ActivityEventItem[] = rawItems.map(normalizeActivityItem);

    // Sort descending by timestamp (newest first)
    items.sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime());

    return { events: items };
  } catch (err: any) {
    console.error("Activity scan error:", err);
    return { events: [], error: err.message || "Failed to scan KitchenOS_Activity table." };
  }
}
