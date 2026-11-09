"use client";

import { useState, useEffect, useMemo, useCallback } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { JsonModal } from "@/components/JsonModal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { getConsoleLogs, deleteConsoleLogItem, clearAllLogsForDevice } from "@/lib/actions/logs";
import { getDevices } from "@/lib/actions/devices";
import { ConsoleLogItem, DeviceItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { 
  Terminal, 
  Table as TableIcon,
  LayoutGrid,
  Search, 
  Filter, 
  RefreshCw, 
  Trash2, 
  Download, 
  AlertTriangle, 
  AlertCircle, 
  Info, 
  Bug, 
  Cpu, 
  Radio, 
  Clock, 
  ChevronRight, 
  SlidersHorizontal,
  X,
  Play,
  Pause,
  Layers,
  FileCode2,
  Calendar,
  Sparkles
} from "lucide-react";

export default function LogsPage() {
  const [logs, setLogs] = useState<ConsoleLogItem[]>([]);
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [autoRefresh, setAutoRefresh] = useState(true);
  const [refreshInterval, setRefreshInterval] = useState(5000); // 5s
  
  // View mode switcher: "table" (default), "cards", "terminal"
  const [viewMode, setViewMode] = useState<"table" | "cards" | "terminal">("table");

  // Filters
  const [search, setSearch] = useState("");
  const [selectedDevice, setSelectedDevice] = useState<string>("ALL");
  const [selectedLevel, setSelectedLevel] = useState<string>("ALL");
  
  // Pagination
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(25);
  
  // Modal states
  const [activeJson, setActiveJson] = useState<{ title: string; data: any } | null>(null);
  const [confirmModal, setConfirmModal] = useState<{
    isOpen: boolean;
    title: string;
    description: React.ReactNode;
    confirmText: string;
    action: () => Promise<void>;
  }>({
    isOpen: false,
    title: "",
    description: null,
    confirmText: "Delete",
    action: async () => {},
  });

  const [notice, setNotice] = useState<string | null>(null);
  const [errorNotice, setErrorNotice] = useState<string | null>(null);

  // Fetch logs
  const fetchLogsData = useCallback(async (isSilent = false) => {
    if (!isSilent) setRefreshing(true);
    try {
      const res = await getConsoleLogs({
        deviceIdFilter: selectedDevice,
        levelFilter: selectedLevel,
        limit: 300,
      });

      if (res.error) {
        setErrorNotice(res.error);
      } else {
        setLogs(res.logs);
        setErrorNotice(null);
      }
    } catch (err: any) {
      setErrorNotice(err.message || "Failed to load logs.");
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, [selectedDevice, selectedLevel]);

  // Initial load & device list
  useEffect(() => {
    let isMounted = true;
    getDevices().then((res) => {
      if (isMounted && res.devices) {
        setDevices(res.devices);
      }
    });
    fetchLogsData();
    return () => {
      isMounted = false;
    };
  }, [fetchLogsData]);

  // Auto-refresh interval
  useEffect(() => {
    if (!autoRefresh) return;
    const interval = setInterval(() => {
      fetchLogsData(true);
    }, refreshInterval);
    return () => clearInterval(interval);
  }, [autoRefresh, refreshInterval, fetchLogsData]);

  // Client-side text search filtering
  const filteredLogs = useMemo(() => {
    return logs.filter((log) => {
      if (!search.trim()) return true;
      const q = search.toLowerCase();
      return (
        log.message.toLowerCase().includes(q) ||
        log.deviceId.toLowerCase().includes(q) ||
        (log.source && log.source.toLowerCase().includes(q)) ||
        (log.details && JSON.stringify(log.details).toLowerCase().includes(q))
      );
    });
  }, [logs, search]);

  // Severity metrics summary
  const metrics = useMemo(() => {
    let errorCount = 0;
    let warnCount = 0;
    let infoCount = 0;
    let debugCount = 0;

    for (const log of logs) {
      if (log.level === "ERROR") errorCount++;
      else if (log.level === "WARN") warnCount++;
      else if (log.level === "DEBUG") debugCount++;
      else infoCount++;
    }

    return { total: logs.length, errorCount, warnCount, infoCount, debugCount };
  }, [logs]);

  // Pagination calculation
  const totalItems = filteredLogs.length;
  const paginatedLogs = useMemo(() => {
    const start = (currentPage - 1) * pageSize;
    return filteredLogs.slice(start, start + pageSize);
  }, [filteredLogs, currentPage, pageSize]);

  // Single log deletion
  const handleDeleteLog = (log: ConsoleLogItem) => {
    setConfirmModal({
      isOpen: true,
      title: "Delete Log Entry",
      description: (
        <div className="space-y-2 text-sm text-zinc-600 dark:text-zinc-400">
          <p>Are you sure you want to delete this log record?</p>
          <div className="p-3 bg-zinc-100 dark:bg-zinc-900 rounded-lg font-mono text-xs text-zinc-800 dark:text-zinc-200">
            [{log.level}] {log.deviceId} — {log.message}
          </div>
        </div>
      ),
      confirmText: "Delete Log",
      action: async () => {
        const res = await deleteConsoleLogItem(log.deviceId, log.rawTimestamp);
        if (res.success) {
          setLogs((prev) => prev.filter((l) => l.id !== log.id));
          setNotice("Log record deleted.");
          setTimeout(() => setNotice(null), 3000);
        } else {
          setErrorNotice(res.error || "Failed to delete log.");
        }
      },
    });
  };

  // Clear device logs
  const handleClearDeviceLogs = () => {
    if (selectedDevice === "ALL") {
      setErrorNotice("Please select a specific device first to clear its logs.");
      return;
    }

    setConfirmModal({
      isOpen: true,
      title: `Purge Logs for ${selectedDevice}`,
      description: (
        <div className="space-y-2 text-sm text-zinc-600 dark:text-zinc-400">
          <p>
            This will permanently delete all stored console logs for device{" "}
            <strong className="text-zinc-900 dark:text-zinc-100">{selectedDevice}</strong> in DynamoDB.
          </p>
          <p className="text-xs text-amber-600 dark:text-amber-400 font-semibold">
            This action cannot be undone.
          </p>
        </div>
      ),
      confirmText: "Purge All Logs",
      action: async () => {
        const res = await clearAllLogsForDevice(selectedDevice);
        if (res.success) {
          setLogs((prev) => prev.filter((l) => l.deviceId !== selectedDevice));
          setNotice(`Cleared ${res.count} log records for ${selectedDevice}.`);
          setTimeout(() => setNotice(null), 3000);
        } else {
          setErrorNotice(res.error || "Failed to clear logs.");
        }
      },
    });
  };

  // Export JSON
  const handleExportJson = () => {
    const dataStr = "data:text/json;charset=utf-8," + encodeURIComponent(JSON.stringify(filteredLogs, null, 2));
    const downloadAnchor = document.createElement("a");
    downloadAnchor.setAttribute("href", dataStr);
    downloadAnchor.setAttribute("download", `kitchenos-logs-${selectedDevice}-${Date.now()}.json`);
    document.body.appendChild(downloadAnchor);
    downloadAnchor.click();
    downloadAnchor.remove();
  };

  const getLevelBadge = (level: ConsoleLogItem["level"]) => {
    switch (level) {
      case "ERROR":
        return (
          <Badge variant="danger" className="gap-1 font-bold">
            <AlertCircle className="w-3 h-3" />
            ERROR
          </Badge>
        );
      case "WARN":
        return (
          <Badge variant="warning" className="gap-1 font-bold">
            <AlertTriangle className="w-3 h-3" />
            WARN
          </Badge>
        );
      case "DEBUG":
        return (
          <Badge variant="neutral" className="gap-1 font-bold">
            <Bug className="w-3 h-3" />
            DEBUG
          </Badge>
        );
      case "INFO":
      default:
        return (
          <Badge variant="info" className="gap-1 font-bold">
            <Info className="w-3 h-3" />
            INFO
          </Badge>
        );
    }
  };

  return (
    <PageContainer
      title="Console & Device Logs"
      subtitle="Structured data table, card timeline, and live terminal streaming from KitchenOS scales and cloud handlers."
    >
      {/* Alerts */}
      {notice && (
        <div className="mb-4 p-4 rounded-xl bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 text-emerald-800 dark:text-emerald-300 text-xs font-semibold flex items-center justify-between animate-in fade-in">
          <span>{notice}</span>
          <button onClick={() => setNotice(null)} className="p-1 hover:opacity-75">
            <X className="w-4 h-4" />
          </button>
        </div>
      )}

      {errorNotice && (
        <div className="mb-4 p-4 rounded-xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 text-amber-800 dark:text-amber-300 text-xs font-medium flex items-center justify-between animate-in fade-in">
          <div className="flex items-center gap-2">
            <AlertTriangle className="w-4 h-4 shrink-0" />
            <span>{errorNotice}</span>
          </div>
          <button onClick={() => setErrorNotice(null)} className="p-1 hover:opacity-75">
            <X className="w-4 h-4" />
          </button>
        </div>
      )}

      {/* Summary KPI Metric Ribbon */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-6">
        <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-zinc-500 text-xs font-medium mb-1">
            <span>Total Captured</span>
            <Layers className="w-4 h-4 text-zinc-400" />
          </div>
          <div className="text-2xl font-black text-zinc-900 dark:text-zinc-100">{metrics.total}</div>
          <p className="text-[11px] text-zinc-400 mt-0.5">Records in memory</p>
        </div>

        <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-rose-600 dark:text-rose-400 text-xs font-medium mb-1">
            <span>Errors</span>
            <AlertCircle className="w-4 h-4" />
          </div>
          <div className="text-2xl font-black text-rose-600 dark:text-rose-400">{metrics.errorCount}</div>
          <p className="text-[11px] text-zinc-400 mt-0.5">Critical exceptions</p>
        </div>

        <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-amber-600 dark:text-amber-400 text-xs font-medium mb-1">
            <span>Warnings</span>
            <AlertTriangle className="w-4 h-4" />
          </div>
          <div className="text-2xl font-black text-amber-600 dark:text-amber-400">{metrics.warnCount}</div>
          <p className="text-[11px] text-zinc-400 mt-0.5">Unattended / alerts</p>
        </div>

        <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 shadow-sm">
          <div className="flex items-center justify-between text-zinc-700 dark:text-zinc-300 text-xs font-medium mb-1">
            <span>Info / Normal</span>
            <Info className="w-4 h-4 text-zinc-400" />
          </div>
          <div className="text-2xl font-black text-zinc-900 dark:text-zinc-100">{metrics.infoCount}</div>
          <p className="text-[11px] text-zinc-400 mt-0.5">Standard events</p>
        </div>
      </div>

      {/* Control Toolbar */}
      <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 mb-6 shadow-sm space-y-3">
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-3">
          {/* Search */}
          <div className="relative flex-1 max-w-md">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-400" />
            <input
              type="text"
              placeholder="Search logs by message, payload, or device ID..."
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                setCurrentPage(1);
              }}
              className="w-full pl-10 pr-4 py-2 bg-zinc-50 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 rounded-xl text-xs text-zinc-900 dark:text-zinc-100 placeholder-zinc-400 focus:outline-none focus:ring-2 focus:ring-zinc-900 dark:focus:ring-white transition"
            />
            {search && (
              <button
                onClick={() => setSearch("")}
                className="absolute right-3 top-1/2 -translate-y-1/2 text-zinc-400 hover:text-zinc-600"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            )}
          </div>

          {/* View Mode Switcher + Quick Actions */}
          <div className="flex items-center flex-wrap gap-2">
            {/* View Mode Segmented Switcher */}
            <div className="flex items-center bg-zinc-100 dark:bg-zinc-800 p-1 rounded-xl border border-zinc-200 dark:border-zinc-700">
              <button
                onClick={() => setViewMode("table")}
                className={`flex items-center gap-1.5 px-3 py-1 rounded-lg text-xs font-semibold transition ${
                  viewMode === "table"
                    ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 shadow-sm"
                    : "text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100"
                }`}
                title="Structured Data Table"
              >
                <TableIcon className="w-3.5 h-3.5" />
                Table
              </button>

              <button
                onClick={() => setViewMode("cards")}
                className={`flex items-center gap-1.5 px-3 py-1 rounded-lg text-xs font-semibold transition ${
                  viewMode === "cards"
                    ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 shadow-sm"
                    : "text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100"
                }`}
                title="Structured Cards View"
              >
                <LayoutGrid className="w-3.5 h-3.5" />
                Cards
              </button>

              <button
                onClick={() => setViewMode("terminal")}
                className={`flex items-center gap-1.5 px-3 py-1 rounded-lg text-xs font-semibold transition ${
                  viewMode === "terminal"
                    ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 shadow-sm"
                    : "text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100"
                }`}
                title="Monospace CLI Terminal"
              >
                <Terminal className="w-3.5 h-3.5" />
                Terminal
              </button>
            </div>

            {/* Live Polling Toggle */}
            <button
              onClick={() => setAutoRefresh(!autoRefresh)}
              className={`flex items-center gap-2 px-3 py-1.5 rounded-xl text-xs font-medium border transition ${
                autoRefresh
                  ? "bg-emerald-50 dark:bg-emerald-950/40 border-emerald-300 dark:border-emerald-700 text-emerald-700 dark:text-emerald-400"
                  : "bg-zinc-50 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-400"
              }`}
            >
              {autoRefresh ? (
                <>
                  <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
                  <Pause className="w-3 h-3" />
                  Live (5s)
                </>
              ) : (
                <>
                  <Play className="w-3 h-3" />
                  Paused
                </>
              )}
            </button>

            {/* Manual Refresh */}
            <button
              onClick={() => fetchLogsData()}
              disabled={refreshing}
              className="flex items-center gap-1.5 px-3 py-1.5 bg-zinc-50 dark:bg-zinc-800 hover:bg-zinc-100 dark:hover:bg-zinc-700 border border-zinc-200 dark:border-zinc-700 text-zinc-700 dark:text-zinc-300 rounded-xl text-xs font-medium transition disabled:opacity-50"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${refreshing ? "animate-spin" : ""}`} />
              Refresh
            </button>

            {/* Export JSON */}
            <button
              onClick={handleExportJson}
              disabled={filteredLogs.length === 0}
              className="flex items-center gap-1.5 px-3 py-1.5 bg-zinc-50 dark:bg-zinc-800 hover:bg-zinc-100 dark:hover:bg-zinc-700 border border-zinc-200 dark:border-zinc-700 text-zinc-700 dark:text-zinc-300 rounded-xl text-xs font-medium transition disabled:opacity-50"
            >
              <Download className="w-3.5 h-3.5" />
              Export
            </button>

            {/* Purge Device Logs */}
            {selectedDevice !== "ALL" && (
              <button
                onClick={handleClearDeviceLogs}
                className="flex items-center gap-1.5 px-3 py-1.5 bg-red-50 dark:bg-red-950/40 hover:bg-red-100 dark:hover:bg-red-900/60 border border-red-200 dark:border-red-800 text-red-700 dark:text-red-400 rounded-xl text-xs font-medium transition"
              >
                <Trash2 className="w-3.5 h-3.5" />
                Purge
              </button>
            )}
          </div>
        </div>

        {/* Filter Dropdowns */}
        <div className="flex items-center flex-wrap gap-3 pt-2 border-t border-zinc-100 dark:border-zinc-800/60 text-xs">
          <div className="flex items-center gap-1.5 text-zinc-500 font-medium">
            <SlidersHorizontal className="w-3.5 h-3.5" />
            <span>Filters:</span>
          </div>

          {/* Device Selector */}
          <select
            value={selectedDevice}
            onChange={(e) => {
              setSelectedDevice(e.target.value);
              setCurrentPage(1);
            }}
            className="px-3 py-1.5 bg-zinc-50 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 rounded-lg text-zinc-900 dark:text-zinc-100 text-xs focus:outline-none focus:ring-1 focus:ring-zinc-900 dark:focus:ring-white"
          >
            <option value="ALL">All Fleet Devices</option>
            {devices.map((d) => (
              <option key={d.deviceId} value={d.deviceId}>
                {d.deviceId} {d.deviceName ? `(${d.deviceName})` : ""}
              </option>
            ))}
          </select>

          {/* Level Selector */}
          <select
            value={selectedLevel}
            onChange={(e) => {
              setSelectedLevel(e.target.value);
              setCurrentPage(1);
            }}
            className="px-3 py-1.5 bg-zinc-50 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 rounded-lg text-zinc-900 dark:text-zinc-100 text-xs focus:outline-none focus:ring-1 focus:ring-zinc-900 dark:focus:ring-white"
          >
            <option value="ALL">All Severity Levels</option>
            <option value="INFO">INFO Only</option>
            <option value="WARN">WARN Only</option>
            <option value="ERROR">ERROR Only</option>
            <option value="DEBUG">DEBUG Only</option>
          </select>

          {(selectedDevice !== "ALL" || selectedLevel !== "ALL" || search) && (
            <button
              onClick={() => {
                setSelectedDevice("ALL");
                setSelectedLevel("ALL");
                setSearch("");
                setCurrentPage(1);
              }}
              className="text-xs text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100 underline transition"
            >
              Reset filters
            </button>
          )}

          <div className="ml-auto text-xs text-zinc-400">
            Showing <strong className="text-zinc-700 dark:text-zinc-300">{filteredLogs.length}</strong> logs
          </div>
        </div>
      </div>

      {/* ========================================================= */}
      {/* VIEW MODE 1: STRUCTURED DATA TABLE (DEFAULT)              */}
      {/* ========================================================= */}
      {viewMode === "table" && (
        <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl shadow-sm overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse text-xs">
              <thead>
                <tr className="border-b border-zinc-200 dark:border-zinc-800 bg-zinc-50/75 dark:bg-zinc-900/50 text-zinc-500 dark:text-zinc-400 font-semibold uppercase tracking-wider text-[10px]">
                  <th className="py-3.5 px-4">Timestamp</th>
                  <th className="py-3.5 px-4">Level</th>
                  <th className="py-3.5 px-4">Device & Source</th>
                  <th className="py-3.5 px-4">Message</th>
                  <th className="py-3.5 px-4">Payload</th>
                  <th className="py-3.5 px-4 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                {loading && logs.length === 0 ? (
                  <tr>
                    <td colSpan={6} className="py-20 text-center text-zinc-500">
                      <RefreshCw className="w-6 h-6 animate-spin mx-auto mb-2 text-zinc-400" />
                      Loading logs from DynamoDB...
                    </td>
                  </tr>
                ) : paginatedLogs.length === 0 ? (
                  <tr>
                    <td colSpan={6} className="py-20 text-center text-zinc-500">
                      <TableIcon className="w-8 h-8 mx-auto mb-2 text-zinc-300 dark:text-zinc-700" />
                      <p className="font-semibold text-zinc-700 dark:text-zinc-300">No logs match your filter.</p>
                      <p className="text-zinc-400 text-[11px] mt-1">Adjust your device or severity level filter.</p>
                    </td>
                  </tr>
                ) : (
                  paginatedLogs.map((log) => {
                    const borderLeftColor =
                      log.level === "ERROR"
                        ? "border-l-rose-500"
                        : log.level === "WARN"
                        ? "border-l-amber-500"
                        : log.level === "DEBUG"
                        ? "border-l-purple-500"
                        : "border-l-transparent";

                    return (
                      <tr
                        key={log.id}
                        className={`hover:bg-zinc-50 dark:hover:bg-zinc-800/50 transition border-l-4 ${borderLeftColor}`}
                      >
                        {/* Timestamp */}
                        <td className="py-3 px-4 whitespace-nowrap text-zinc-600 dark:text-zinc-400 font-mono text-[11px]">
                          <div className="flex items-center gap-1.5">
                            <Clock className="w-3.5 h-3.5 text-zinc-400 shrink-0" />
                            <span>{formatDate(log.timestamp)}</span>
                          </div>
                        </td>

                        {/* Severity */}
                        <td className="py-3 px-4 whitespace-nowrap">
                          {getLevelBadge(log.level)}
                        </td>

                        {/* Device & Source */}
                        <td className="py-3 px-4 whitespace-nowrap">
                          <div className="flex flex-col">
                            <span className="font-semibold text-zinc-900 dark:text-zinc-100 font-mono text-[11px]">
                              {log.deviceId}
                            </span>
                            <span className="text-[10px] text-zinc-400">
                              src: {log.source || "hardware"}
                            </span>
                          </div>
                        </td>

                        {/* Message */}
                        <td className="py-3 px-4 max-w-md">
                          <p
                            onClick={() => setActiveJson({ title: `Log Details (${log.deviceId})`, data: log })}
                            className="text-zinc-800 dark:text-zinc-200 line-clamp-2 hover:text-black dark:hover:text-white cursor-pointer transition font-medium"
                          >
                            {log.message}
                          </p>
                        </td>

                        {/* Payload / Details */}
                        <td className="py-3 px-4 whitespace-nowrap">
                          {log.details ? (
                            <button
                              onClick={() => setActiveJson({ title: `Payload: ${log.deviceId}`, data: log.details })}
                              className="px-2.5 py-1 rounded-lg bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-700 dark:text-zinc-300 font-mono text-[11px] flex items-center gap-1.5 transition"
                            >
                              <FileCode2 className="w-3 h-3 text-zinc-500" />
                              View JSON
                            </button>
                          ) : (
                            <span className="text-zinc-400 text-[11px]">None</span>
                          )}
                        </td>

                        {/* Actions */}
                        <td className="py-3 px-4 text-right whitespace-nowrap">
                          <div className="flex items-center justify-end gap-1">
                            <button
                              onClick={() => setActiveJson({ title: `Log Record (${log.deviceId})`, data: log })}
                              className="p-1.5 rounded-lg text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100 hover:bg-zinc-100 dark:hover:bg-zinc-800 transition"
                              title="Inspect full JSON"
                            >
                              <ChevronRight className="w-4 h-4" />
                            </button>
                            <button
                              onClick={() => handleDeleteLog(log)}
                              className="p-1.5 rounded-lg text-zinc-400 hover:text-rose-600 dark:hover:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/40 transition"
                              title="Delete log"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>

          {/* Table Pagination Footer */}
          <div className="p-4 border-t border-zinc-200 dark:border-zinc-800 flex flex-col sm:flex-row items-center justify-between gap-3 text-zinc-500 text-xs">
            <div>
              Showing <strong className="text-zinc-900 dark:text-zinc-100">{paginatedLogs.length}</strong> of{" "}
              <strong className="text-zinc-900 dark:text-zinc-100">{filteredLogs.length}</strong> logs
            </div>

            <Pagination
              currentPage={currentPage}
              totalItems={totalItems}
              pageSize={pageSize}
              onPageChange={setCurrentPage}
              onPageSizeChange={(newSize) => {
                setPageSize(newSize);
                setCurrentPage(1);
              }}
              pageSizeOptions={[10, 25, 50, 100]}
            />
          </div>
        </div>
      )}

      {/* ========================================================= */}
      {/* VIEW MODE 2: STRUCTURED CARDS VIEW                        */}
      {/* ========================================================= */}
      {viewMode === "cards" && (
        <div className="space-y-4">
          {loading && logs.length === 0 ? (
            <div className="py-20 text-center text-zinc-500 bg-white dark:bg-zinc-900 rounded-2xl border border-zinc-200 dark:border-zinc-800">
              <RefreshCw className="w-6 h-6 animate-spin mx-auto mb-2 text-zinc-400" />
              Loading logs from DynamoDB...
            </div>
          ) : paginatedLogs.length === 0 ? (
            <div className="py-20 text-center text-zinc-500 bg-white dark:bg-zinc-900 rounded-2xl border border-zinc-200 dark:border-zinc-800">
              <LayoutGrid className="w-8 h-8 mx-auto mb-2 text-zinc-400" />
              <p className="font-semibold text-zinc-700 dark:text-zinc-300">No logs found.</p>
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
              {paginatedLogs.map((log) => {
                const badgeBorder =
                  log.level === "ERROR"
                    ? "border-rose-200 dark:border-rose-900/60 bg-rose-50/30 dark:bg-rose-950/20"
                    : log.level === "WARN"
                    ? "border-amber-200 dark:border-amber-900/60 bg-amber-50/30 dark:bg-amber-950/20"
                    : "border-zinc-200 dark:border-zinc-800 bg-white dark:bg-zinc-900";

                return (
                  <div
                    key={log.id}
                    className={`border rounded-2xl p-4 shadow-sm flex flex-col justify-between transition hover:shadow-md ${badgeBorder}`}
                  >
                    <div>
                      {/* Card Header */}
                      <div className="flex items-center justify-between gap-2 mb-3">
                        {getLevelBadge(log.level)}
                        <span className="text-[11px] text-zinc-500 font-mono flex items-center gap-1">
                          <Clock className="w-3 h-3 text-zinc-400" />
                          {formatDate(log.timestamp)}
                        </span>
                      </div>

                      {/* Device badge */}
                      <div className="flex items-center gap-2 mb-2">
                        <span className="px-2 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 font-mono text-[11px] font-semibold text-zinc-800 dark:text-zinc-200">
                          {log.deviceId}
                        </span>
                        <span className="text-[10px] text-zinc-400 font-medium">
                          src: {log.source || "hardware"}
                        </span>
                      </div>

                      {/* Log Message */}
                      <p className="text-zinc-900 dark:text-zinc-100 text-xs font-medium mb-3 line-clamp-3">
                        {log.message}
                      </p>
                    </div>

                    {/* Card Footer Actions */}
                    <div className="pt-3 border-t border-zinc-100 dark:border-zinc-800/80 flex items-center justify-between text-xs">
                      {log.details ? (
                        <button
                          onClick={() => setActiveJson({ title: `Payload: ${log.deviceId}`, data: log.details })}
                          className="px-2.5 py-1 rounded-lg bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-700 dark:text-zinc-300 font-mono text-[11px] flex items-center gap-1 transition"
                        >
                          <FileCode2 className="w-3 h-3 text-zinc-500" />
                          Payload
                        </button>
                      ) : (
                        <span className="text-zinc-400 text-[10px]">No details payload</span>
                      )}

                      <div className="flex items-center gap-1">
                        <button
                          onClick={() => setActiveJson({ title: `Log Record (${log.deviceId})`, data: log })}
                          className="p-1 rounded text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100 transition"
                          title="View JSON"
                        >
                          <ChevronRight className="w-4 h-4" />
                        </button>
                        <button
                          onClick={() => handleDeleteLog(log)}
                          className="p-1 rounded text-zinc-400 hover:text-rose-600 transition"
                          title="Delete log"
                        >
                          <Trash2 className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          )}

          {/* Cards Pagination */}
          <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-2xl p-4 flex flex-col sm:flex-row items-center justify-between gap-3 text-zinc-500 text-xs shadow-sm">
            <div>
              Showing <strong className="text-zinc-900 dark:text-zinc-100">{paginatedLogs.length}</strong> of{" "}
              <strong className="text-zinc-900 dark:text-zinc-100">{filteredLogs.length}</strong> logs
            </div>

            <Pagination
              currentPage={currentPage}
              totalItems={totalItems}
              pageSize={pageSize}
              onPageChange={setCurrentPage}
              onPageSizeChange={(newSize) => {
                setPageSize(newSize);
                setCurrentPage(1);
              }}
              pageSizeOptions={[10, 25, 50, 100]}
            />
          </div>
        </div>
      )}

      {/* ========================================================= */}
      {/* VIEW MODE 3: CARBON TERMINAL VIEW                         */}
      {/* ========================================================= */}
      {viewMode === "terminal" && (
        <div className="bg-zinc-950 border border-zinc-800 rounded-2xl shadow-2xl overflow-hidden font-mono text-xs">
          {/* Terminal Header Bar */}
          <div className="h-10 bg-zinc-900/90 border-b border-zinc-800/80 px-4 flex items-center justify-between text-zinc-400 select-none">
            <div className="flex items-center gap-2">
              <div className="flex items-center gap-1.5">
                <span className="w-3 h-3 rounded-full bg-red-500/80 inline-block" />
                <span className="w-3 h-3 rounded-full bg-amber-500/80 inline-block" />
                <span className="w-3 h-3 rounded-full bg-emerald-500/80 inline-block" />
              </div>
              <div className="ml-3 flex items-center gap-1.5 text-zinc-300 font-semibold text-[11px] tracking-wide">
                <Terminal className="w-3.5 h-3.5 text-emerald-400" />
                <span>KitchenOS Terminal Stream</span>
              </div>
            </div>

            <div className="flex items-center gap-3 text-[11px] text-zinc-400">
              <span className="hidden sm:inline">
                Target: <strong className="text-zinc-200">{selectedDevice}</strong>
              </span>
              <span className="w-1 h-1 rounded-full bg-zinc-700" />
              <span>Table: <strong className="text-zinc-200">KitchenOS_Logs</strong></span>
            </div>
          </div>

          {/* Terminal Body */}
          <div className="p-2 sm:p-4 divide-y divide-zinc-900 overflow-x-auto min-h-[360px]">
            {loading && logs.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-20 text-zinc-500 gap-3">
                <RefreshCw className="w-6 h-6 animate-spin text-zinc-400" />
                <p>Connecting to DynamoDB log stream...</p>
              </div>
            ) : paginatedLogs.length === 0 ? (
              <div className="flex flex-col items-center justify-center py-20 text-zinc-500 gap-2">
                <Terminal className="w-8 h-8 text-zinc-700" />
                <p className="text-zinc-400 font-medium">No console logs found.</p>
                <p className="text-[11px] text-zinc-600">
                  {search || selectedDevice !== "ALL" || selectedLevel !== "ALL"
                    ? "Try resetting your active filters."
                    : "Hardware scales publish logs here over MQTT event 'log'."}
                </p>
              </div>
            ) : (
              paginatedLogs.map((log) => (
                <div
                  key={log.id}
                  className="py-2.5 px-3 hover:bg-zinc-900/60 rounded-xl transition flex flex-col md:flex-row md:items-start justify-between gap-3 group"
                >
                  <div className="flex items-start gap-2.5 flex-1 min-w-0">
                    {/* Timestamp */}
                    <span className="text-zinc-500 text-[11px] whitespace-nowrap shrink-0 mt-0.5">
                      {formatDate(log.timestamp)}
                    </span>

                    {/* Level Badge */}
                    <div className="shrink-0">{getLevelBadge(log.level)}</div>

                    {/* Device / Source Tag */}
                    <span className="px-2 py-0.5 rounded bg-zinc-900 border border-zinc-800 text-zinc-300 text-[10px] shrink-0 font-medium">
                      {log.deviceId}
                    </span>

                    {/* Log Message */}
                    <span
                      onClick={() => setActiveJson({ title: `Log Details (${log.deviceId})`, data: log })}
                      className="text-zinc-200 break-words hover:text-white cursor-pointer transition select-text flex-1"
                    >
                      {log.message}
                    </span>
                  </div>

                  {/* Right Actions */}
                  <div className="flex items-center gap-2 shrink-0 md:opacity-0 group-hover:opacity-100 transition">
                    {log.details && (
                      <button
                        onClick={() => setActiveJson({ title: `Log Details (${log.deviceId})`, data: log })}
                        className="px-2 py-1 rounded bg-zinc-800/80 hover:bg-zinc-700 text-zinc-300 text-[10px] font-semibold flex items-center gap-1 transition"
                      >
                        JSON
                        <ChevronRight className="w-3 h-3" />
                      </button>
                    )}

                    <button
                      onClick={() => handleDeleteLog(log)}
                      className="p-1 rounded text-zinc-500 hover:text-red-400 hover:bg-red-950/40 transition"
                      title="Delete log record"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>
              ))
            )}
          </div>

          {/* Terminal Footer with Pagination */}
          <div className="bg-zinc-900/60 border-t border-zinc-900 px-4 py-3 flex flex-col sm:flex-row items-center justify-between gap-3 text-zinc-400 text-xs">
            <div>
              Showing <strong className="text-zinc-200">{paginatedLogs.length}</strong> of{" "}
              <strong className="text-zinc-200">{filteredLogs.length}</strong> logs
            </div>

            <Pagination
              currentPage={currentPage}
              totalItems={totalItems}
              pageSize={pageSize}
              onPageChange={setCurrentPage}
              onPageSizeChange={(newSize) => {
                setPageSize(newSize);
                setCurrentPage(1);
              }}
              pageSizeOptions={[10, 25, 50, 100]}
            />
          </div>
        </div>
      )}

      {/* JSON Inspector Modal */}
      {activeJson && (
        <JsonModal
          isOpen={!!activeJson}
          onClose={() => setActiveJson(null)}
          title={activeJson.title}
          data={activeJson.data}
          readOnly={true}
        />
      )}

      {/* Custom Confirmation Modal */}
      <ConfirmModal
        isOpen={confirmModal.isOpen}
        onClose={() => setConfirmModal((prev) => ({ ...prev, isOpen: false }))}
        onConfirm={async () => {
          await confirmModal.action();
          setConfirmModal((prev) => ({ ...prev, isOpen: false }));
        }}
        title={confirmModal.title}
        description={confirmModal.description}
        confirmText={confirmModal.confirmText}
        variant="danger"
      />
    </PageContainer>
  );
}
