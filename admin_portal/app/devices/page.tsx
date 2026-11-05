"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { getDevices, sendDeviceCommand, unpairDevice, updateCalibrationFactor } from "@/lib/actions/devices";
import { DeviceItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { 
  Cpu, 
  Volume2, 
  RotateCcw, 
  Unlink, 
  Sliders, 
  Wifi, 
  Battery, 
  CheckCircle, 
  AlertCircle,
  Search,
  RefreshCw,
  Edit2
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

  useEffect(() => {
    loadDevices();
  }, []);

  async function loadDevices() {
    setLoading(true);
    const res = await getDevices();
    if (res.error) {
      setError(res.error);
    } else {
      setError(null);
      setDevices(res.devices);
      if (res.devices.length > 0 && !selectedDevice) {
        setSelectedDevice(res.devices[0]);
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

  const filteredDevices = devices.filter((d) =>
    d.deviceId.toLowerCase().includes(search.toLowerCase()) ||
    (d.deviceName || "").toLowerCase().includes(search.toLowerCase()) ||
    (d.userId || "").toLowerCase().includes(search.toLowerCase())
  );

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Hardware Fleet Management"
        subtitle="Live telemetry and commands for ESP32 Dual-Node Bases (KitchenOS_Devices table)"
      />

      <main className="p-8 space-y-6 flex-1">
        {actionMessage && (
          <div className="p-4 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-700 dark:text-emerald-400 text-xs flex items-center justify-between">
            <div className="flex items-center gap-2">
              <CheckCircle className="w-4 h-4" />
              <span>{actionMessage}</span>
            </div>
            <button onClick={() => setActionMessage(null)} className="text-emerald-600 hover:underline">
              Dismiss
            </button>
          </div>
        )}

        {error && (
          <div className="p-4 rounded-xl bg-amber-500/10 border border-amber-500/20 text-amber-700 dark:text-amber-400 text-xs flex items-center gap-2">
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{error}</span>
          </div>
        )}

        {/* Master-Detail Split View */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* Left Master Section (5 Cols): Search & Device List */}
          <div className="lg:col-span-5 space-y-4">
            <div className="relative">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search fleet by device ID, name, user..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500 transition shadow-sm"
              />
            </div>

            <div className="space-y-3">
              {loading ? (
                <div className="p-8 text-center text-xs text-zinc-500">
                  <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-emerald-500" />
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
                  return (
                    <div
                      key={device.deviceId}
                      onClick={() => setSelectedDevice(device)}
                      className={`p-4 rounded-xl border transition cursor-pointer flex flex-col gap-2 ${
                        isSelected
                          ? "bg-white dark:bg-zinc-900 border-emerald-500 ring-2 ring-emerald-500/20 shadow-md"
                          : "bg-white dark:bg-zinc-950/60 border-zinc-200 dark:border-zinc-800 hover:border-zinc-300 dark:hover:border-zinc-700"
                      }`}
                    >
                      <div className="flex items-center justify-between">
                        <span className="font-bold text-sm text-zinc-900 dark:text-white truncate">
                          {device.deviceName || device.deviceId}
                        </span>
                        <Badge
                          variant={
                            device.status === "ONLINE"
                              ? "success"
                              : device.status === "PROVISIONING"
                              ? "warning"
                              : "danger"
                          }
                        >
                          {device.status}
                        </Badge>
                      </div>

                      <div className="text-xs font-mono text-zinc-500 truncate">{device.deviceId}</div>

                      <div className="flex items-center justify-between text-xs text-zinc-400 pt-2 border-t border-zinc-100 dark:border-zinc-800/80 font-mono">
                        <span className="flex items-center gap-1">
                          <Wifi className="w-3 h-3 text-zinc-400" />
                          {device.wifiSsid || "WiFi N/A"}
                        </span>
                        <span className="flex items-center gap-1">
                          <Battery className="w-3 h-3 text-zinc-400" />
                          {device.batteryPercent ? `${device.batteryPercent}%` : "AC Mains"}
                        </span>
                      </div>
                    </div>
                  );
                })
              )}
            </div>
          </div>

          {/* Right Detail Section (7 Cols): Sticky Inspector & Command Console */}
          <div className="lg:col-span-7 sticky top-24 space-y-6">
            {selectedDevice ? (
              <>
                {/* Device Overview Card */}
                <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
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
                      <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                        {selectedDevice.userId || "Unassigned"}
                      </p>
                    </div>
                    <div>
                      <p className="text-zinc-500 font-medium">Firmware</p>
                      <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                        {selectedDevice.firmwareVersion || "v3.4.1"}
                      </p>
                    </div>
                    <div>
                      <p className="text-zinc-500 font-medium">IP Address</p>
                      <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                        {selectedDevice.ipAddress || "Dynamic DHCP"}
                      </p>
                    </div>
                    <div>
                      <p className="text-zinc-500 font-medium">Last Seen</p>
                      <p className="text-zinc-800 dark:text-zinc-200 font-mono mt-1">
                        {formatDate(selectedDevice.lastSeen)}
                      </p>
                    </div>
                  </div>

                  {/* Remote Hardware Control Buttons */}
                  <div className="pt-4 border-t border-zinc-100 dark:border-zinc-800 flex flex-wrap gap-2.5">
                    <button
                      onClick={() => handleCommand(selectedDevice.deviceId, "buzzer")}
                      disabled={busyAction}
                      className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-800 dark:text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                    >
                      <Volume2 className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                      Test Buzzer (MLT-8530 PWM)
                    </button>

                    <button
                      onClick={() => handleCommand(selectedDevice.deviceId, "tare")}
                      disabled={busyAction}
                      className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-800 dark:text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                    >
                      <RotateCcw className="w-4 h-4 text-blue-500" />
                      Zero Tare Scales
                    </button>

                    <button
                      onClick={() => handleCommand(selectedDevice.deviceId, "reboot")}
                      disabled={busyAction}
                      className="px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-800 dark:text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                    >
                      <Cpu className="w-4 h-4 text-amber-500" />
                      Soft Reboot
                    </button>

                    <button
                      onClick={() => handleUnpair(selectedDevice.deviceId)}
                      disabled={busyAction}
                      className="px-3.5 py-2 rounded-xl bg-rose-500/10 hover:bg-rose-500/20 border border-rose-500/20 text-rose-600 dark:text-rose-400 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 ml-auto"
                    >
                      <Unlink className="w-4 h-4" />
                      Unpair Device
                    </button>
                  </div>
                </div>

                {/* 6-Scale Load Cell Calibration Factors */}
                <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
                  <div className="flex items-center justify-between">
                    <div>
                      <h4 className="text-sm font-bold text-zinc-900 dark:text-white">
                        6-Channel Load Cell Calibration Factors
                      </h4>
                      <p className="text-xs text-zinc-500">Stored in ESP32 EEPROM / Flash (Default: 197.85)</p>
                    </div>
                    <Badge variant="info">HX711</Badge>
                  </div>

                  <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
                    {(selectedDevice.calibrationFactors || [197.85, 197.85, 197.85, 197.85, 197.85, 197.85]).map(
                      (factor, idx) => (
                        <div
                          key={idx}
                          className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800/80 text-center relative group"
                        >
                          <p className="text-[11px] font-mono text-zinc-500">Scale #{idx + 1}</p>

                          {editingCal === idx ? (
                            <div className="mt-1 flex items-center justify-center gap-1">
                              <input
                                type="number"
                                step="0.01"
                                value={calValue}
                                onChange={(e) => setCalValue(e.target.value)}
                                className="w-20 px-1.5 py-0.5 text-xs rounded bg-white dark:bg-zinc-900 border border-emerald-500 text-center font-mono focus:outline-none"
                              />
                              <button
                                onClick={() => handleSaveCalibration(idx)}
                                className="px-1.5 py-0.5 rounded bg-emerald-600 text-white text-[10px] font-bold"
                              >
                                Save
                              </button>
                            </div>
                          ) : (
                            <div className="flex items-center justify-center gap-1.5 mt-1">
                              <p className="text-sm font-bold text-emerald-600 dark:text-emerald-400 font-mono">
                                {factor.toFixed(2)}
                              </p>
                              <button
                                onClick={() => {
                                  setEditingCal(idx);
                                  setCalValue(String(factor));
                                }}
                                className="opacity-0 group-hover:opacity-100 text-zinc-400 hover:text-zinc-600 dark:hover:text-zinc-200 transition"
                              >
                                <Edit2 className="w-3 h-3" />
                              </button>
                            </div>
                          )}
                        </div>
                      )
                    )}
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
      </main>
    </div>
  );
}
