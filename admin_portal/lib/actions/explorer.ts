"use server";

import { ScanCommand, DeleteCommand, PutCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured } from "../aws";
import { DynamoScanResult } from "../types";
import { revalidatePath } from "next/cache";

export async function scanDynamoTable(tableName: string, limit = 50): Promise<DynamoScanResult & { error?: string }> {
  if (!isAwsConfigured) {
    return {
      items: [],
      count: 0,
      scannedCount: 0,
      isMockData: false,
      error: "AWS is not configured. Add credentials in admin_portal/.env.local to scan live tables.",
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
    console.error(`DynamoDB scan on ${tableName} failed:`, err);
    return {
      items: [],
      count: 0,
      scannedCount: 0,
      isMockData: false,
      error: err.message,
    };
  }
}

export async function saveDynamoItem(tableName: string, itemJson: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    const parsed = JSON.parse(itemJson);
    await ddb.send(new PutCommand({
      TableName: tableName,
      Item: parsed,
    }));
    revalidatePath("/explorer");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function deleteDynamoItem(tableName: string, keyJson: string) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    const key = JSON.parse(keyJson);
    await ddb.send(new DeleteCommand({
      TableName: tableName,
      Key: key,
    }));
    revalidatePath("/explorer");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}
