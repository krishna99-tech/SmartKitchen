"use server";

import { ScanCommand, QueryCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { MOCK_ACTIVITY } from "../mock-data";
import { ActivityEventItem } from "../types";

export async function getActivityEvents(deviceIdFilter?: string): Promise<{ events: ActivityEventItem[]; isMock: boolean }> {
  if (!isAwsConfigured) {
    const list = deviceIdFilter
      ? MOCK_ACTIVITY.filter(a => a.deviceId === deviceIdFilter)
      : MOCK_ACTIVITY;
    return { events: list, isMock: true };
  }

  try {
    let items: ActivityEventItem[] = [];

    if (deviceIdFilter) {
      const res = await ddb.send(new QueryCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceIdFilter },
        ScanIndexForward: false,
        Limit: 50,
      }));
      items = (res.Items as ActivityEventItem[]) || [];
    } else {
      const res = await ddb.send(new ScanCommand({
        TableName: TABLE_NAMES.ACTIVITY,
        Limit: 60,
      }));
      items = (res.Items as ActivityEventItem[]) || [];
    }

    if (items.length === 0) {
      return { events: MOCK_ACTIVITY, isMock: true };
    }

    return { events: items, isMock: false };
  } catch (err) {
    console.warn("Activity fetch failed, using mock data:", err);
    return { events: MOCK_ACTIVITY, isMock: true };
  }
}

