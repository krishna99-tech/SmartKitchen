"use server";

import { getDevices } from "./devices";
import { getInventory } from "./inventory";
import { getUsers } from "./users";
import { getActivityEvents } from "./activity";
import { isAwsConfigured } from "../aws";

export interface SystemStats {
  totalDevices: number;
  onlineDevices: number;
  offlineDevices: number;
  totalUsers: number;
  adminUsers: number;
  totalContainers: number;
  lowStockContainers: number;
  totalEvents: number;
  awsConfigured: boolean;
}

export async function getSystemStats(): Promise<SystemStats> {
  if (!isAwsConfigured) {
    return {
      totalDevices: 0,
      onlineDevices: 0,
      offlineDevices: 0,
      totalUsers: 0,
      adminUsers: 0,
      totalContainers: 0,
      lowStockContainers: 0,
      totalEvents: 0,
      awsConfigured: false,
    };
  }

  try {
    const [devRes, invRes, userRes, actRes] = await Promise.allSettled([
      getDevices(),
      getInventory(),
      getUsers(),
      getActivityEvents(),
    ]);

    const devices = devRes.status === "fulfilled" ? devRes.value.devices || [] : [];
    const inventory = invRes.status === "fulfilled" ? invRes.value.items || [] : [];
    const users = userRes.status === "fulfilled" ? userRes.value.users || [] : [];
    const events = actRes.status === "fulfilled" ? actRes.value.events || [] : [];

    const onlineDevices = devices.filter((d) => d.status === "ONLINE").length;
    const offlineDevices = Math.max(0, devices.length - onlineDevices);
    const adminUsers = users.filter((u) => (u.groups || []).includes("Admins")).length;
    const lowStockContainers = inventory.filter((i) => i.status === "LOW_STOCK" || i.status === "EMPTY").length;

    return {
      totalDevices: devices.length,
      onlineDevices,
      offlineDevices,
      totalUsers: users.length,
      adminUsers,
      totalContainers: inventory.length,
      lowStockContainers,
      totalEvents: events.length,
      awsConfigured: true,
    };
  } catch (err) {
    console.error("Failed to aggregate system stats:", err);
    return {
      totalDevices: 0,
      onlineDevices: 0,
      offlineDevices: 0,
      totalUsers: 0,
      adminUsers: 0,
      totalContainers: 0,
      lowStockContainers: 0,
      totalEvents: 0,
      awsConfigured: true,
    };
  }
}

