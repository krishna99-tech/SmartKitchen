"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { MetricCard } from "@/components/MetricCard";
import { Badge } from "@/components/Badge";
import { getDevices } from "@/lib/actions/devices";
import { getInventory } from "@/lib/actions/inventory";
import { getUsers } from "@/lib/actions/users";
import { getActivityEvents } from "@/lib/actions/activity";
import { DeviceItem, InventoryItem, CognitoUserItem, ActivityEventItem } from "@/lib/types";
import { Cpu, Boxes, Users, Activity, AlertTriangle, Scale, ArrowUpRight, CloudOff, RefreshCw } from "lucide-react";
import Link from "next/link";
import { formatDate, formatGrams } from "@/lib/utils";
import { isAwsConfigured } from "@/lib/aws";

export default function DashboardPage() {
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [inventory, setInventory] = useState<InventoryItem[]>([]);
  const [users, setUsers] = useState<CognitoUserItem[]>([]);
  const [events, setEvents] = useState<ActivityEventItem[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function loadData() {
      setLoading(true);
      try {
        const [devRes, invRes, userRes, actRes] = await Promise.all([
          getDevices(),
          getInventory(),
          getUsers(),
          getActivityEvents(),
        ]);
        setDevices(devRes.devices || []);
        setInventory(invRes.items || []);
        setUsers(userRes.users || []);
        setEvents(actRes.events || []);
      } catch (e) {
        console.error("Dashboard data load error:", e);
      } finally {
        setLoading(false);
      }
    }
    loadData();
  }, []);

  const onlineDevices = devices.filter((d) => d.status === "ONLINE").length;
  const lowStockItems = inventory.filter((i) => i.status === "LOW_STOCK" || i.status === "EMPTY");
  const adminUsers = users.filter((u) => u.groups.includes("Admins")).length;
  const totalWeightGrams = inventory.reduce((acc, curr) => acc + (curr.currentWeight || 0), 0);

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Smart Kitchen Intelligence Dashboard"
        subtitle="Live telemetry and system operations across Node A, Node B, and AWS Backend"
      />

      <main className="p-8 space-y-8 flex-1">
        {!isAwsConfigured && (
          <div className="p-4 rounded-2xl bg-amber-500/10 border border-amber-500/20 text-amber-700 dark:text-amber-400 text-xs flex items-center justify-between">
            <div className="flex items-center gap-3">
              <CloudOff className="w-5 h-5 shrink-0" />
              <div>
                <p className="font-bold">AWS Credentials Not Detected in admin_portal/.env.local</p>
                <p className="text-[11px] text-zinc-500 dark:text-zinc-400 mt-0.5">
                  Add AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, and COGNITO_USER_POOL_ID to connect directly to your live DynamoDB tables.
                </p>
              </div>
            </div>
            <Link
              href="/settings"
              className="px-3 py-1.5 rounded-lg bg-amber-500 text-black font-semibold text-xs shrink-0"
            >
              Configure .env.local
            </Link>
          </div>
        )}

        {/* Metric Cards Row */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-5">
          <MetricCard
            title="Hardware Fleet Status"
            value={`${onlineDevices}/${devices.length}`}
            subtext={devices.length > 0 ? "Connected via AWS IoT" : "No devices registered"}
            change={devices.length > 0 ? `${Math.round((onlineDevices / devices.length) * 100)}% Online` : "Awaiting Pairing"}
            isPositive={onlineDevices > 0}
            icon={Cpu}
          />

          <MetricCard
            title="Monitored Food Weight"
            value={formatGrams(totalWeightGrams)}
            subtext="Across 6-channel scale bases"
            change={`${inventory.length} Containers`}
            isPositive={true}
            icon={Scale}
          />

          <MetricCard
            title="Stock Warnings"
            value={lowStockItems.length}
            subtext={lowStockItems.length > 0 ? "Requires kitchen restocking" : "All pantry items nominal"}
            change={lowStockItems.length > 0 ? "Action Required" : "Optimal"}
            isPositive={lowStockItems.length === 0}
            icon={AlertTriangle}
          />

          <MetricCard
            title="Registered Users"
            value={users.length}
            subtext={`${adminUsers} system administrator(s)`}
            change="Cognito Pool"
            isPositive={true}
            icon={Users}
          />
        </div>

        {/* Mid Section: Smart Inventory Containers & Active Fleet */}
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
          {/* Smart Containers Preview */}
          <div className="lg:col-span-2 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 p-6 flex flex-col shadow-sm">
            <div className="flex items-center justify-between mb-5">
              <div>
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">Smart Container Pantry Levels</h3>
                <p className="text-xs text-zinc-500 dark:text-zinc-400">Live telemetry from KitchenOS_Inventory</p>
              </div>
              <Link
                href="/inventory"
                className="text-xs text-emerald-600 dark:text-emerald-400 hover:underline font-semibold flex items-center gap-1"
              >
                View all inventory
                <ArrowUpRight className="w-3.5 h-3.5" />
              </Link>
            </div>

            {loading ? (
              <div className="flex-1 flex flex-col items-center justify-center p-12 text-center text-xs text-zinc-500 space-y-2">
                <RefreshCw className="w-6 h-6 animate-spin text-emerald-500" />
                <p>Loading pantry data from DynamoDB...</p>
              </div>
            ) : inventory.length === 0 ? (
              <div className="flex-1 flex flex-col items-center justify-center p-12 text-center text-xs text-zinc-500 space-y-2">
                <Boxes className="w-8 h-8 text-zinc-400" />
                <p className="font-semibold text-zinc-700 dark:text-zinc-300">No inventory records found</p>
                <p className="text-[11px] max-w-sm">
                  Smart kitchen containers will appear here once provisioned and weighed by the 6-scale load cells.
                </p>
              </div>
            ) : (
              <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4 flex-1">
                {inventory.slice(0, 6).map((item) => {
                  const target = item.targetWeight || 1000;
                  const percentage = Math.min(100, Math.round((item.currentWeight / target) * 100));
                  const isLow = item.status === "LOW_STOCK" || item.status === "EMPTY";

                  return (
                    <div
                      key={`${item.deviceId}-${item.sensorIndex}`}
                      className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 flex flex-col justify-between"
                    >
                      <div>
                        <div className="flex items-center justify-between text-xs mb-1.5">
                          <span className="font-mono text-zinc-500">Slot #{item.sensorIndex + 1}</span>
                          <Badge
                            variant={
                              item.status === "NORMAL"
                                ? "success"
                                : item.status === "LOW_STOCK"
                                ? "warning"
                                : "danger"
                            }
                          >
                            {item.status}
                          </Badge>
                        </div>
                        <h4 className="text-sm font-bold text-zinc-900 dark:text-white truncate">{item.materialName}</h4>
                        <p className="text-xs text-zinc-500 font-mono mt-1">
                          {formatGrams(item.currentWeight)}
                          <span className="text-zinc-400"> / {formatGrams(target)}</span>
                        </p>
                      </div>

                      <div className="mt-4">
                        <div className="w-full bg-zinc-200 dark:bg-zinc-800 h-1.5 rounded-full overflow-hidden">
                          <div
                            className={`h-full rounded-full transition-all ${
                              isLow ? "bg-amber-500" : "bg-emerald-500"
                            }`}
                            style={{ width: `${percentage}%` }}
                          />
                        </div>
                        <div className="flex justify-between items-center text-[10px] text-zinc-500 mt-1.5 font-mono">
                          <span>{percentage}% capacity</span>
                          <span>Min: {item.minThreshold}g</span>
                        </div>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </div>

          {/* Fleet Summary Card */}
          <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 p-6 flex flex-col justify-between shadow-sm">
            <div>
              <div className="flex items-center justify-between mb-4">
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">Fleet Overview</h3>
                <Link
                  href="/devices"
                  className="text-xs text-emerald-600 dark:text-emerald-400 hover:underline font-semibold flex items-center gap-1"
                >
                  Manage fleet
                  <ArrowUpRight className="w-3.5 h-3.5" />
                </Link>
              </div>

              {devices.length === 0 ? (
                <div className="p-8 text-center text-xs text-zinc-500 space-y-1">
                  <Cpu className="w-6 h-6 mx-auto text-zinc-400 mb-2" />
                  <p className="font-semibold text-zinc-700 dark:text-zinc-300">No devices in KitchenOS_Devices</p>
                  <p className="text-[11px]">ESP32 nodes will report here once paired.</p>
                </div>
              ) : (
                <div className="space-y-3">
                  {devices.map((device) => (
                    <div
                      key={device.deviceId}
                      className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 flex items-center justify-between text-xs"
                    >
                      <div className="space-y-1 truncate pr-2">
                        <div className="font-bold text-zinc-900 dark:text-white truncate">
                          {device.deviceName || device.deviceId}
                        </div>
                        <div className="font-mono text-zinc-500 text-[11px] truncate">{device.deviceId}</div>
                      </div>
                      <div className="flex flex-col items-end gap-1 shrink-0">
                        <Badge
                          variant={
                            device.status === "ONLINE"
                              ? "success"
                              : device.status === "PROVISIONING"
                              ? "warning"
                              : "neutral"
                          }
                        >
                          {device.status}
                        </Badge>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Quick HW Info */}
            <div className="mt-6 pt-5 border-t border-zinc-100 dark:border-zinc-800 text-xs text-zinc-500 space-y-1.5 font-mono">
              <div className="flex justify-between">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 16/17 (115.2k)</span>
              </div>
              <div className="flex justify-between">
                <span>PIR Sensor</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 33 (Node B)</span>
              </div>
              <div className="flex justify-between">
                <span>Buzzer Output</span>
                <span className="text-emerald-600 dark:text-emerald-400">Sunrom MLT-8530 (GPIO 12)</span>
              </div>
            </div>
          </div>
        </div>

        {/* Bottom Section: Recent Kitchen Activity */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 p-6 shadow-sm">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="text-base font-bold text-zinc-900 dark:text-white">Live Kitchen Activity Stream</h3>
              <p className="text-xs text-zinc-500 dark:text-zinc-400">PIR motion detections, tare events, and weight changes</p>
            </div>
            <Link
              href="/activity"
              className="text-xs text-emerald-600 dark:text-emerald-400 hover:underline font-semibold flex items-center gap-1"
            >
              View activity log
              <ArrowUpRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          {events.length === 0 ? (
            <div className="p-8 text-center text-xs text-zinc-500 space-y-1">
              <Activity className="w-6 h-6 mx-auto text-zinc-400 mb-2" />
              <p className="font-semibold text-zinc-700 dark:text-zinc-300">No events in KitchenOS_Activity</p>
              <p className="text-[11px]">When someone enters the kitchen or dispenses food, events will stream here.</p>
            </div>
          ) : (
            <div className="space-y-3">
              {events.slice(0, 5).map((evt) => (
                <div
                  key={evt.id}
                  className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 flex items-center justify-between text-xs"
                >
                  <div className="flex items-center gap-3">
                    <div
                      className={`w-2 h-2 rounded-full ${
                        evt.eventType === "alert"
                          ? "bg-rose-500"
                          : evt.eventType === "kitchen_entered"
                          ? "bg-emerald-500"
                          : "bg-blue-500"
                      }`}
                    />
                    <div>
                      <span className="font-bold text-zinc-900 dark:text-white capitalize mr-2">
                        {evt.eventType.replace("_", " ")}
                      </span>
                      <span className="text-zinc-600 dark:text-zinc-400">{evt.details}</span>
                    </div>
                  </div>
                  <div className="text-zinc-400 font-mono text-[11px] shrink-0">
                    {formatDate(evt.timestamp)}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </main>
    </div>
  );
}
