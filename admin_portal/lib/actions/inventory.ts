"use server";

import { ScanCommand, UpdateCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { InventoryItem } from "../types";
import { revalidatePath } from "next/cache";

function normalizeInventory(raw: any, index: number): InventoryItem {
  const currentWeight = Number(raw.currentWeight ?? 0);
  const targetWeight = Number(raw.targetWeight ?? raw.capacity ?? 1000);
  const minThreshold = Number(raw.minThreshold ?? Math.round(targetWeight * 0.15));
  const materialName = raw.materialName || raw.material || `Container #${index + 1}`;
  
  let status: "NORMAL" | "LOW_STOCK" | "EMPTY" | "OVERLOAD" = "NORMAL";
  if (raw.status) {
    status = raw.status;
  } else if (currentWeight <= 0) {
    status = "EMPTY";
  } else if (currentWeight <= minThreshold) {
    status = "LOW_STOCK";
  }

  let lastUpdatedStr = new Date().toISOString();
  if (raw.lastUpdated) {
    lastUpdatedStr = String(raw.lastUpdated);
  } else if (raw.lastEventAt) {
    lastUpdatedStr = new Date(raw.lastEventAt).toISOString();
  }

  return {
    deviceId: raw.deviceId || "KitchenOS-Hardware",
    sensorIndex: raw.sensorIndex ?? index,
    materialName,
    currentWeight,
    targetWeight,
    minThreshold,
    unit: raw.unit || "g",
    isTared: Boolean(raw.isTared ?? true),
    lastUpdated: lastUpdatedStr,
    status,
    category: raw.category || "Pantry Spices",
    consumedToday: typeof raw.consumedToday === "number" ? raw.consumedToday : 0,
    consumedYesterday: typeof raw.consumedYesterday === "number" ? raw.consumedYesterday : 0,
    consumedThisWeek: typeof raw.consumedThisWeek === "number" ? raw.consumedThisWeek : 0,
    weeklyLimit: typeof raw.weeklyLimit === "number" ? raw.weeklyLimit : 200,
    weeklyPercent: typeof raw.weeklyPercent === "number" ? raw.weeklyPercent : 0,
    dailyHistory: typeof raw.dailyHistory === "object" && raw.dailyHistory !== null ? raw.dailyHistory : {},
    lastConsumedAmount: typeof raw.lastConsumedAmount === "number" ? raw.lastConsumedAmount : undefined,
    lastConsumedAt: raw.lastConsumedAt,
  };
}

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
    let rawItems = res.Items || [];

    if (deviceIdFilter) {
      rawItems = rawItems.filter(i => i.deviceId === deviceIdFilter);
    }
    const items = rawItems.map(normalizeInventory);
    return { items };
  } catch (err: any) {
    console.error("DynamoDB inventory scan error:", err);
    return { items: [], error: err.message || "Failed to scan KitchenOS_Inventory table." };
  }
}

export async function updateContainerDetails(
  deviceId: string,
  materialOrIndex: string | number,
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
      names["#tw"] = "capacity";
      values[":tw"] = data.targetWeight;
    }
    if (data.minThreshold !== undefined) {
      expressions.push("#mt = :mt");
      names["#mt"] = "weeklyLimit";
      values[":mt"] = data.minThreshold;
    }
    if (data.category !== undefined) {
      expressions.push("#cat = :cat");
      names["#cat"] = "category";
      values[":cat"] = data.category;
    }

    expressions.push("#lu = :lu");
    names["#lu"] = "lastEventAt";
    values[":lu"] = Date.now();

    const rangeKey = typeof materialOrIndex === "string" ? materialOrIndex : String(materialOrIndex);

    await ddb.send(new UpdateCommand({
      TableName: TABLE_NAMES.INVENTORY,
      Key: { deviceId, material: rangeKey },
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
