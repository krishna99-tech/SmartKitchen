"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { getActivityEvents } from "@/lib/actions/activity";
import { ActivityEventItem } from "@/lib/types";
import { formatDate, formatGrams } from "@/lib/utils";
import { 
  Activity, 
  Search, 
  Filter, 
  LogIn, 
  LogOut, 
  Scale, 
  RotateCcw, 
  AlertTriangle,
  Radio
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
    setEvents(res.events);
    setLoading(false);
  }

  const filteredEvents = events.filter((e) => {
    const q = search.toLowerCase();
    const matchesSearch =
      e.deviceId.toLowerCase().includes(q) ||
      (e.details || "").toLowerCase().includes(q) ||
      (e.materialName || "").toLowerCase().includes(q);

    const matchesType = filterType === "ALL" || e.eventType === filterType;
    return matchesSearch && matchesType;
  });

  function getEventIcon(type: string) {
    switch (type) {
      case "kitchen_entered":
        return <LogIn className="w-4 h-4 text-emerald-400" />;
      case "kitchen_vacated":
        return <LogOut className="w-4 h-4 text-zinc-400" />;
      case "weight_change":
        return <Scale className="w-4 h-4 text-blue-400" />;
      case "tare_event":
        return <RotateCcw className="w-4 h-4 text-purple-400" />;
      case "alert":
        return <AlertTriangle className="w-4 h-4 text-rose-400" />;
      default:
        return <Radio className="w-4 h-4 text-amber-400" />;
    }
  }

  function getBadgeVariant(type: string): "success" | "warning" | "danger" | "neutral" | "info" {
    switch (type) {
      case "kitchen_entered":
        return "success";
      case "kitchen_vacated":
        return "neutral";
      case "weight_change":
        return "info";
      case "alert":
        return "danger";
      default:
        return "warning";
    }
  }

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Live Kitchen Activity & Presence Logs"
        subtitle="Telemetry from Node B PIR Sensor (GPIO 33) and HX711 Weight Stream (KitchenOS_Activity)"
      />

      <main className="p-8 space-y-6 flex-1">
        {/* Filters */}
        <div className="flex flex-col sm:flex-row gap-4 justify-between items-center">
          <div className="relative w-full sm:w-96">
            <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search by device, food name, details..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500 transition"
            />
          </div>

          <div className="flex items-center gap-2 w-full sm:w-auto">
            <Filter className="w-4 h-4 text-zinc-400" />
            <select
              value={filterType}
              onChange={(e) => setFilterType(e.target.value)}
              className="px-3 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 focus:outline-none focus:border-emerald-500 transition"
            >
              <option value="ALL">All Event Types</option>
              <option value="kitchen_entered">Kitchen Entered</option>
              <option value="kitchen_vacated">Kitchen Vacated</option>
              <option value="weight_change">Weight Change</option>
              <option value="tare_event">Tare Event</option>
              <option value="alert">Alerts</option>
            </select>
          </div>
        </div>

        {/* Timeline Log */}
        <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 overflow-hidden">
          <div className="divide-y divide-zinc-800/80">
            {filteredEvents.map((evt) => (
              <div
                key={evt.id}
                className="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4 hover:bg-zinc-900/60 transition"
              >
                <div className="flex items-start gap-4">
                  <div className="w-9 h-9 rounded-xl bg-zinc-800/80 border border-zinc-700 flex items-center justify-center shrink-0 mt-0.5">
                    {getEventIcon(evt.eventType)}
                  </div>
                  <div>
                    <div className="flex items-center gap-2 flex-wrap">
                      <span className="font-bold text-white text-sm">
                        {evt.materialName || evt.eventType.replace("_", " ").toUpperCase()}
                      </span>
                      <Badge variant={getBadgeVariant(evt.eventType)}>
                        {evt.eventType.replace("_", " ")}
                      </Badge>
                      {evt.weightDelta !== undefined && (
                        <span
                          className={`font-mono text-xs font-semibold px-2 py-0.5 rounded ${
                            evt.weightDelta < 0
                              ? "bg-amber-500/10 text-amber-400 border border-amber-500/20"
                              : "bg-emerald-500/10 text-emerald-400 border border-emerald-500/20"
                          }`}
                        >
                          {evt.weightDelta > 0 ? `+${evt.weightDelta}g` : `${evt.weightDelta}g`}
                        </span>
                      )}
                    </div>
                    <p className="text-xs text-zinc-400 mt-1">{evt.details}</p>
                    <p className="text-[11px] font-mono text-zinc-500 mt-1">
                      Origin: <span className="text-zinc-400">{evt.deviceId}</span>
                      {evt.sensorIndex !== undefined && ` • Channel #${evt.sensorIndex + 1}`}
                    </p>
                  </div>
                </div>

                <div className="text-zinc-500 font-mono text-xs shrink-0 self-end sm:self-center">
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

