"use server";

import { ScanCommand, UpdateCommand, PutCommand, DeleteCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { MOCK_INVENTORY } from "../mock-data";
import { InventoryItem } from "../types";
import { revalidatePath } from "next/cache";

let inMemoryInventory = [...MOCK_INVENTORY];

export async function getInventory(deviceIdFilter?: string): Promise<{ items: InventoryItem[]; isMock: boolean }> {
  if (!isAwsConfigured) {
    const filtered = deviceIdFilter
      ? inMemoryInventory.filter(i => i.deviceId === deviceIdFilter)
      : inMemoryInventory;
    return { items: filtered, isMock: true };
  }

  try {
    const res = await ddb.send(new ScanCommand({
      TableName: TABLE_NAMES.INVENTORY,
    }));
    let items = (res.Items as InventoryItem[]) || [];
    if (items.length === 0) items = inMemoryInventory;

    if (deviceIdFilter) {
      items = items.filter(i => i.deviceId === deviceIdFilter);
    }
    return { items, isMock: res.Items?.length === 0 };
  } catch (err) {
    console.warn("DynamoDB inventory scan failed, falling back to mock:", err);
    return { items: inMemoryInventory, isMock: true };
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
  if (isAwsConfigured) {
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

  inMemoryInventory = inMemoryInventory.map(item => {
    if (item.deviceId === deviceId && item.sensorIndex === sensorIndex) {
      return {
        ...item,
        ...data,
        lastUpdated: new Date().toISOString(),
      };
    }
    return item;
  });

  revalidatePath("/inventory");
  return { success: true };
}

