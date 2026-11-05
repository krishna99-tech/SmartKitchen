"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { getDevices, sendDeviceCommand, unpairDevice } from "@/lib/actions/devices";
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
  Sparkles
} from "lucide-react";

export default function DevicesPage() {
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [selectedDevice, setSelectedDevice] = useState<DeviceItem | null>(null);
  const [actionMessage, setActionMessage] = useState<string | null>(null);
  const [busyAction, setBusyAction] = useState(false);

  useEffect(() => {
    loadDevices();
  }, []);

  async function loadDevices() {
    setLoading(true);
    const res = await getDevices();
    setDevices(res.devices);
    if (res.devices.length > 0 && !selectedDevice) {
      setSelectedDevice(res.devices[0]);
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
    setActionMessage(`Device ${deviceId} has been reset to factory unbonded state.`);
  }

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Hardware Fleet Management"
        subtitle="Manage ESP32 Dual-Node Base stations, calibration factors, and remote diagnostics"
      />

      <main className="p-8 space-y-6 flex-1">
        {actionMessage && (
          <div className="p-4 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs flex items-center justify-between">
            <div className="flex items-center gap-2">
              <CheckCircle className="w-4 h-4" />
              <span>{actionMessage}</span>
            </div>
            <button onClick={() => setActionMessage(null)} className="text-emerald-500 hover:text-emerald-300">
              Dismiss
            </button>
          </div>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
          {/* Device List */}
          <div className="lg:col-span-1 space-y-3">
            <h3 className="text-sm font-semibold text-white">Registered Fleet ({devices.length})</h3>
            <div className="space-y-3">
              {devices.map((device) => {
                const isSelected = selectedDevice?.deviceId === device.deviceId;
                return (
                  <div
                    key={device.deviceId}
                    onClick={() => setSelectedDevice(device)}
                    className={`p-4 rounded-xl border transition cursor-pointer flex flex-col gap-2 ${
                      isSelected
                        ? "bg-zinc-900 border-emerald-500/50 shadow-lg shadow-emerald-950/20"
                        : "bg-zinc-950/60 border-zinc-800 hover:border-zinc-700"
                    }`}
                  >
                    <div className="flex items-center justify-between">
                      <span className="font-semibold text-sm text-white truncate">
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

                    <div className="text-xs font-mono text-zinc-400 truncate">{device.deviceId}</div>

                    <div className="flex items-center justify-between text-xs text-zinc-500 pt-2 border-t border-zinc-800/80">
                      <span className="flex items-center gap-1 font-mono">
                        <Wifi className="w-3 h-3 text-zinc-400" />
                        {device.wifiSsid || "N/A"}
                      </span>
                      <span className="flex items-center gap-1 font-mono">
                        <Battery className="w-3 h-3 text-zinc-400" />
                        {device.batteryPercent ? `${device.batteryPercent}%` : "Mains"}
                      </span>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Selected Device Details & Command Console */}
          {selectedDevice ? (
            <div className="lg:col-span-2 space-y-6">
              {/* Device Overview Card */}
              <div className="p-6 rounded-2xl bg-zinc-900/40 border border-zinc-800 space-y-5">
                <div className="flex items-center justify-between">
                  <div>
                    <h3 className="text-lg font-bold text-white">{selectedDevice.deviceName || selectedDevice.deviceId}</h3>
                    <p className="text-xs text-zinc-400 font-mono mt-0.5">Device ID: {selectedDevice.deviceId}</p>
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

                <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 text-xs pt-3 border-t border-zinc-800">
                  <div>
                    <p className="text-zinc-500 font-medium">Assigned User</p>
                    <p className="text-zinc-200 font-mono mt-1">{selectedDevice.userId || "Unassigned"}</p>
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">Firmware Version</p>
                    <p className="text-zinc-200 font-mono mt-1">{selectedDevice.firmwareVersion || "v3.4.1"}</p>
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">IP Address</p>
                    <p className="text-zinc-200 font-mono mt-1">{selectedDevice.ipAddress || "192.168.1.142"}</p>
                  </div>
                  <div>
                    <p className="text-zinc-500 font-medium">Last Telemetry Ping</p>
                    <p className="text-zinc-200 font-mono mt-1">{formatDate(selectedDevice.lastSeen)}</p>
                  </div>
                </div>

                {/* Remote Hardware Command Buttons */}
                <div className="pt-4 border-t border-zinc-800 flex flex-wrap gap-3">
                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "buzzer")}
                    disabled={busyAction}
                    className="px-4 py-2 rounded-xl bg-zinc-800 hover:bg-zinc-700 text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                  >
                    <Volume2 className="w-4 h-4 text-emerald-400" />
                    Trigger Buzzer (MLT-8530 PWM)
                  </button>

                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "tare")}
                    disabled={busyAction}
                    className="px-4 py-2 rounded-xl bg-zinc-800 hover:bg-zinc-700 text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                  >
                    <RotateCcw className="w-4 h-4 text-blue-400" />
                    Zero Tare All Scales
                  </button>

                  <button
                    onClick={() => handleCommand(selectedDevice.deviceId, "reboot")}
                    disabled={busyAction}
                    className="px-4 py-2 rounded-xl bg-zinc-800 hover:bg-zinc-700 text-zinc-200 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50"
                  >
                    <Cpu className="w-4 h-4 text-amber-400" />
                    Soft Reboot Node B
                  </button>

                  <button
                    onClick={() => handleUnpair(selectedDevice.deviceId)}
                    disabled={busyAction}
                    className="px-4 py-2 rounded-xl bg-rose-500/10 hover:bg-rose-500/20 border border-rose-500/20 text-rose-400 text-xs font-semibold flex items-center gap-2 transition disabled:opacity-50 ml-auto"
                  >
                    <Unlink className="w-4 h-4" />
                    Factory Unpair
                  </button>
                </div>
              </div>

              {/* 6-Scale Load Cell Calibration Factors */}
              <div className="p-6 rounded-2xl bg-zinc-900/40 border border-zinc-800 space-y-4">
                <div className="flex items-center justify-between">
                  <div>
                    <h4 className="text-sm font-bold text-white">6-Channel HX711 Load Cell Calibration Factors</h4>
                    <p className="text-xs text-zinc-400">Values stored in Node A/B EEPROM (Default: 197.85)</p>
                  </div>
                  <Badge variant="info">HX711 Array</Badge>
                </div>

                <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-6 gap-3">
                  {(selectedDevice.calibrationFactors || [197.85, 197.85, 197.85, 197.85, 197.85, 197.85]).map(
                    (factor, idx) => (
                      <div
                        key={idx}
                        className="p-3.5 rounded-xl bg-zinc-950 border border-zinc-800/80 text-center"
                      >
                        <p className="text-[11px] font-mono text-zinc-500">Scale #{idx + 1}</p>
                        <p className="text-sm font-bold text-emerald-400 font-mono mt-1">{factor.toFixed(2)}</p>
                      </div>
                    )
                  )}
                </div>
              </div>
            </div>
          ) : (
            <div className="lg:col-span-2 p-12 rounded-2xl border border-zinc-800 flex items-center justify-center text-zinc-500 text-sm">
              Select a device from the fleet list to view details
            </div>
          )}
        </div>
      </main>
    </div>
  );
}

