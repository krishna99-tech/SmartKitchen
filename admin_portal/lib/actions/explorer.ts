"use server";

import { ScanCommand, DeleteCommand, PutCommand, GetCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { MOCK_DEVICES, MOCK_INVENTORY, MOCK_ACTIVITY } from "../mock-data";
import { DynamoScanResult } from "../types";
import { revalidatePath } from "next/cache";

export async function scanDynamoTable(tableName: string, limit = 50): Promise<DynamoScanResult> {
  if (!isAwsConfigured) {
    let mockList: any[] = [];
    if (tableName.includes("Devices")) mockList = MOCK_DEVICES;
    else if (tableName.includes("Inventory")) mockList = MOCK_INVENTORY;
    else if (tableName.includes("Activity")) mockList = MOCK_ACTIVITY;
    else mockList = MOCK_DEVICES;

    return {
      items: mockList,
      count: mockList.length,
      scannedCount: mockList.length,
      isMockData: true,
    };
  }

  try {
    const command = new ScanCommand({
      TableName: tableName,
      Limit: limit,
    });
    const res = await ddb.send(command);

    return {
      items: res.Items || [],
      count: res.Count || 0,
      scannedCount: res.ScannedCount || 0,
      lastEvaluatedKey: res.LastEvaluatedKey,
      isMockData: false,
    };
  } catch (err: any) {
    console.warn(`Scan on ${tableName} failed:`, err.message);
    return {
      items: [],
      count: 0,
      scannedCount: 0,
      isMockData: false,
    };
  }
}

export async function saveDynamoItem(tableName: string, itemJson: string) {
  try {
    const parsed = JSON.parse(itemJson);

    if (isAwsConfigured) {
      await ddb.send(new PutCommand({
        TableName: tableName,
        Item: parsed,
      }));
      revalidatePath("/explorer");
      return { success: true };
    }

    // Mock
    return { success: true, message: "Item updated in mock simulation mode." };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function deleteDynamoItem(tableName: string, keyJson: string) {
  try {
    const key = JSON.parse(keyJson);

    if (isAwsConfigured) {
      await ddb.send(new DeleteCommand({
        TableName: tableName,
        Key: key,
      }));
      revalidatePath("/explorer");
      return { success: true };
    }

    return { success: true, message: "Item deleted in mock simulation mode." };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

