import { Header } from "@/components/Header";
import { MetricCard } from "@/components/MetricCard";
import { Badge } from "@/components/Badge";
import { getDevices } from "@/lib/actions/devices";
import { getInventory } from "@/lib/actions/inventory";
import { getUsers } from "@/lib/actions/users";
import { getActivityEvents } from "@/lib/actions/activity";
import { Cpu, Boxes, Users, Activity, AlertTriangle, CheckCircle2, Scale, ArrowUpRight } from "lucide-react";
import Link from "next/link";
import { formatDate, formatGrams } from "@/lib/utils";

export default async function DashboardPage() {
  const [{ devices }, { items: inventory }, { users }, { events }] = await Promise.all([
    getDevices(),
    getInventory(),
    getUsers(),
    getActivityEvents(),
  ]);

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
        {/* Metric Cards Row */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-5">
          <MetricCard
            title="Hardware Fleet Status"
            value={`${onlineDevices}/${devices.length}`}
            subtext="Devices connected via MQTT"
            change={`${Math.round((onlineDevices / (devices.length || 1)) * 100)}% Online`}
            isPositive={true}
            icon={Cpu}
          />

          <MetricCard
            title="Monitored Food Weight"
            value={formatGrams(totalWeightGrams)}
            subtext="Across all 6-channel scale bases"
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
          {/* 6-Scale Smart Containers Preview */}
          <div className="lg:col-span-2 rounded-2xl bg-zinc-900/40 border border-zinc-800 p-6 flex flex-col">
            <div className="flex items-center justify-between mb-5">
              <div>
                <h3 className="text-base font-semibold text-white">Smart Container Pantry Levels</h3>
                <p className="text-xs text-zinc-400">Live weight telemetry from HX711 dual-node cluster</p>
              </div>
              <Link
                href="/inventory"
                className="text-xs text-emerald-400 hover:text-emerald-300 font-medium flex items-center gap-1 transition"
              >
                View all inventory
                <ArrowUpRight className="w-3.5 h-3.5" />
              </Link>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4 flex-1">
              {inventory.slice(0, 6).map((item) => {
                const target = item.targetWeight || 1000;
                const percentage = Math.min(100, Math.round((item.currentWeight / target) * 100));
                const isLow = item.status === "LOW_STOCK" || item.status === "EMPTY";

                return (
                  <div
                    key={`${item.deviceId}-${item.sensorIndex}`}
                    className="p-4 rounded-xl bg-zinc-950 border border-zinc-800/80 flex flex-col justify-between hover:border-zinc-700 transition"
                  >
                    <div>
                      <div className="flex items-center justify-between text-xs mb-1.5">
                        <span className="font-mono text-zinc-400">Slot #{item.sensorIndex + 1}</span>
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
                      <h4 className="text-sm font-bold text-white truncate">{item.materialName}</h4>
                      <p className="text-xs text-zinc-400 font-mono mt-1">
                        {formatGrams(item.currentWeight)}
                        <span className="text-zinc-600"> / {formatGrams(target)}</span>
                      </p>
                    </div>

                    <div className="mt-4">
                      <div className="w-full bg-zinc-800 h-1.5 rounded-full overflow-hidden">
                        <div
                          className={`h-full rounded-full transition-all ${
                            isLow ? "bg-amber-400" : "bg-emerald-400"
                          }`}
                          style={{ width: `${percentage}%` }}
                        />
                      </div>
                      <div className="flex justify-between items-center text-[10px] text-zinc-400 mt-1.5 font-mono">
                        <span>{percentage}% capacity</span>
                        <span>Min: {item.minThreshold}g</span>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Quick Hardware Actions & Fleet Summary */}
          <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 p-6 flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between mb-4">
                <h3 className="text-base font-semibold text-white">Fleet Overview</h3>
                <Link
                  href="/devices"
                  className="text-xs text-emerald-400 hover:text-emerald-300 font-medium flex items-center gap-1"
                >
                  Manage fleet
                  <ArrowUpRight className="w-3.5 h-3.5" />
                </Link>
              </div>

              <div className="space-y-3">
                {devices.map((device) => (
                  <div
                    key={device.deviceId}
                    className="p-3.5 rounded-xl bg-zinc-950 border border-zinc-800/80 flex items-center justify-between text-xs"
                  >
                    <div className="space-y-1 truncate pr-2">
                      <div className="font-semibold text-white truncate">{device.deviceName || device.deviceId}</div>
                      <div className="font-mono text-zinc-400 text-[11px] truncate">{device.deviceId}</div>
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
                      <span className="text-[10px] text-zinc-400 font-mono">
                        {device.batteryPercent ? `${device.batteryPercent}% bat` : "AC Mains"}
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Quick HW Info */}
            <div className="mt-6 pt-5 border-t border-zinc-800 text-xs text-zinc-400 space-y-1.5">
              <div className="flex justify-between">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-200 font-mono">GPIO 16/17 (115.2k)</span>
              </div>
              <div className="flex justify-between">
                <span>PIR Presence Sensor</span>
                <span className="text-zinc-200 font-mono">GPIO 33 (Node B)</span>
              </div>
              <div className="flex justify-between">
                <span>Active Buzzer</span>
                <span className="text-emerald-400 font-mono">Sunrom MLT-8530 (GPIO 12)</span>
              </div>
            </div>
          </div>
        </div>

        {/* Bottom Section: Recent Kitchen Activity */}
        <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 p-6">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="text-base font-semibold text-white">Live Kitchen Activity Stream</h3>
              <p className="text-xs text-zinc-400">PIR motion detections, tare events, and weight changes</p>
            </div>
            <Link
              href="/activity"
              className="text-xs text-emerald-400 hover:text-emerald-300 font-medium flex items-center gap-1"
            >
              View activity log
              <ArrowUpRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="space-y-3">
            {events.slice(0, 5).map((evt) => (
              <div
                key={evt.id}
                className="p-3.5 rounded-xl bg-zinc-950 border border-zinc-800/80 flex items-center justify-between text-xs hover:border-zinc-700 transition"
              >
                <div className="flex items-center gap-3">
                  <div
                    className={`w-2 h-2 rounded-full ${
                      evt.eventType === "alert"
                        ? "bg-rose-400"
                        : evt.eventType === "kitchen_entered"
                        ? "bg-emerald-400"
                        : evt.eventType === "weight_change"
                        ? "bg-blue-400"
                        : "bg-zinc-500"
                    }`}
                  />
                  <div>
                    <span className="font-semibold text-white capitalize mr-2">
                      {evt.eventType.replace("_", " ")}
                    </span>
                    <span className="text-zinc-400">{evt.details}</span>
                  </div>
                </div>
                <div className="text-zinc-500 font-mono text-[11px] shrink-0">
                  {formatDate(evt.timestamp)}
                </div>
              </div>
            ))}
          </div>
        </div>
      </main>
    </div>
  );
}
