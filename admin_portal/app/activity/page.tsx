"use client";

import { useState, useEffect, useMemo } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { getActivityEvents } from "@/lib/actions/activity";
import { ActivityEventItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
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
  Calendar,
  Sparkles,
  SlidersHorizontal
} from "lucide-react";

export default function ActivityPage() {
  const [events, setEvents] = useState<ActivityEventItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [selectedMaterial, setSelectedMaterial] = useState<string>("ALL");
  const [filterType, setFilterType] = useState<string>("ALL");
  const [viewMode, setViewMode] = useState<"timeline" | "grouped">("timeline");
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);

  useEffect(() => {
    loadEvents();
  }, []);

  async function loadEvents() {
    setLoading(true);
    try {
      const res = await getActivityEvents();
      setEvents(res.events || []);
    } catch (e) {
      console.error("Failed to load activity:", e);
    } finally {
      setLoading(false);
    }
  }

  // Derive unique materials from the live events
  const materialStats = useMemo(() => {
    const stats: Record<string, { count: number; totalConsumed: number; totalRefilled: number }> = {};
    
    events.forEach((e) => {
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
  }, [events]);

  const uniqueMaterials = useMemo(() => Object.keys(materialStats).sort(), [materialStats]);

  // Overall metrics
  const totalConsumptionEvents = events.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("consum");
  }).length;

  const totalRefillEvents = events.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("refill") || t.includes("add");
  }).length;

  const totalTareEvents = events.filter((e) => {
    const t = String(e.eventType || (e as any).type || "").toLowerCase();
    return t.includes("tare") || t.includes("zero");
  }).length;

  // Filtered event list
  const filteredEvents = useMemo(() => {
    return events.filter((e) => {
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
  }, [events, search, selectedMaterial, filterType]);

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

  return (
    <PageContainer
      title="Live Kitchen Activity & Presence Logs"
      subtitle="Material-centric weight telemetry and PIR sensor activity from KitchenOS_Activity DynamoDB"
      actions={
        <div className="flex items-center gap-2">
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

          <button
            onClick={loadEvents}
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
        {/* Material & Activity Metrics Banner */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Materials Tracked
              </p>
              <p className="text-xl font-extrabold text-zinc-900 dark:text-white mt-1">
                {uniqueMaterials.length} Pantry Items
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
                Refill Restocks
              </p>
              <p className="text-xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-1">
                {totalRefillEvents} Restocked
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-emerald-500/10 text-emerald-600 flex items-center justify-center">
              <ArrowUpRight className="w-5 h-5" />
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-xs flex items-center justify-between">
            <div>
              <p className="text-[11px] font-semibold text-zinc-500 dark:text-zinc-400 uppercase tracking-wider">
                Zero Tare Calibrations
              </p>
              <p className="text-xl font-extrabold text-zinc-900 dark:text-white mt-1">
                {totalTareEvents} Calibrations
              </p>
            </div>
            <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 flex items-center justify-center text-zinc-700 dark:text-zinc-300">
              <RotateCcw className="w-5 h-5" />
            </div>
          </div>
        </div>

        {/* Material Filter Quick Chips */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/50 border border-zinc-200 dark:border-zinc-800 p-4 space-y-3 shadow-xs">
          <div className="flex items-center justify-between text-xs font-semibold text-zinc-700 dark:text-zinc-300">
            <div className="flex items-center gap-2">
              <Layers className="w-4 h-4 text-zinc-500" />
              <span>Select Material Telemetry Stream:</span>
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
              <span className="text-[10px] opacity-75 font-mono">({events.length})</span>
            </button>

            {uniqueMaterials.map((mat) => {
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

        {/* Search & Event Type Filter Controls */}
        <div className="flex flex-col sm:flex-row gap-3 justify-between items-center">
          <div className="relative w-full sm:w-96">
            <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search by material (salt, sugar), details, device..."
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                setCurrentPage(1);
              }}
              className="w-full pl-10 pr-4 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-400 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-xs"
            />
          </div>

          <div className="flex items-center gap-3 w-full sm:w-auto">
            <div className="flex items-center gap-2 w-full sm:w-auto">
              <Filter className="w-4 h-4 text-zinc-400 shrink-0" />
              <select
                value={filterType}
                onChange={(e) => {
                  setFilterType(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full sm:w-auto px-3 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-800 dark:text-zinc-200 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition cursor-pointer shadow-xs"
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
                  No activity found matching the selected material and event filters
                </p>
                <p className="text-[11px]">
                  Try clearing the material filter or adjusting your search term.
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
                      className="p-4 sm:p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4 hover:bg-zinc-50/80 dark:hover:bg-zinc-900/60 transition"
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

                      {/* Timestamp */}
                      <div className="text-zinc-400 dark:text-zinc-500 font-mono text-xs shrink-0 self-end sm:self-center">
                        {formatDate(evt.timestamp)}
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
                            {matEvents.length} Recorded Activity Events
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

                            <div className="flex items-center gap-4 shrink-0 font-mono">
                              {weightDelta !== undefined && (
                                <span className="font-bold text-zinc-800 dark:text-zinc-200">
                                  {weightDelta > 0 ? `+${weightDelta}g` : `${weightDelta}g`}
                                </span>
                              )}
                              <span className="text-[11px] text-zinc-400">
                                {formatDate(evt.timestamp)}
                              </span>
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
    </PageContainer>
  );
}
