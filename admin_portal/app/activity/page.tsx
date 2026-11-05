"use client";

import { useState, useEffect, useMemo } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { 
  getActivityEvents, 
  deleteActivityEvent, 
  deleteMultipleActivityEvents 
} from "@/lib/actions/activity";
import { getDevices } from "@/lib/actions/devices";
import { ActivityEventItem, DeviceItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { ConfirmModal, ConfirmModalDetailItem } from "@/components/ConfirmModal";
import { 
  Activity, 
  Search, 
  Filter, 
  LogIn, 
  LogOut, 
  Scale, 
  RotateCcw, 
  AlertTriangle,
  Radio,
  PlusCircle,
  RefreshCw,
  Layers,
  ArrowDownRight,
  ArrowUpRight,
  Package,
  Cpu,
  Trash2,
  X,
  SlidersHorizontal
} from "lucide-react";

export default function ActivityPage() {
  const [events, setEvents] = useState<ActivityEventItem[]>([]);
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [selectedDevice, setSelectedDevice] = useState<string>("ALL");
  const [selectedMaterial, setSelectedMaterial] = useState<string>("ALL");
  const [filterType, setFilterType] = useState<string>("ALL");
  const [viewMode, setViewMode] = useState<"timeline" | "grouped">("timeline");
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);
  const [notice, setNotice] = useState<string | null>(null);
  const [errorNotice, setErrorNotice] = useState<string | null>(null);

  // Custom Confirmation Card Modal State
  const [confirmModal, setConfirmModal] = useState<{
    isOpen: boolean;
    title: string;
    description: React.ReactNode;
    confirmText: string;
    variant: "danger" | "warning" | "info";
    details: ConfirmModalDetailItem[];
    onConfirm: () => Promise<void>;
  } | null>(null);
  const [actionProcessing, setActionProcessing] = useState(false);

  useEffect(() => {
    loadData();
  }, []);

  async function loadData() {
    setLoading(true);
    try {
      const [actRes, devRes] = await Promise.all([
        getActivityEvents(),
        getDevices(),
      ]);
      setEvents(actRes.events || []);
      setDevices(devRes.devices || []);
    } catch (e) {
      console.error("Failed to load activity and devices:", e);
    } finally {
      setLoading(false);
    }
  }

  // Derive distinct devices list from both fleet records and logged telemetry
  const deviceList = useMemo(() => {
    const map = new Map<string, { id: string; eventCount: number; name?: string }>();

    // Seed with all known fleet devices from KitchenOS_Devices
    devices.forEach((d) => {
      map.set(d.deviceId, { id: d.deviceId, eventCount: 0, name: d.deviceName });
    });

    // Populate event counts from events
    events.forEach((e) => {
      const devId = e.deviceId || "Unknown";
      if (!map.has(devId)) {
        map.set(devId, { id: devId, eventCount: 0 });
      }
      map.get(devId)!.eventCount += 1;
    });

    return Array.from(map.values()).sort((a, b) => b.eventCount - a.eventCount);
  }, [devices, events]);

  // Combine configured materials from KitchenOS_Devices with any materials recorded in KitchenOS_Activity
  const deviceMaterialsMap = useMemo(() => {
    const map = new Map<string, string[]>();

    devices.forEach((d) => {
      const mats = (d.labels || []).map((l) => l.name.trim()).filter(Boolean);
      map.set(d.deviceId, mats);
    });

    events.forEach((e) => {
      const devId = e.deviceId || "Unknown";
      const mat = (e.materialName || (e as any).material || "").trim();
      if (devId && mat) {
        if (!map.has(devId)) map.set(devId, []);
        const list = map.get(devId)!;
        if (!list.includes(mat)) list.push(mat);
      }
    });

    return map;
  }, [devices, events]);

  // Dynamically compute the materials that belong to the currently selected device
  const displayMaterials = useMemo(() => {
    if (selectedDevice !== "ALL") {
      const list = deviceMaterialsMap.get(selectedDevice) || [];
      return Array.from(new Set(list)).sort((a, b) => a.localeCompare(b, undefined, { sensitivity: "base" }));
    }

    // All Devices: collect all unique materials across all devices
    const allMats = new Set<string>();
    deviceMaterialsMap.forEach((mats) => {
      mats.forEach((m) => allMats.add(m));
    });
    events.forEach((e) => {
      const mat = (e.materialName || (e as any).material || "").trim();
      if (mat) allMats.add(mat);
    });
    return Array.from(allMats).sort((a, b) => a.localeCompare(b, undefined, { sensitivity: "base" }));
  }, [selectedDevice, deviceMaterialsMap, events]);

  // Events scoped strictly to the selected device
  const scopedEvents = useMemo(() => {
    if (selectedDevice === "ALL") return events;
    return events.filter((e) => e.deviceId === selectedDevice);
  }, [events, selectedDevice]);

  // Material stats seeded with all materials configured for the active device
  const materialStats = useMemo(() => {
    const stats: Record<string, { count: number; totalConsumed: number; totalRefilled: number }> = {};
    
    // Seed with all materials configured for this device so (0) shows if no logs yet
    displayMaterials.forEach((m) => {
      stats[m] = { count: 0, totalConsumed: 0, totalRefilled: 0 };
    });

    scopedEvents.forEach((e) => {
      const mat = (e.materialName || (e as any).material || "").trim();
      if (!mat) return;
      
      if (!stats[mat]) {
        stats[mat] = { count: 0, totalConsumed: 0, totalRefilled: 0 };
      }
      stats[mat].count += 1;

      const rawType = String(e.eventType || (e as any).type || "").toLowerCase();
      const amount = Number(e.weightDelta ?? (e as any).amount ?? 0) || 0;
      if (rawType.includes("consum")) {
        stats[mat].totalConsumed += Math.abs(amount);
      } else if (rawType.includes("refill") || rawType.includes("add")) {
        stats[mat].totalRefilled += Math.abs(amount);
      }
    });

    return stats;
  }, [displayMaterials, scopedEvents]);

  // Overall metrics based on device-scoped events
  const totalConsumptionEvents = scopedEvents.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("consum");
  }).length;

  const totalRefillEvents = scopedEvents.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("refill") || t.includes("add");
  }).length;

  const totalTareEvents = scopedEvents.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("tare") || t.includes("zero");
  }).length;

  // Fully filtered event list based on Device + Material + Type + Search
  const filteredEvents = useMemo(() => {
    return scopedEvents.filter((e) => {
      const q = search.toLowerCase();
      const eventType = String(e.eventType || (e as any).type || "").toLowerCase();
      const details = String(e.details || (e as any).description || (e as any).title || "").toLowerCase();
      const material = String(e.materialName || (e as any).material || "").toLowerCase();
      const device = String(e.deviceId || "").toLowerCase();

      // Search query filter
      const matchesSearch =
        !q ||
        device.includes(q) ||
        details.includes(q) ||
        material.includes(q) ||
        eventType.includes(q);

      // Material filter
      const matchesMaterial =
        selectedMaterial === "ALL"
          ? true
          : selectedMaterial === "SYSTEM"
          ? !material
          : material === selectedMaterial.toLowerCase();

      // Event type filter
      let matchesType = true;
      if (filterType !== "ALL") {
        const ft = filterType.toLowerCase();
        if (ft === "consumption") matchesType = eventType.includes("consum");
        else if (ft === "refill") matchesType = eventType.includes("refill") || eventType.includes("add");
        else if (ft === "tare") matchesType = eventType.includes("tare") || eventType.includes("zero");
        else if (ft === "presence") matchesType = eventType.includes("enter") || eventType.includes("vacat") || eventType.includes("motion");
        else if (ft === "alert") matchesType = eventType.includes("alert");
        else matchesType = eventType === ft;
      }

      return matchesSearch && matchesMaterial && matchesType;
    });
  }, [scopedEvents, search, selectedMaterial, filterType]);

  const paginatedEvents = useMemo(() => {
    return filteredEvents.slice(
      (currentPage - 1) * pageSize,
      currentPage * pageSize
    );
  }, [filteredEvents, currentPage, pageSize]);

  // Group events by material for the grouped view
  const eventsByMaterial = useMemo(() => {
    const grouped: Record<string, ActivityEventItem[]> = {};
    filteredEvents.forEach((evt) => {
      const mat = (evt.materialName || (evt as any).material || "Sensor & System").trim();
      if (!grouped[mat]) grouped[mat] = [];
      grouped[mat].push(evt);
    });
    return grouped;
  }, [filteredEvents]);

  // Device selection change handler that safely adjusts material filter
  function handleDeviceChange(newDevice: string) {
    setSelectedDevice(newDevice);
    setCurrentPage(1);

    if (newDevice !== "ALL") {
      const matsForDev = deviceMaterialsMap.get(newDevice) || [];
      // If current material is not on the newly selected device, reset material to ALL
      if (selectedMaterial !== "ALL" && selectedMaterial !== "SYSTEM" && !matsForDev.includes(selectedMaterial)) {
        setSelectedMaterial("ALL");
      }
    }
  }

  // Confirmation Handler: Single Event Deletion
  function requestDeleteEvent(evt: ActivityEventItem) {
    if (!evt.rawTimestamp) {
      setErrorNotice("Cannot delete: Event timestamp key is missing.");
      return;
    }

    setConfirmModal({
      isOpen: true,
      title: "Delete Activity Telemetry Log",
      description: (
        <span>
          Are you sure you want to permanently delete this telemetry entry from DynamoDB{" "}
          <strong className="text-zinc-900 dark:text-white">KitchenOS_Activity</strong>? This action cannot be reversed.
        </span>
      ),
      confirmText: "Delete Log Entry",
      variant: "danger",
      details: [
        { label: "Hardware Device", value: evt.deviceId },
        { label: "Material Target", value: evt.materialName || "Sensor / Node B" },
        { label: "Event Type", value: evt.eventType },
        { label: "Activity Details", value: evt.details || "Activity recorded" },
        { label: "Logged Timestamp", value: formatDate(evt.timestamp) },
      ],
      onConfirm: async () => {
        setActionProcessing(true);
        try {
          const res = await deleteActivityEvent(evt.deviceId, evt.rawTimestamp!);
          if (res.success) {
            setNotice("Telemetry log entry was successfully deleted from DynamoDB.");
            setConfirmModal(null);
            await loadData();
          } else {
            setErrorNotice(res.error || "Failed to delete activity log.");
          }
        } catch (err: any) {
          setErrorNotice(err.message || "An unexpected error occurred.");
        } finally {
          setActionProcessing(false);
        }
      },
    });
  }

  // Confirmation Handler: Batch Purge Filtered Events
  function requestPurgeFiltered() {
    const itemsToDelete = filteredEvents
      .filter((e) => Boolean(e.rawTimestamp))
      .map((e) => ({ deviceId: e.deviceId, timestamp: e.rawTimestamp! }));

    if (itemsToDelete.length === 0) {
      setErrorNotice("No valid activity records available to delete.");
      return;
    }

    setConfirmModal({
      isOpen: true,
      title: `Purge ${itemsToDelete.length} Filtered Activity Logs?`,
      description: (
        <span>
          You are about to permanently delete{" "}
          <strong className="text-rose-600 dark:text-rose-400 font-bold">
            {itemsToDelete.length} activity records
          </strong>{" "}
          from DynamoDB KitchenOS_Activity matching your active filter settings.
        </span>
      ),
      confirmText: `Purge ${itemsToDelete.length} Records`,
      variant: "danger",
      details: [
        { label: "Device Scope", value: selectedDevice === "ALL" ? "All Fleet Devices" : selectedDevice },
        { label: "Material Scope", value: selectedMaterial === "ALL" ? "All Materials" : selectedMaterial },
        { label: "Event Scope", value: filterType === "ALL" ? "All Events" : filterType },
        { label: "Records to Delete", value: `${itemsToDelete.length} entries`, warning: true },
      ],
      onConfirm: async () => {
        setActionProcessing(true);
        try {
          const res = await deleteMultipleActivityEvents(itemsToDelete);
          if (res.success) {
            setNotice(`Successfully purged ${res.deletedCount} activity records from DynamoDB.`);
            setConfirmModal(null);
            await loadData();
          } else {
            setErrorNotice(res.error || "Failed to purge activity logs.");
          }
        } catch (err: any) {
          setErrorNotice(err.message || "An unexpected error occurred.");
        } finally {
          setActionProcessing(false);
        }
      },
    });
  }

  function getEventIcon(type: string = "") {
    const t = String(type).toLowerCase();
    if (t.includes("enter")) return <LogIn className="w-4 h-4 text-emerald-500" />;
    if (t.includes("vacat") || t.includes("exit")) return <LogOut className="w-4 h-4 text-zinc-400" />;
    if (t.includes("tare") || t.includes("zero")) return <RotateCcw className="w-4 h-4 text-zinc-600 dark:text-zinc-300" />;
    if (t.includes("refill") || t.includes("add")) return <ArrowUpRight className="w-4 h-4 text-emerald-500" />;
    if (t.includes("consum")) return <ArrowDownRight className="w-4 h-4 text-amber-500" />;
    if (t.includes("weight") || t.includes("scale")) return <Scale className="w-4 h-4 text-zinc-700 dark:text-zinc-300" />;
    if (t.includes("alert")) return <AlertTriangle className="w-4 h-4 text-rose-500" />;
    return <Radio className="w-4 h-4 text-zinc-500" />;
  }

  function getBadgeVariant(type: string = ""): "success" | "warning" | "danger" | "neutral" | "info" {
    const t = String(type).toLowerCase();
    if (t.includes("refill") || t.includes("enter")) return "success";
    if (t.includes("consum")) return "warning";
    if (t.includes("tare") || t.includes("weight")) return "neutral";
    if (t.includes("alert")) return "danger";
    return "neutral";
  }

  const hasActiveFilters = selectedDevice !== "ALL" || selectedMaterial !== "ALL" || filterType !== "ALL" || Boolean(search);

  return (
    <PageContainer
      title="Live Kitchen Activity & Presence Logs"
      subtitle="Filter and manage weight telemetry and PIR sensor activity by Device and Material (KitchenOS_Activity)"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      error={errorNotice}
      onDismissError={() => setErrorNotice(null)}
      actions={
        <div className="flex items-center gap-2 flex-wrap">
          {/* View Toggle */}
          <div className="flex items-center p-0.5 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 text-xs">
            <button
              onClick={() => setViewMode("timeline")}
              className={`px-3 py-1 rounded-lg font-semibold transition cursor-pointer ${
                viewMode === "timeline"
                  ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                  : "text-zinc-500 hover:text-zinc-900 dark:hover:text-white"
              }`}
            >
              Timeline Stream
            </button>
            <button
              onClick={() => setViewMode("grouped")}
              className={`px-3 py-1 rounded-lg font-semibold transition cursor-pointer ${
                viewMode === "grouped"
                  ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                  : "text-zinc-500 hover:text-zinc-900 dark:hover:text-white"
              }`}
            >
              By Material
            </button>
          </div>

          {/* Purge Filtered Button */}
          {filteredEvents.length > 0 && (
            <button
              onClick={requestPurgeFiltered}
              disabled={loading || actionProcessing}
              className="flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-rose-500/10 hover:bg-rose-500/20 text-rose-600 dark:text-rose-400 border border-rose-500/20 text-xs font-semibold transition cursor-pointer disabled:opacity-50"
              title="Delete all activity events currently matching this filter"
            >
              <Trash2 className="w-3.5 h-3.5" />
              <span className="hidden sm:inline">Purge Filtered ({filteredEvents.length})</span>
            </button>
          )}

          {/* Refresh Button */}
          <button
            onClick={loadData}
            disabled={loading}
            className="flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
            <span className="hidden sm:inline">Refresh</span>
          </button>
        </div>
      }
    >
      <div className="space-y-6">
        {/* Device & Material Metrics Banner */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Fleet Hardware Scope
              </p>
              <p className="text-xl font-extrabold text-zinc-900 dark:text-white mt-1">
                {selectedDevice === "ALL" ? `${deviceList.length} Devices` : "1 Selected"}
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 flex items-center justify-center text-zinc-700 dark:text-zinc-300">
              <Cpu className="w-5 h-5" />
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Materials Configured
              </p>
              <p className="text-xl font-extrabold text-zinc-900 dark:text-white mt-1">
                {displayMaterials.length} Items {selectedDevice !== "ALL" && `(on device)`}
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 flex items-center justify-center text-zinc-700 dark:text-zinc-300">
              <Package className="w-5 h-5" />
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Consumption Events
              </p>
              <p className="text-xl font-extrabold text-amber-600 dark:text-amber-400 mt-1">
                {totalConsumptionEvents} Dispenses
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-amber-500/10 text-amber-600 flex items-center justify-center">
              <ArrowDownRight className="w-5 h-5" />
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Refills / Calibrations
              </p>
              <p className="text-xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-1">
                {totalRefillEvents + totalTareEvents} Logs
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-emerald-500/10 text-emerald-600 flex items-center justify-center">
              <ArrowUpRight className="w-5 h-5" />
            </div>
          </div>
        </div>

        {/* Dual Quick Selector Section: Device Quick Chips + Material Quick Chips */}
        <div className="space-y-3">
          {/* 1. Device Filter Quick Selector */}
          <div className="rounded-2xl bg-white dark:bg-zinc-900/50 border border-zinc-200 dark:border-zinc-800 p-4 space-y-2.5 shadow-xs">
            <div className="flex items-center justify-between text-xs font-semibold text-zinc-700 dark:text-zinc-300">
              <div className="flex items-center gap-2">
                <Cpu className="w-4 h-4 text-zinc-500" />
                <span>Filter by Hardware Device:</span>
              </div>
              {selectedDevice !== "ALL" && (
                <button
                  onClick={() => handleDeviceChange("ALL")}
                  className="text-[11px] text-zinc-500 hover:text-zinc-900 dark:hover:text-white underline cursor-pointer"
                >
                  Clear device filter
                </button>
              )}
            </div>

            <div className="flex items-center gap-2 overflow-x-auto pb-1 scrollbar-none flex-wrap">
              <button
                onClick={() => handleDeviceChange("ALL")}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition cursor-pointer flex items-center gap-1.5 ${
                  selectedDevice === "ALL"
                    ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                    : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                }`}
              >
                <span>All Devices</span>
                <span className="text-[10px] opacity-75 font-mono">({events.length})</span>
              </button>

              {deviceList.map((dev) => {
                const isSelected = selectedDevice === dev.id;
                return (
                  <button
                    key={dev.id}
                    onClick={() => handleDeviceChange(isSelected ? "ALL" : dev.id)}
                    className={`px-3 py-1.5 rounded-xl text-xs font-mono font-semibold transition cursor-pointer flex items-center gap-1.5 ${
                      isSelected
                        ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                        : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                    }`}
                  >
                    <Cpu className="w-3 h-3 opacity-60" />
                    <span>{dev.id}</span>
                    <span className="text-[10px] opacity-75 font-mono">({dev.eventCount})</span>
                  </button>
                );
              })}
            </div>
          </div>

          {/* 2. Material Filter Quick Selector (Strictly Scoped to Selected Device) */}
          <div className="rounded-2xl bg-white dark:bg-zinc-900/50 border border-zinc-200 dark:border-zinc-800 p-4 space-y-2.5 shadow-xs">
            <div className="flex items-center justify-between text-xs font-semibold text-zinc-700 dark:text-zinc-300">
              <div className="flex items-center gap-2">
                <Layers className="w-4 h-4 text-zinc-500" />
                <span>
                  {selectedDevice !== "ALL"
                    ? `Materials Configured on ${selectedDevice}:`
                    : "Filter by Material across All Devices:"}
                </span>
              </div>
              {selectedMaterial !== "ALL" && (
                <button
                  onClick={() => {
                    setSelectedMaterial("ALL");
                    setCurrentPage(1);
                  }}
                  className="text-[11px] text-zinc-500 hover:text-zinc-900 dark:hover:text-white underline cursor-pointer"
                >
                  Clear material filter
                </button>
              )}
            </div>

            <div className="flex items-center gap-2 overflow-x-auto pb-1 scrollbar-none flex-wrap">
              <button
                onClick={() => {
                  setSelectedMaterial("ALL");
                  setCurrentPage(1);
                }}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition cursor-pointer flex items-center gap-1.5 ${
                  selectedMaterial === "ALL"
                    ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                    : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                }`}
              >
                <span>All Materials</span>
                <span className="text-[10px] opacity-75 font-mono">({scopedEvents.length})</span>
              </button>

              {displayMaterials.map((mat) => {
                const count = materialStats[mat]?.count || 0;
                const isSelected = selectedMaterial.toLowerCase() === mat.toLowerCase();
                return (
                  <button
                    key={mat}
                    onClick={() => {
                      setSelectedMaterial(isSelected ? "ALL" : mat);
                      setCurrentPage(1);
                    }}
                    className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition cursor-pointer flex items-center gap-1.5 ${
                      isSelected
                        ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                        : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                    }`}
                  >
                    <Package className="w-3 h-3 opacity-60" />
                    <span className="capitalize">{mat}</span>
                    <span className="text-[10px] opacity-75 font-mono">({count})</span>
                  </button>
                );
              })}

              <button
                onClick={() => {
                  setSelectedMaterial(selectedMaterial === "SYSTEM" ? "ALL" : "SYSTEM");
                  setCurrentPage(1);
                }}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition cursor-pointer flex items-center gap-1.5 ${
                  selectedMaterial === "SYSTEM"
                    ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                    : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                }`}
              >
                <Radio className="w-3 h-3 opacity-60" />
                <span>PIR & Presence</span>
              </button>
            </div>
          </div>
        </div>

        {/* Search, Device Dropdown, Material Dropdown & Action Type Dropdown */}
        <div className="space-y-3">
          <div className="grid grid-cols-1 md:grid-cols-12 gap-3 items-center">
            {/* Search Input */}
            <div className="relative md:col-span-4">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search details, device, material..."
                value={search}
                onChange={(e) => {
                  setSearch(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full pl-10 pr-4 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-400 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-xs"
              />
            </div>

            {/* Device Dropdown */}
            <div className="relative md:col-span-3">
              <select
                value={selectedDevice}
                onChange={(e) => handleDeviceChange(e.target.value)}
                className="w-full px-3 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-800 dark:text-zinc-200 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition cursor-pointer shadow-xs font-mono"
              >
                <option value="ALL">All Hardware Devices ({events.length})</option>
                {deviceList.map((dev) => (
                  <option key={dev.id} value={dev.id}>
                    {dev.id} ({dev.eventCount} logs)
                  </option>
                ))}
              </select>
            </div>

            {/* Material Dropdown (Dynamic based on Selected Device) */}
            <div className="relative md:col-span-3">
              <select
                value={selectedMaterial}
                onChange={(e) => {
                  setSelectedMaterial(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full px-3 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-800 dark:text-zinc-200 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition cursor-pointer shadow-xs"
              >
                <option value="ALL">All Materials ({scopedEvents.length})</option>
                {displayMaterials.map((mat) => {
                  const count = materialStats[mat]?.count || 0;
                  return (
                    <option key={mat} value={mat}>
                      {mat} ({count} logs)
                    </option>
                  );
                })}
                <option value="SYSTEM">PIR Sensor & Presence</option>
              </select>
            </div>

            {/* Event Type Dropdown */}
            <div className="relative md:col-span-2">
              <select
                value={filterType}
                onChange={(e) => {
                  setFilterType(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full px-3 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-800 dark:text-zinc-200 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition cursor-pointer shadow-xs"
              >
                <option value="ALL">All Event Types</option>
                <option value="consumption">Consumption (Dispensed)</option>
                <option value="refill">Refill / Added</option>
                <option value="tare">Tare / Scale Zeroed</option>
                <option value="presence">Kitchen PIR Presence</option>
                <option value="alert">Alerts</option>
              </select>
            </div>
          </div>

          {/* Active Filter Indicators */}
          {hasActiveFilters && (
            <div className="flex items-center gap-2 flex-wrap text-xs text-zinc-500">
              <span className="font-semibold text-zinc-700 dark:text-zinc-300">Active Filters:</span>
              {selectedDevice !== "ALL" && (
                <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-lg bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 font-mono text-[11px] border border-zinc-200 dark:border-zinc-700">
                  Device: {selectedDevice}
                  <button onClick={() => handleDeviceChange("ALL")} className="hover:text-rose-500 cursor-pointer">
                    <X className="w-3 h-3" />
                  </button>
                </span>
              )}
              {selectedMaterial !== "ALL" && (
                <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-lg bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 font-mono text-[11px] border border-zinc-200 dark:border-zinc-700">
                  Material: {selectedMaterial}
                  <button onClick={() => setSelectedMaterial("ALL")} className="hover:text-rose-500 cursor-pointer">
                    <X className="w-3 h-3" />
                  </button>
                </span>
              )}
              {filterType !== "ALL" && (
                <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-lg bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 font-mono text-[11px] border border-zinc-200 dark:border-zinc-700">
                  Type: {filterType}
                  <button onClick={() => setFilterType("ALL")} className="hover:text-rose-500 cursor-pointer">
                    <X className="w-3 h-3" />
                  </button>
                </span>
              )}
              {search && (
                <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-lg bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 font-mono text-[11px] border border-zinc-200 dark:border-zinc-700">
                  Search: &ldquo;{search}&rdquo;
                  <button onClick={() => setSearch("")} className="hover:text-rose-500 cursor-pointer">
                    <X className="w-3 h-3" />
                  </button>
                </span>
              )}
              <button
                onClick={() => {
                  handleDeviceChange("ALL");
                  setSelectedMaterial("ALL");
                  setFilterType("ALL");
                  setSearch("");
                  setCurrentPage(1);
                }}
                className="text-xs text-rose-500 hover:underline font-semibold ml-2 cursor-pointer"
              >
                Reset All Filters
              </button>
            </div>
          )}
        </div>

        {/* Content Display: Timeline Stream View or Grouped by Material View */}
        {viewMode === "timeline" ? (
          <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-xs">
            {loading ? (
              <div className="p-12 text-center text-xs text-zinc-500">
                <RefreshCw className="w-6 h-6 animate-spin mx-auto text-zinc-400 mb-2" />
                <p>Querying KitchenOS_Activity DynamoDB stream...</p>
              </div>
            ) : filteredEvents.length === 0 ? (
              <div className="p-12 text-center text-xs text-zinc-500 space-y-1">
                <Activity className="w-8 h-8 mx-auto text-zinc-400 mb-2" />
                <p className="font-semibold text-zinc-700 dark:text-zinc-300">
                  No activity found matching the selected device, material, and event filters
                </p>
                <p className="text-[11px]">
                  {selectedDevice !== "ALL"
                    ? `Device ${selectedDevice} is configured, but has not logged telemetry events matching this filter yet.`
                    : "Try clearing device or material filters to see all available events."}
                </p>
              </div>
            ) : (
              <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                {paginatedEvents.map((evt) => {
                  const rawType = String(evt.eventType || (evt as any).type || "activity").toLowerCase();
                  const typeLabel = rawType.replace(/_/g, " ");
                  const materialName = evt.materialName || (evt as any).material || null;
                  const detailText = evt.details || (evt as any).description || (evt as any).title || "Activity logged";
                  const weightDelta = evt.weightDelta ?? (evt as any).amount;

                  return (
                    <div
                      key={evt.id}
                      className="p-4 sm:p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4 hover:bg-zinc-50/80 dark:hover:bg-zinc-900/60 transition group"
                    >
                      <div className="flex items-start gap-3.5">
                        <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center shrink-0 mt-0.5">
                          {getEventIcon(rawType)}
                        </div>
                        <div>
                          <div className="flex items-center gap-2 flex-wrap">
                            {/* Material Badge */}
                            {materialName ? (
                              <span className="font-bold text-zinc-900 dark:text-white text-sm flex items-center gap-1.5 bg-zinc-100 dark:bg-zinc-800/90 px-2.5 py-0.5 rounded-lg border border-zinc-200 dark:border-zinc-700">
                                <Package className="w-3.5 h-3.5 text-zinc-500" />
                                <span>{materialName}</span>
                              </span>
                            ) : (
                              <span className="font-bold text-zinc-900 dark:text-white text-sm flex items-center gap-1">
                                <Radio className="w-3.5 h-3.5 text-zinc-500" />
                                <span>PIR Sensor / Node B</span>
                              </span>
                            )}

                            {/* Event Type Badge */}
                            <Badge variant={getBadgeVariant(rawType)}>
                              {typeLabel}
                            </Badge>

                            {/* Weight Delta Pill */}
                            {weightDelta !== undefined && weightDelta !== null && (
                              <span
                                className={`font-mono text-xs font-bold px-2 py-0.5 rounded-lg border ${
                                  rawType.includes("consum")
                                    ? "bg-amber-500/10 border-amber-500/20 text-amber-600 dark:text-amber-400"
                                    : rawType.includes("refill")
                                    ? "bg-emerald-500/10 border-emerald-500/20 text-emerald-600 dark:text-emerald-400"
                                    : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-700 dark:text-zinc-300"
                                }`}
                              >
                                {rawType.includes("consum")
                                  ? `-${Math.abs(weightDelta)}g`
                                  : rawType.includes("refill")
                                  ? `+${Math.abs(weightDelta)}g`
                                  : `${weightDelta}g`}
                              </span>
                            )}
                          </div>

                          <p className="text-xs text-zinc-600 dark:text-zinc-400 mt-1.5 leading-relaxed">
                            {detailText}
                          </p>

                          <div className="flex items-center gap-2 text-[11px] font-mono text-zinc-400 dark:text-zinc-500 mt-1.5">
                            <span>Origin:</span>
                            <span className="text-zinc-700 dark:text-zinc-300 font-semibold">{evt.deviceId}</span>
                            {evt.sensorIndex !== undefined && (
                              <span>• Slot #{evt.sensorIndex + 1}</span>
                            )}
                          </div>
                        </div>
                      </div>

                      {/* Timestamp and Delete Action Button */}
                      <div className="flex items-center gap-3 shrink-0 self-end sm:self-center">
                        <div className="text-zinc-400 dark:text-zinc-500 font-mono text-xs">
                          {formatDate(evt.timestamp)}
                        </div>

                        {/* Delete Single Event Button */}
                        <button
                          onClick={() => requestDeleteEvent(evt)}
                          disabled={actionProcessing}
                          className="p-1.5 rounded-lg text-zinc-400 hover:text-rose-600 hover:bg-rose-500/10 transition cursor-pointer"
                          title="Delete this activity log entry from DynamoDB"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}

            <Pagination
              currentPage={currentPage}
              totalItems={filteredEvents.length}
              pageSize={pageSize}
              onPageChange={setCurrentPage}
              pageSizeOptions={[6, 10, 20, 50]}
              onPageSizeChange={(newSize) => {
                setPageSize(newSize);
                setCurrentPage(1);
              }}
            />
          </div>
        ) : (
          /* Grouped by Material View */
          <div className="space-y-6">
            {Object.keys(eventsByMaterial).length === 0 ? (
              <div className="p-12 text-center text-xs text-zinc-500 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800">
                <Package className="w-8 h-8 mx-auto text-zinc-400 mb-2" />
                <p className="font-semibold text-zinc-700 dark:text-zinc-300">No materials match this filter</p>
              </div>
            ) : (
              Object.entries(eventsByMaterial).map(([materialName, matEvents]) => {
                const consumed = matEvents
                  .filter((e) => String(e.eventType || (e as any).type).toLowerCase().includes("consum"))
                  .reduce((acc, curr) => acc + Math.abs(Number(curr.weightDelta ?? (curr as any).amount ?? 0)), 0);

                const refilled = matEvents
                  .filter((e) => String(e.eventType || (e as any).type).toLowerCase().includes("refill"))
                  .reduce((acc, curr) => acc + Math.abs(Number(curr.weightDelta ?? (curr as any).amount ?? 0)), 0);

                return (
                  <div
                    key={materialName}
                    className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-xs"
                  >
                    {/* Material Group Header */}
                    <div className="px-5 py-4 border-b border-zinc-200 dark:border-zinc-800 bg-zinc-50/70 dark:bg-zinc-950/70 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                      <div className="flex items-center gap-3">
                        <div className="w-9 h-9 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black flex items-center justify-center font-bold">
                          <Package className="w-4 h-4" />
                        </div>
                        <div>
                          <h4 className="font-bold text-sm text-zinc-900 dark:text-white capitalize">
                            {materialName}
                          </h4>
                          <p className="text-[11px] text-zinc-500 font-mono">
                            {matEvents.length} Recorded Activity Events {selectedDevice !== "ALL" && `on ${selectedDevice}`}
                          </p>
                        </div>
                      </div>

                      <div className="flex items-center gap-4 text-xs font-mono">
                        {consumed > 0 && (
                          <div className="flex items-center gap-1.5 text-amber-600 dark:text-amber-400 font-semibold">
                            <ArrowDownRight className="w-3.5 h-3.5" />
                            <span>Total Consumed: {consumed.toFixed(1)}g</span>
                          </div>
                        )}
                        {refilled > 0 && (
                          <div className="flex items-center gap-1.5 text-emerald-600 dark:text-emerald-400 font-semibold">
                            <ArrowUpRight className="w-3.5 h-3.5" />
                            <span>Total Refilled: {refilled.toFixed(1)}g</span>
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Material Activity Rows (Latest 5) */}
                    <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                      {matEvents.slice(0, 5).map((evt) => {
                        const rawType = String(evt.eventType || (evt as any).type || "activity").toLowerCase();
                        const weightDelta = evt.weightDelta ?? (evt as any).amount;
                        return (
                          <div
                            key={evt.id}
                            className="p-4 flex items-center justify-between gap-4 text-xs hover:bg-zinc-50/60 dark:hover:bg-zinc-900/40 transition"
                          >
                            <div className="flex items-center gap-3">
                              {getEventIcon(rawType)}
                              <div>
                                <div className="flex items-center gap-2">
                                  <span className="font-semibold text-zinc-900 dark:text-white">
                                    {evt.details || (evt as any).description || (evt as any).title}
                                  </span>
                                  <Badge variant={getBadgeVariant(rawType)}>
                                    {rawType.replace(/_/g, " ")}
                                  </Badge>
                                </div>
                                <p className="text-[11px] font-mono text-zinc-400 mt-0.5">
                                  Device: {evt.deviceId}
                                </p>
                              </div>
                            </div>

                            <div className="flex items-center gap-3 shrink-0 font-mono">
                              {weightDelta !== undefined && (
                                <span className="font-bold text-zinc-800 dark:text-zinc-200">
                                  {weightDelta > 0 ? `+${weightDelta}g` : `${weightDelta}g`}
                                </span>
                              )}
                              <span className="text-[11px] text-zinc-400">
                                {formatDate(evt.timestamp)}
                              </span>
                              <button
                                onClick={() => requestDeleteEvent(evt)}
                                disabled={actionProcessing}
                                className="p-1 rounded text-zinc-400 hover:text-rose-600 hover:bg-rose-500/10 transition cursor-pointer"
                                title="Delete this entry"
                              >
                                <Trash2 className="w-3.5 h-3.5" />
                              </button>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  </div>
                );
              })
            )}
          </div>
        )}
      </div>

      {/* Custom Confirmation Card Modal for Single Deletion and Batch Purging */}
      {confirmModal && (
        <ConfirmModal
          isOpen={confirmModal.isOpen}
          onClose={() => {
            if (!actionProcessing) setConfirmModal(null);
          }}
          onConfirm={confirmModal.onConfirm}
          title={confirmModal.title}
          description={confirmModal.description}
          confirmText={confirmModal.confirmText}
          variant={confirmModal.variant}
          details={confirmModal.details}
          isLoading={actionProcessing}
        />
      )}
    </PageContainer>
  );
}
