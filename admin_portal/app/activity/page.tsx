"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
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
  RefreshCw
} from "lucide-react";

export default function ActivityPage() {
  const [events, setEvents] = useState<ActivityEventItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [filterType, setFilterType] = useState<string>("ALL");

  useEffect(() => {
    loadEvents();
  }, []);

  async function loadEvents() {
    setLoading(true);
    const res = await getActivityEvents();
    setEvents(res.events || []);
    setLoading(false);
  }

  const filteredEvents = events.filter((e) => {
    const q = search.toLowerCase();
    const eventType = String(e.eventType || (e as any).type || "").toLowerCase();
    const details = String(e.details || (e as any).description || "").toLowerCase();
    const material = String(e.materialName || (e as any).material || "").toLowerCase();
    const device = String(e.deviceId || "").toLowerCase();

    const matchesSearch =
      device.includes(q) ||
      details.includes(q) ||
      material.includes(q) ||
      eventType.includes(q);

    const matchesType = filterType === "ALL" || eventType === filterType.toLowerCase();
    return matchesSearch && matchesType;
  });

  function getEventIcon(type: string = "") {
    const t = String(type).toLowerCase();
    if (t.includes("enter")) return <LogIn className="w-4 h-4 text-zinc-900 dark:text-white" />;
    if (t.includes("vacat") || t.includes("exit")) return <LogOut className="w-4 h-4 text-zinc-400" />;
    if (t.includes("tare") || t.includes("zero")) return <RotateCcw className="w-4 h-4 text-zinc-700 dark:text-zinc-300" />;
    if (t.includes("refill") || t.includes("add")) return <PlusCircle className="w-4 h-4 text-zinc-900 dark:text-white" />;
    if (t.includes("weight") || t.includes("scale") || t.includes("consum")) return <Scale className="w-4 h-4 text-zinc-900 dark:text-zinc-100" />;
    if (t.includes("alert")) return <AlertTriangle className="w-4 h-4 text-rose-500" />;
    return <Radio className="w-4 h-4 text-zinc-500" />;
  }

  function getBadgeVariant(type: string = ""): "success" | "warning" | "danger" | "neutral" | "info" {
    const t = String(type).toLowerCase();
    if (t.includes("enter") || t.includes("refill")) return "success";
    if (t.includes("vacat") || t.includes("exit")) return "neutral";
    if (t.includes("tare") || t.includes("weight")) return "info";
    if (t.includes("alert")) return "danger";
    return "neutral";
  }

  return (
    <PageContainer
      title="Live Kitchen Activity & Presence Logs"
      subtitle="Telemetry from Node B PIR Sensor (GPIO 33) and HX711 Weight Stream (KitchenOS_Activity)"
      actions={
        <button
          onClick={loadEvents}
          disabled={loading}
          className="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
          <span>Refresh Activity</span>
        </button>
      }
    >
      <div className="space-y-4">
        {/* Filters */}
        <div className="flex flex-col sm:flex-row gap-4 justify-between items-center">
          <div className="relative w-full sm:w-96">
            <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search by device, food name, details..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-400 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
            />
          </div>

          <div className="flex items-center gap-3 w-full sm:w-auto">
            <div className="flex items-center gap-2 w-full sm:w-auto">
              <Filter className="w-4 h-4 text-zinc-400" />
              <select
                value={filterType}
                onChange={(e) => setFilterType(e.target.value)}
                className="w-full sm:w-auto px-3 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-800 dark:text-zinc-200 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition cursor-pointer shadow-sm"
              >
                <option value="ALL">All Event Types</option>
                <option value="tare">Tare / Scale Zeroed</option>
                <option value="refill">Refill / Added</option>
                <option value="weight_change">Weight Change</option>
                <option value="kitchen_entered">Kitchen Entered</option>
                <option value="kitchen_vacated">Kitchen Vacated</option>
                <option value="alert">Alerts</option>
              </select>
            </div>
          </div>
        </div>

        {/* Timeline Log */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
          {loading ? (
            <div className="p-12 text-center text-xs text-zinc-500">
              <RefreshCw className="w-6 h-6 animate-spin mx-auto text-zinc-400 mb-2" />
              <p>Scanning KitchenOS_Activity DynamoDB table...</p>
            </div>
          ) : filteredEvents.length === 0 ? (
            <div className="p-12 text-center text-xs text-zinc-500 space-y-1">
              <Activity className="w-8 h-8 mx-auto text-zinc-400 mb-2" />
              <p className="font-semibold text-zinc-700 dark:text-zinc-300">No matching activity events found</p>
              <p className="text-[11px]">Hardware events will populate automatically when scales or PIR sensors trigger.</p>
            </div>
          ) : (
            <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
              {filteredEvents.map((evt) => {
                const rawType = evt.eventType || (evt as any).type || (evt as any).event || "activity";
                const typeStr = String(rawType).replace(/_/g, " ");
                const titleText = evt.materialName || (evt as any).material || typeStr.toUpperCase();
                const detailText = evt.details || (evt as any).description || (evt as any).title || "Activity logged";

                return (
                  <div
                    key={evt.id}
                    className="p-4 sm:p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4 hover:bg-zinc-50 dark:hover:bg-zinc-900/60 transition"
                  >
                    <div className="flex items-start gap-3.5">
                      <div className="w-9 h-9 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center shrink-0 mt-0.5">
                        {getEventIcon(rawType)}
                      </div>
                      <div>
                        <div className="flex items-center gap-2 flex-wrap">
                          <span className="font-bold text-zinc-900 dark:text-white text-sm">
                            {titleText}
                          </span>
                          <Badge variant={getBadgeVariant(rawType)}>
                            {typeStr}
                          </Badge>
                          {evt.weightDelta !== undefined && (
                            <span className="font-mono text-xs font-semibold px-2 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 text-zinc-900 dark:text-zinc-100 border border-zinc-300 dark:border-zinc-700">
                              {evt.weightDelta > 0 ? `+${evt.weightDelta}g` : `${evt.weightDelta}g`}
                            </span>
                          )}
                        </div>
                        <p className="text-xs text-zinc-600 dark:text-zinc-400 mt-1">{detailText}</p>
                        <p className="text-[11px] font-mono text-zinc-400 dark:text-zinc-500 mt-1">
                          Origin: <span className="text-zinc-700 dark:text-zinc-300">{evt.deviceId}</span>
                          {evt.sensorIndex !== undefined && ` • Channel #${evt.sensorIndex + 1}`}
                        </p>
                      </div>
                    </div>

                    <div className="text-zinc-400 dark:text-zinc-500 font-mono text-xs shrink-0 self-end sm:self-center">
                      {formatDate(evt.timestamp)}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>
    </PageContainer>
  );
}
