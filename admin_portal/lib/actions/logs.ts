"use server";

import { ScanCommand, QueryCommand, DeleteCommand, PutCommand, BatchWriteCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, isAwsConfigured, TABLE_NAMES } from "../aws";
import { ConsoleLogItem } from "../types";
import { revalidatePath } from "next/cache";

function normalizeLogItem(raw: any, index: number): ConsoleLogItem {
  let rawTimestamp = Date.now();
  let timestampStr = new Date().toISOString();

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
        rawTimestamp = isNaN(parsed.getTime()) ? Date.now() : parsed.getTime();
      }
    }
  }

  const rawLevel = String(raw.level || raw.logLevel || raw.type || "INFO").toUpperCase();
  let level: "INFO" | "WARN" | "ERROR" | "DEBUG" = "INFO";
  if (rawLevel.includes("ERR") || rawLevel.includes("FAIL")) level = "ERROR";
  else if (rawLevel.includes("WARN")) level = "WARN";
  else if (rawLevel.includes("DEBUG") || rawLevel.includes("TRACE")) level = "DEBUG";

  const deviceId = raw.deviceId || raw.device || raw.source || "KitchenOS-System";
  const id = raw.id || `${deviceId}-${rawTimestamp}-${index}`;

  return {
    id,
    deviceId,
    timestamp: timestampStr,
    rawTimestamp,
    level,
    source: raw.source || "hardware",
    message: raw.message || raw.log || raw.details || raw.description || "Console event",
    details: typeof raw.details === "object" ? raw.details : undefined,
    ttl: raw.ttl ? Number(raw.ttl) : undefined,
  };
}

export async function getConsoleLogs(options?: {
  deviceIdFilter?: string;
  levelFilter?: string;
  limit?: number;
}): Promise<{ logs: ConsoleLogItem[]; totalCount: number; error?: string }> {
  if (!isAwsConfigured) {
    return {
      logs: [],
      totalCount: 0,
      error: "AWS credentials not configured. Please check admin_portal/.env.local.",
    };
  }

  const { deviceIdFilter = "ALL", levelFilter = "ALL", limit = 200 } = options || {};

  try {
    let rawItems: any[] = [];

    if (deviceIdFilter && deviceIdFilter !== "ALL") {
      const queryRes = await ddb.send(
        new QueryCommand({
          TableName: TABLE_NAMES.LOGS,
          KeyConditionExpression: "deviceId = :d",
          ExpressionAttributeValues: { ":d": deviceIdFilter },
          ScanIndexForward: false, // Newest logs first
          Limit: limit,
        })
      );
      rawItems = queryRes.Items || [];
    } else {
      // Query fleet devices in parallel
      try {
        const devScan = await ddb.send(
          new ScanCommand({
            TableName: TABLE_NAMES.DEVICES,
            ProjectionExpression: "deviceId",
            Limit: 25,
          })
        );
        const deviceIds = (devScan.Items || []).map((d) => d.deviceId).filter(Boolean);

        if (deviceIds.length > 0) {
          const queries = deviceIds.map((dId) =>
            ddb
              .send(
                new QueryCommand({
                  TableName: TABLE_NAMES.LOGS,
                  KeyConditionExpression: "deviceId = :d",
                  ExpressionAttributeValues: { ":d": dId },
                  ScanIndexForward: false,
                  Limit: 50,
                })
              )
              .then((r) => r.Items || [])
              .catch(() => [])
          );

          const results = await Promise.all(queries);
          rawItems = results.flat();
        }
      } catch (devErr) {
        console.warn("Could not query devices for log scan:", devErr);
      }

      // If no device-partitioned items found or fallback needed, scan the logs table
      if (rawItems.length === 0) {
        try {
          const scanRes = await ddb.send(
            new ScanCommand({
              TableName: TABLE_NAMES.LOGS,
              Limit: limit,
            })
          );
          rawItems = scanRes.Items || [];
        } catch (tableErr: any) {
          // If table does not exist in AWS yet, return clean message instead of crash
          if (tableErr.name === "ResourceNotFoundException") {
            return {
              logs: [],
              totalCount: 0,
              error: `Table '${TABLE_NAMES.LOGS}' not yet deployed in AWS. Deploy with 'sam deploy' to initialize.`,
            };
          }
          throw tableErr;
        }
      }
    }

    let normalized = rawItems.map(normalizeLogItem);

    // Filter by level
    if (levelFilter && levelFilter !== "ALL") {
      normalized = normalized.filter((item) => item.level === levelFilter);
    }

    // Sort newest first
    normalized.sort((a, b) => b.rawTimestamp - a.rawTimestamp);

    return {
      logs: normalized.slice(0, limit),
      totalCount: normalized.length,
    };
  } catch (err: any) {
    console.error("getConsoleLogs error:", err);
    return {
      logs: [],
      totalCount: 0,
      error: err.message || "Failed to load console logs from DynamoDB.",
    };
  }
}

export async function deleteConsoleLogItem(
  deviceId: string,
  timestamp: number
): Promise<{ success: boolean; error?: string }> {
  if (!isAwsConfigured) return { success: false, error: "AWS credentials not configured." };

  try {
    await ddb.send(
      new DeleteCommand({
        TableName: TABLE_NAMES.LOGS,
        Key: {
          deviceId,
          timestamp,
        },
      })
    );
    revalidatePath("/logs");
    return { success: true };
  } catch (err: any) {
    console.error("deleteConsoleLogItem error:", err);
    return { success: false, error: err.message || "Failed to delete log entry." };
  }
}

export async function clearAllLogsForDevice(
  deviceId: string
): Promise<{ success: boolean; count: number; error?: string }> {
  if (!isAwsConfigured) return { success: false, count: 0, error: "AWS credentials not configured." };

  try {
    const queryRes = await ddb.send(
      new QueryCommand({
        TableName: TABLE_NAMES.LOGS,
        KeyConditionExpression: "deviceId = :d",
        ExpressionAttributeValues: { ":d": deviceId },
        ProjectionExpression: "deviceId, #ts",
        ExpressionAttributeNames: { "#ts": "timestamp" },
        Limit: 100,
      })
    );

    const items = queryRes.Items || [];
    if (items.length === 0) return { success: true, count: 0 };

    for (const item of items) {
      await ddb.send(
        new DeleteCommand({
          TableName: TABLE_NAMES.LOGS,
          Key: {
            deviceId: item.deviceId,
            timestamp: item.timestamp,
          },
        })
      );
    }

    revalidatePath("/logs");
    return { success: true, count: items.length };
  } catch (err: any) {
    console.error("clearAllLogsForDevice error:", err);
    return { success: false, count: 0, error: err.message || "Failed to clear logs." };
  }
}

