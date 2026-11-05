"use server";

import { ScanCommand, QueryCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { ActivityEventItem } from "../types";

export async function getActivityEvents(deviceIdFilter?: string): Promise<{ events: ActivityEventItem[]; error?: string }> {
  if (!isAwsConfigured) {
    return { 
      events: [], 
      error: "AWS credentials not configured. Please add AWS_ACCESS_KEY_ID to admin_portal/.env.local." 
    };
  }

  try {
    let items: ActivityEventItem[] = [];

    if (deviceIdFilter) {
      const res = await ddb.send(new QueryCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceIdFilter },
        ScanIndexForward: false,
        Limit: 60,
      }));
      items = (res.Items as ActivityEventItem[]) || [];
    } else {
      const res = await ddb.send(new ScanCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        Limit: 80,
      }));
      items = (res.Items as ActivityEventItem[]) || [];
    }

    return { events: items };
  } catch (err: any) {
    console.error("Activity scan error:", err);
    return { events: [], error: err.message || "Failed to scan KitchenOS_Activity table." };
  }
}
