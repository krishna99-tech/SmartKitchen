"use server";

import { ScanCommand, UpdateCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { InventoryItem } from "../types";
import { revalidatePath } from "next/cache";

export async function getInventory(deviceIdFilter?: string): Promise<{ items: InventoryItem[]; error?: string }> {
  if (!isAwsConfigured) {
    return { 
      items: [], 
      error: "AWS credentials not configured. Please add AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, and AWS_REGION to admin_portal/.env.local." 
    };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.INVENTORY,
    }));
    let items = (res.Items as InventoryItem[]) || [];

    if (deviceIdFilter) {
      items = items.filter(i => i.deviceId === deviceIdFilter);
    }
    return { items };
  } catch (err: any) {
    console.error("DynamoDB inventory scan error:", err);
    return { items: [], error: err.message || "Failed to scan KitchenOS_Inventory table." };
  }
}

export async function updateContainerDetails(
  deviceId: string,
  sensorIndex: number,
  data: {
    materialName?: string;
    targetWeight?: number;
    minThreshold?: number;
    category?: string;
  }
) {
  if (!isAwsConfigured) {
    return { success: false, error: "AWS credentials not configured." };
  }

  try {
    const expressions: string[] = [];
    const names: Record<string, string> = {};
    const values: Record<string, any> = {};

    if (data.materialName !== undefined) {
      expressions.push("#mat = :mat");
      names["#mat"] = "materialName";
      values[":mat"] = data.materialName;
    }
    if (data.targetWeight !== undefined) {
      expressions.push("#tw = :tw");
      names["#tw"] = "targetWeight";
      values[":tw"] = data.targetWeight;
    }
    if (data.minThreshold !== undefined) {
      expressions.push("#mt = :mt");
      names["#mt"] = "minThreshold";
      values[":mt"] = data.minThreshold;
    }
    if (data.category !== undefined) {
      expressions.push("#cat = :cat");
      names["#cat"] = "category";
      values[":cat"] = data.category;
    }

    expressions.push("#lu = :lu");
    names["#lu"] = "lastUpdated";
    values[":lu"] = new Date().toISOString();

    await ddb.send(new UpdateCommand({
      TableName: TABLE_NAMES.INVENTORY,
      Key: { deviceId, sensorIndex },
      UpdateExpression: "SET " + expressions.join(", "),
      ExpressionAttributeNames: names,
      ExpressionAttributeValues: values,
    }));

    revalidatePath("/inventory");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}
