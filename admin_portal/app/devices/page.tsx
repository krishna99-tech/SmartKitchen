"use client";

import { useState, useEffect } from "react";
import Link from "next/link";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { getDevices, sendDeviceCommand, unpairDevice, deleteDevice, updateCalibrationFactor, saveDailyReportConfig, sendDailyReportNow } from "@/lib/actions/devices";
import { getUserDirectory, UserDirectoryMap } from "@/lib/actions/users";
import { DeviceItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { 
  Cpu, 
  Volume2, 
  RotateCcw, 
  Unlink, 
  Trash2,
  Wifi, 
  Battery, 
  Search,
  RefreshCw,
  Edit2,
  Scale,
  Mail,
  Send,
  Clock,
  FileSpreadsheet
} from "lucide-react";

export default function DevicesPage() {
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedDevice, setSelectedDevice] = useState<DeviceItem | null>(null);
  const [actionMessage, setActionMessage] = useState<string | null>(null);
  const [busyAction, setBusyAction] = useState(false);
  const [search, setSearch] = useState("");
  const [editingCal, setEditingCal] = useState<number | null>(null);
  const [calValue, setCalValue] = useState("");
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(5);
  const [userDirectory, setUserDirectory] = useState<UserDirectoryMap>({});

  // Daily CSV Report State
  const [reportEmail, setReportEmail] = useState("");
  const [reportEnabled, setReportEnabled] = useState(false);
  const [savingReport, setSavingReport] = useState(false);
  const [sendingReport, setSendingReport] = useState(false);

  useEffect(() => {
    loadDevices();
  }, []);

  // Sync report inputs when selected device changes
  useEffect(() => {
    if (selectedDevice) {
      const initialEmail = selectedDevice.reportEmail || (selectedDevice.userId && userDirectory[selectedDevice.userId]?.email) || "";
      setReportEmail(initialEmail);
      setReportEnabled(selectedDevice.dailyReportEnabled ?? false);
    }
  }, [selectedDevice, userDirectory]);

  async function loadDevices() {
    setLoading(true);
    const [res, userDir] = await Promise.all([
      getDevices(),
      getUserDirectory(),
    ]);
    if (userDir) setUserDirectory(userDir);
    if (res.error) {
      setError(res.error);
    } else {
      setError(null);
      setDevices(res.devices);
      if (res.devices.length > 0 && !selectedDevice) {
        setSelectedDevice(res.devices[0]);
      } else if (selectedDevice) {
        const updated = res.devices.find((d) => d.deviceId === selectedDevice.deviceId);
        if (updated) setSelectedDevice(updated);
      }
    }
    setLoading(false);
  }

  async function handleCommand(deviceId: string, action: "tare" | "buzzer" | "reboot" | "sync") {
    setBusyAction(true);
    setActionMessage(null);
    const res = await sendDeviceCommand(deviceId, action);
    setBusyAction(false);
    if (res.success) {
      setActionMessage(res.message || `Executed ${action}`);
    } else {
      setActionMessage(`Error: ${res.error}`);
    }
    setTimeout(() => setActionMessage(null), 4000);
  }

  async function handleUnpair(deviceId: string) {
    if (!confirm(`Are you sure you want to unpair and factory reset ${deviceId}?`)) return;
    setBusyAction(true);
    await unpairDevice(deviceId);
    await loadDevices();
    setBusyAction(false);
    setActionMessage(`Device ${deviceId} has been reset to factory state.`);
  }

  async function handleDelete(deviceId: string) {
    if (!confirm(`Are you sure you want to PERMANENTLY DELETE ${deviceId} from DynamoDB? All device data and associated inventory will be erased.`)) return;
    setBusyAction(true);
    const res = await deleteDevice(deviceId);
    if (res.success) {
      setActionMessage(`Device ${deviceId} was permanently deleted from DynamoDB.`);
      setSelectedDevice(null);
      await loadDevices();
    } else {
      setActionMessage(`Error deleting device: ${res.error}`);
    }
    setBusyAction(false);
  }

  async function handleSaveCalibration(scaleIndex: number) {
    if (!selectedDevice) return;
    const factor = parseFloat(calValue);
    if (isNaN(factor)) return;

    setBusyAction(true);
    await updateCalibrationFactor(selectedDevice.deviceId, scaleIndex, factor);
    await loadDevices();
    setBusyAction(false);
    setEditingCal(null);
    setActionMessage(`Updated Scale #${scaleIndex + 1} calibration to ${factor}`);
  }

  async function handleSaveReportConfig() {
    if (!selectedDevice) return;
    setSavingReport(true);
    setActionMessage(null);
    const res = await saveDailyReportConfig(selectedDevice.deviceId, reportEmail, reportEnabled);
    setSavingReport(false);
    if (res.success) {
      setActionMessage(res.message || "Daily report preferences saved.");
      await loadDevices();
    } else {
      setError(res.error || "Failed to save daily report config.");
    }
    setTimeout(() => setActionMessage(null), 5000);
  }

  async function handleSendReportNow() {
    if (!selectedDevice) return;
    if (!reportEmail || !reportEmail.includes("@")) {
      setError("Please enter a valid recipient email address first.");
      return;
    }
    setSendingReport(true);
    setActionMessage(null);
    const res = await sendDailyReportNow(selectedDevice.deviceId, reportEmail);
    setSendingReport(false);
    if (res.success) {
      setActionMessage(res.message || `CSV report sent to ${reportEmail}`);
    } else {
      setError(res.error || "Failed to send report email.");
    }
    setTimeout(() => setActionMessage(null), 6000);
  }

  const filteredDevices = devices.filter((d) => {
    const userInfo = d.userId ? userDirectory[d.userId] : null;
    return (
      d.deviceId.toLowerCase().includes(search.toLowerCase()) ||
      (d.deviceName || "").toLowerCase().includes(search.toLowerCase()) ||
      (d.userId || "").toLowerCase().includes(search.toLowerCase()) ||
      (userInfo?.name || "").toLowerCase().includes(search.toLowerCase()) ||
      (userInfo?.email || "").toLowerCase().includes(search.toLowerCase())
    );
  });

  const paginatedDevices = filteredDevices.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  );

  return (
    <PageContainer
      title="Hardware Fleet Management"
      subtitle="Live telemetry and commands for ESP32 Dual-Node Bases (KitchenOS_Devices table)"
      notice={actionMessage}
      onDismissNotice={() => setActionMessage(null)}
      error={error}
      onDismissError={() => setError(null)}
      actions={
        <button
          onClick={loadDevices}
          disabled={loading}
          className="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
          <span>Refresh Fleet</span>
        </button>
      }
    >
      {/* Master-Detail Split View (Responsive: Column on Mobile/Tablet, 2-Col on Desktop) */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 sm:gap-8 items-start">
        {/* Left Master Section (5 Cols): Search & Device List */}
        <div className="lg:col-span-5 space-y-4">
          <div className="relative">
            <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search fleet by device ID, name, user..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
            />
          </div>

          <div className="space-y-3">
            {loading ? (
              <div className="p-8 text-center text-xs text-zinc-500">
                <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-zinc-700 dark:text-zinc-300" />
                Loading fleet from DynamoDB...
              </div>
            ) : filteredDevices.length === 0 ? (
              <div className="p-8 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 text-center text-xs text-zinc-500 space-y-2">
                <Cpu className="w-6 h-6 mx-auto text-zinc-400" />
                <p className="font-semibold text-zinc-700 dark:text-zinc-300">No devices found in KitchenOS_Devices</p>
                <p className="text-[11px]">When an ESP32 provisions via BLE, it registers here automatically.</p>
              </div>
            ) : (
              filteredDevices.map((device) => {
                const isSelected = selectedDevice?.deviceId === device.deviceId;
                const isOnline = device.status === "ONLINE";

                return (
                  <div
                    key={device.deviceId}
                    onClick={() => setSelectedDevice(device)}
                    className={`p-4 rounded-xl border transition cursor-pointer flex flex-col gap-2 ${
                      isSelected
                        ? "bg-white dark:bg-zinc-900 border-zinc-900 dark:border-white ring-2 ring-zinc-900/10 dark:ring-white/10 shadow-md"
                        : "bg-white dark:bg-zinc-950/60 border-zinc-200 dark:border-zinc-800 hover:border-zinc-400 dark:hover:border-zinc-700"
                    }`}
                  >
                    <div className="flex items-center justify-between">
                      <span className="font-bold text-sm text-zinc-900 dark:text-white truncate">
                        {device.deviceName || device.deviceId}
                      </span>
                      <Badge
                        variant={
                          isOnline
                            ? "success"
                            : device.status === "PROVISIONING"
                            ? "warning"
                            : "danger"
                        }
                      >
                        {device.status}
                      </Badge>
                    </div>

                    <div className="flex items-center justify-between text-xs text-zinc-500 font-mono">
                      <span className="truncate">{device.deviceId}</span>
                      <span className="text-[11px] font-sans px-2 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 text-zinc-700 dark:text-zinc-300 font-medium">
                        {device.scaleCount} Scales
                      </span>
                    </div>

                    {device.userId && userDirectory[device.userId] && (
                      <div className="text-[11px] text-emerald-600 dark:text-emerald-400 font-medium truncate flex items-center gap-1.5">
                        <span>👤</span>
                        <span className="font-semibold truncate">{userDirectory[device.userId].name}</span>
                        <span className="text-zinc-400 font-mono text-[10px] truncate">({userDirectory[device.userId].email})</span>
                      </div>
                    )}

                    <div className="flex items-center justify-between text-xs text-zinc-400 pt-2 border-t border-zinc-100 dark:border-zinc-800/80 font-mono">
                      <span className="flex items-center gap-1.5">
                        <span className={`w-2 h-2 rounded-full ${isOnline ? "bg-emerald-500 animate-pulse" : "bg-zinc-400"}`} />
                        {isOnline ? "Active Stream" : "Last Seen: " + formatDate(device.lastSeen)}
                      </span>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </div>

        {/* Right Detail Section (7 Cols): Inspector & Command Console */}
        <div className="lg:col-span-7 lg:sticky lg:top-24 space-y-6">
          {selectedDevice ? (
            <>
              {/* Device Overview Card */}
              <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
                <div className="flex items-center justify-between">
                  <div>
                    <h3 className="text-lg font-bold text-zinc-900 dark:text-white">
                      {selectedDevice.deviceName || selectedDevice.deviceId}
                    </h3>
                    <p className="text-xs text-zinc-500 font-mono mt-0.5">Device ID: {selectedDevice.deviceId}</p>
                  </div>
                  <Badge
                    variant={
                      selectedDevice.status === "ONLINE"
                        ? "success"
                        : selectedDevice.status === "PROVISIONING"
                        ? "warning"
                        : "danger"
                    }
                  >
                    {selectedDevice.status}
                  </Badge>
                </div>

                <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 text-xs pt-3 border-t border-zinc-100 dark:border-zinc-800">
                  <div>
                    <p className="text-zinc-500 font-medium">Assigned User</p>
                    {selectedDevice.userId && userDirectory[selectedDevice.userId] ? (
                      <div className="mt-1 space-y-0.5">
                        <p className="text-zinc-900 dark:text-white font-semibold truncate">
                          {userDirectory[selectedDevice.userId].name}
                        </p>
                        <p className="text-[11px] text-emerald-500 truncate font-mono">
                          {userDirectory[selectedDevice.userId].email}
                        </p>
                        <p className="text-[10px] text-zinc-400 truncate font-mono">
                          UUID: {selectedDevice.userId}
                        </p>
                      </div>
                    ) : (
                      <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1 truncate">
                        {selectedDevice.userId || "Unassigned"}
                      </p>
                    )}
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">Configured Channels</p>
                    <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                      {selectedDevice.scaleCount} Load Cells
                    </p>
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">Firmware</p>
                    <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                      {selectedDevice.firmwareVersion || "v2.0.4-unified"}
                    </p>
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">Last Seen</p>
                    <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1 truncate">
                      {formatDate(selectedDevice.lastSeen)}
                    </p>
                  </div>
                </div>

                {/* Remote Hardware Control Buttons */}
                <div className="pt-4 border-t border-zinc-100 dark:border-zinc-800 flex flex-wrap gap-2.5">
                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "buzzer")}
                    disabled={busyAction}
                    className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-900 dark:text-white text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 cursor-pointer"
                  >
                    <Volume2 className="w-4 h-4 text-zinc-900 dark:text-white" />
                    Test Buzzer (MLT-8530 PWM)
                  </button>

                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "tare")}
                    disabled={busyAction}
                    className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-900 dark:text-white text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 cursor-pointer"
                  >
                    <RotateCcw className="w-4 h-4 text-zinc-900 dark:text-white" />
                    Zero Tare Scales
                  </button>

                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "reboot")}
                    disabled={busyAction}
                    className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-900 dark:text-white text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 cursor-pointer"
                  >
                    <Cpu className="w-4 h-4 text-zinc-900 dark:text-white" />
                    Soft Reboot
                  </button>

                  <button
                    onClick={() => handleUnpair(selectedDevice.deviceId)}
                    disabled={busyAction}
                    className="px-3.5 py-2 rounded-xl bg-amber-500/10 hover:bg-amber-500/20 border border-amber-500/20 text-amber-600 dark:text-amber-400 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 cursor-pointer sm:ml-auto"
                  >
                    <Unlink className="w-4 h-4" />
                    Unpair Device
                  </button>

                  <button
                    onClick={() => handleDelete(selectedDevice.deviceId)}
                    disabled={busyAction}
                    className="px-3.5 py-2 rounded-xl bg-rose-500/10 hover:bg-rose-500/20 border border-rose-500/20 text-rose-600 dark:text-rose-400 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 cursor-pointer"
                  >
                    <Trash2 className="w-4 h-4" />
                    Delete from DynamoDB
                  </button>
                </div>
              </div>

              {/* REAL Configured Scale Channels */}
              <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
                <div className="flex items-center justify-between">
                  <div>
                    <h4 className="text-sm font-bold text-zinc-900 dark:text-white">
                      Configured Scale Channels ({selectedDevice.scaleCount} Channels)
                    </h4>
                    <p className="text-xs text-zinc-500">
                      Real containers configured in DynamoDB and stored in ESP32 flash
                    </p>
                  </div>
                  <Badge variant="neutral">HX711 • {selectedDevice.scaleCount} Scales</Badge>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-3">
                  {Array.from({ length: selectedDevice.scaleCount }).map((_, idx) => {
                    const label = selectedDevice.labels?.[idx];
                    const scaleName = label?.name || `Scale #${idx + 1}`;
                    const factor = selectedDevice.calibrationFactors?.[idx] ?? 197.85;
                    const capacity = label?.capacity ? `${label.capacity}g` : "1000g";
                    const weeklyLimit = label?.weeklyLimit ? `${label.weeklyLimit}g` : "200g";

                    return (
                      <div
                        key={idx}
                        className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800/80 space-y-2 relative group"
                      >
                        <div className="flex items-center justify-between text-xs">
                          <span className="font-mono text-zinc-500">Channel #{idx + 1}</span>
                          <span className="font-bold text-zinc-900 dark:text-white truncate max-w-[120px]">
                            {scaleName}
                          </span>
                        </div>

                        <div className="flex justify-between text-[11px] text-zinc-500 font-mono">
                          <span>Cap: {capacity}</span>
                          <span>Limit: {weeklyLimit}</span>
                        </div>

                        <div className="pt-2 border-t border-zinc-200/60 dark:border-zinc-800/60 flex items-center justify-between text-xs font-mono">
                          <span className="text-[11px] text-zinc-400">Cal Factor:</span>
                          {editingCal === idx ? (
                            <div className="flex items-center gap-1">
                              <input
                                type="number"
                                step="0.01"
                                value={calValue}
                                onChange={(e) => setCalValue(e.target.value)}
                                className="w-16 px-1 py-0.5 text-xs rounded bg-white dark:bg-zinc-900 border border-zinc-900 dark:border-white text-center font-mono focus:outline-none"
                              />
                              <button
                                onClick={() => handleSaveCalibration(idx)}
                                className="px-1.5 py-0.5 rounded bg-zinc-900 text-white dark:bg-white dark:text-black text-[10px] font-bold cursor-pointer"
                              >
                                Save
                              </button>
                            </div>
                          ) : (
                            <div className="flex items-center gap-1.5">
                              <span className="font-bold text-zinc-900 dark:text-white">
                                {Number(factor).toFixed(2)}
                              </span>
                              <button
                                onClick={() => {
                                  setEditingCal(idx);
                                  setCalValue(String(factor));
                                }}
                                className="opacity-0 group-hover:opacity-100 text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition cursor-pointer"
                                title="Edit calibration factor"
                              >
                                <Edit2 className="w-3 h-3" />
                              </button>
                            </div>
                          )}
                        </div>
                      </div>
                    );
                  })}
                </div>
              </div>

              {/* Automated Daily CSV Reports Section */}
              <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-zinc-200/60 dark:border-zinc-800/60 pb-3">
                  <div>
                    <h4 className="text-sm font-bold text-zinc-900 dark:text-white flex items-center gap-2">
                      <Mail className="w-4 h-4 text-emerald-500" />
                      Automated Daily CSV Reports (Amazon SES us-east-1)
                    </h4>
                    <p className="text-xs text-zinc-500 mt-0.5">
                      Generate and email daily consumption, refill, and tare spreadsheets for this appliance
                    </p>
                  </div>
                  <div className="flex items-center gap-2">
                    <Link
                      href="/reports"
                      className="px-2.5 py-1 text-xs font-semibold rounded-lg bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:hover:bg-zinc-700 text-emerald-600 dark:text-emerald-400 flex items-center gap-1.5 transition"
                    >
                      <FileSpreadsheet className="w-3.5 h-3.5" />
                      Reports Center &rarr;
                    </Link>
                    <Badge variant={reportEnabled ? "success" : "neutral"}>
                      {reportEnabled ? "Daily Schedule Active" : "Schedule Inactive"}
                    </Badge>
                  </div>
                </div>

                <div className="space-y-4">
                  {/* Custom Recipient Email Input */}
                  <div>
                    <label className="block text-xs font-semibold text-zinc-700 dark:text-zinc-300 mb-1.5">
                      Custom Recipient Email Address
                    </label>
                    <div className="flex items-center gap-2">
                      <div className="relative flex-1">
                        <input
                          type="email"
                          placeholder="e.g. chef@restaurant.com, manager@kitchen.io"
                          value={reportEmail}
                          onChange={(e) => setReportEmail(e.target.value)}
                          className="w-full px-3.5 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 text-xs font-mono text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:ring-2 focus:ring-emerald-500/20 focus:border-emerald-500"
                        />
                      </div>
                      {selectedDevice.userId && userDirectory[selectedDevice.userId]?.email && (
                        <button
                          type="button"
                          onClick={() => setReportEmail(userDirectory[selectedDevice.userId!].email || "")}
                          className="px-2.5 py-2 text-[11px] rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:hover:bg-zinc-700 text-zinc-600 dark:text-zinc-300 transition cursor-pointer"
                          title="Use owner's login email"
                        >
                          Use Owner Email
                        </button>
                      )}
                    </div>
                  </div>

                  {/* Daily Schedule Toggle */}
                  <div className="flex items-center gap-3 p-3 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800/80">
                    <input
                      type="checkbox"
                      id="dailyScheduleToggle"
                      checked={reportEnabled}
                      onChange={(e) => setReportEnabled(e.target.checked)}
                      className="w-4 h-4 rounded border-zinc-300 text-emerald-600 focus:ring-emerald-500 cursor-pointer"
                    />
                    <label htmlFor="dailyScheduleToggle" className="text-xs text-zinc-700 dark:text-zinc-300 cursor-pointer select-none flex-1">
                      <span className="font-semibold text-zinc-900 dark:text-white">Enable Automated Daily Sending</span>
                      <span className="block text-[11px] text-zinc-500 mt-0.5">
                        EventBridge Cron compiles and emails the .csv every night at 10:00 PM IST (16:30 UTC).
                      </span>
                    </label>
                  </div>

                  {/* Action Buttons: Option 1 (Send CSV Now) & Option 2 (Save Send Later) */}
                  <div className="flex flex-wrap items-center justify-between gap-3 pt-2">
                    <div className="text-[11px] text-zinc-500 font-mono">
                      SES Production Region: <span className="text-emerald-500 font-bold">us-east-1</span>
                    </div>

                    <div className="flex items-center gap-2">
                      {/* Option 1: Send CSV Now */}
                      <button
                        type="button"
                        onClick={handleSendReportNow}
                        disabled={sendingReport || savingReport || !reportEmail}
                        className="px-4 py-2 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:hover:bg-zinc-700 text-zinc-900 dark:text-white border border-zinc-200 dark:border-zinc-700 text-xs font-semibold flex items-center gap-1.5 transition disabled:opacity-50 cursor-pointer"
                        title="Compile today's activity and send immediately via SES us-east-1"
                      >
                        <Send className={`w-3.5 h-3.5 ${sendingReport ? "animate-pulse text-emerald-500" : ""}`} />
                        {sendingReport ? "Sending Report..." : "Send CSV Now"}
                      </button>

                      {/* Option 2: Save & Send Later (Every Day) */}
                      <button
                        type="button"
                        onClick={handleSaveReportConfig}
                        disabled={savingReport || sendingReport}
                        className="px-4 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white shadow-sm text-xs font-semibold flex items-center gap-1.5 transition disabled:opacity-50 cursor-pointer"
                        title="Save custom recipient email and set up automated daily delivery"
                      >
                        <Clock className="w-3.5 h-3.5" />
                        {savingReport ? "Saving..." : "Save & Send Later (Every Day)"}
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            </>
          ) : (
            <div className="p-12 rounded-2xl border border-zinc-200 dark:border-zinc-800 flex items-center justify-center text-zinc-500 text-sm bg-white dark:bg-zinc-900/20">
              Select a device from the left panel to inspect live telemetry
            </div>
          )}
        </div>
      </div>
    </PageContainer>
  );
}
