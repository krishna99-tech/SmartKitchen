"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { Cpu, Users, Boxes, Activity } from "lucide-react";
import { getSystemStats, SystemStats } from "@/lib/actions/stats";

interface StatsRibbonProps {
  initialStats?: SystemStats;
  compact?: boolean;
}

export function SystemStatsRibbon({ initialStats, compact = false }: StatsRibbonProps) {
  const [stats, setStats] = useState<SystemStats | null>(initialStats || null);
  const [loading, setLoading] = useState(!initialStats);

  useEffect(() => {
    if (initialStats) {
      setStats(initialStats);
      setLoading(false);
    } else {
      loadStats();
    }
  }, [initialStats]);

  async function loadStats() {
    setLoading(true);
    try {
      const data = await getSystemStats();
      setStats(data);
    } catch (e) {
      console.error("Failed to load stats:", e);
    } finally {
      setLoading(false);
    }
  }

  const cards = [
    {
      title: "Hardware Fleet",
      value: stats ? `${stats.totalDevices} Devices` : null,
      pills: stats
        ? [
            { label: `${stats.onlineDevices} Online`, active: stats.onlineDevices > 0 },
            { label: `${stats.offlineDevices} Offline`, active: false },
          ]
        : [],
      href: "/devices",
      icon: Cpu,
    },
    {
      title: "Cognito Users",
      value: stats ? `${stats.totalUsers} Registered` : null,
      pills: stats
        ? [
            { label: `${stats.adminUsers} Admins`, active: true },
            { label: "AWS Pool", active: false },
          ]
        : [],
      href: "/users",
      icon: Users,
    },
    {
      title: "Smart Inventory",
      value: stats ? `${stats.totalContainers} Containers` : null,
      pills: stats
        ? [
            { label: `${stats.lowStockContainers} Low/Empty`, active: stats.lowStockContainers > 0, warning: stats.lowStockContainers > 0 },
            { label: "HX711 Scales", active: false },
          ]
        : [],
      href: "/inventory",
      icon: Boxes,
    },
    {
      title: "IoT Activity Stream",
      value: stats ? `${stats.totalEvents} Telemetry Logs` : null,
      pills: stats
        ? [
            { label: "PIR Armed", active: true },
            { label: "Node A + B", active: false },
          ]
        : [],
      href: "/activity",
      icon: Activity,
    },
  ];

  return (
    <div className="w-full">
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-2.5 sm:gap-4">
        {cards.map((c) => {
          const Icon = c.icon;
          return (
            <Link
              key={c.title}
              href={c.href}
              className="group p-3 sm:p-4 rounded-xl sm:rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 hover:border-zinc-400 dark:hover:border-zinc-600 transition-all shadow-sm flex flex-col justify-between"
            >
              <div className="flex items-center justify-between gap-2">
                <span className="text-[11px] sm:text-xs font-semibold text-zinc-500 dark:text-zinc-400 truncate">
                  {c.title}
                </span>
                <div className="w-6 h-6 sm:w-7 sm:h-7 rounded-lg bg-zinc-100 dark:bg-zinc-800 flex items-center justify-center text-zinc-700 dark:text-zinc-300 group-hover:scale-105 transition shrink-0">
                  <Icon className="w-3.5 h-3.5" />
                </div>
              </div>

              <div className="mt-2 sm:mt-3">
                <div className="text-sm sm:text-lg font-extrabold text-zinc-900 dark:text-white tracking-tight flex items-center gap-1.5">
                  {loading || !stats ? (
                    <span className="inline-block w-20 h-5 bg-zinc-200 dark:bg-zinc-800 animate-pulse rounded" />
                  ) : (
                    c.value
                  )}
                </div>

                <div className="flex items-center gap-1.5 flex-wrap mt-2 min-h-[22px]">
                  {loading || !stats ? (
                    <div className="flex items-center gap-1.5">
                      <span className="w-12 h-4 bg-zinc-100 dark:bg-zinc-800/80 animate-pulse rounded" />
                      <span className="w-12 h-4 bg-zinc-100 dark:bg-zinc-800/80 animate-pulse rounded" />
                    </div>
                  ) : (
                    c.pills.map((p, idx) => (
                      <span
                        key={idx}
                        className={`inline-flex items-center gap-1 px-1.5 sm:px-2 py-0.5 rounded text-[10px] font-mono font-medium ${
                          p.warning
                            ? "bg-amber-500/10 text-amber-600 dark:text-amber-400 border border-amber-500/20"
                            : p.active
                            ? "bg-zinc-900 text-white dark:bg-zinc-100 dark:text-black"
                            : "bg-zinc-100 dark:bg-zinc-800/80 text-zinc-600 dark:text-zinc-400 border border-zinc-200 dark:border-zinc-800"
                        }`}
                      >
                        {p.active && !p.warning && (
                          <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse" />
                        )}
                        {p.label}
                      </span>
                    ))
                  )}
                </div>
              </div>
            </Link>
          );
        })}
      </div>
    </div>
  );
}
