"use client";

import { useState, useEffect, useRef } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { getDevices } from "@/lib/actions/devices";
import { getUserDirectory, UserDirectoryMap } from "@/lib/actions/users";
import { DeviceItem } from "@/lib/types";
import { 
  QrCode, 
  Download, 
  Printer, 
  Copy, 
  Check, 
  RefreshCw, 
  Cpu, 
  Search, 
  Plus, 
  Sliders, 
  ExternalLink,
  ShieldCheck,
  Sparkles
} from "lucide-react";
import QRCode from "qrcode";

export default function QrProvisioningPage() {
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [userDirectory, setUserDirectory] = useState<UserDirectoryMap>({});
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [copied, setCopied] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);

  // Inspector State
  const [selectedDeviceId, setSelectedDeviceId] = useState<string>("KitchenOS-A1B2C3D4E5F6");
  const [dataCount, setDataCount] = useState<number>(1);
  const [qrDataUrl, setQrDataUrl] = useState<string>("");
  const [generating, setGenerating] = useState(false);

  // Batch QR data map for fleet cards
  const [batchQrMap, setBatchQrMap] = useState<Record<string, string>>({});

  useEffect(() => {
    loadData();
  }, []);

  async function loadData() {
    setLoading(true);
    try {
      const [devRes, userDir] = await Promise.all([
        getDevices(),
        getUserDirectory(),
      ]);
      const list = devRes.devices || [];
      setDevices(list);
      if (userDir) setUserDirectory(userDir);

      if (list.length > 0) {
        setSelectedDeviceId(list[0].deviceId);
        setDataCount(list[0].scaleCount || 1);
      }
    } catch (e) {
      console.error("Failed to load devices for QR page:", e);
    } finally {
      setLoading(false);
    }
  }

  // Generate Inspector QR Code when deviceId or dataCount changes
  useEffect(() => {
    generateInspectorQr();
  }, [selectedDeviceId, dataCount]);

  // Generate batch QR codes for fleet devices
  useEffect(() => {
    if (devices.length === 0) return;

    let isMounted = true;
    async function generateBatch() {
      const map: Record<string, string> = {};
      for (const dev of devices) {
        const payload = JSON.stringify({
          deviceId: dev.deviceId,
          dataCount: dev.scaleCount || 1,
        });
        try {
          const url = await QRCode.toDataURL(payload, {
            width: 180,
            margin: 1,
            errorCorrectionLevel: "M",
            color: { dark: "#000000", light: "#ffffff" },
          });
          map[dev.deviceId] = url;
        } catch (err) {
          console.error("Batch QR generate error:", err);
        }
      }
      if (isMounted) setBatchQrMap(map);
    }
    generateBatch();
    return () => { isMounted = false; };
  }, [devices]);

  async function generateInspectorQr() {
    if (!selectedDeviceId) return;
    setGenerating(true);
    const payload = JSON.stringify({
      deviceId: selectedDeviceId.trim(),
      dataCount: Number(dataCount) || 1,
    });
    try {
      const url = await QRCode.toDataURL(payload, {
        width: 360,
        margin: 2,
        errorCorrectionLevel: "H",
        color: { dark: "#000000", light: "#ffffff" },
      });
      setQrDataUrl(url);
    } catch (err) {
      console.error("QR Generation error:", err);
    } finally {
      setGenerating(false);
    }
  }

  const jsonPayload = JSON.stringify(
    {
      deviceId: selectedDeviceId.trim(),
      dataCount: Number(dataCount) || 1,
    },
    null,
    2
  );

  const handleCopyJson = () => {
    navigator.clipboard.writeText(jsonPayload);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const handleDownload = (id: string, url: string) => {
    const a = document.createElement("a");
    a.href = url;
    a.download = `${id}-qr-badge.png`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
  };

  const handlePrint = () => {
    window.print();
  };

  const filteredDevices = devices.filter((d) => {
    const userInfo = d.userId ? userDirectory[d.userId] : null;
    return (
      d.deviceId.toLowerCase().includes(search.toLowerCase()) ||
      (d.deviceName || "").toLowerCase().includes(search.toLowerCase()) ||
      (userInfo?.name || "").toLowerCase().includes(search.toLowerCase()) ||
      (userInfo?.email || "").toLowerCase().includes(search.toLowerCase())
    );
  });

  const selectedDeviceObj = devices.find((d) => d.deviceId === selectedDeviceId);
  const selectedUserInfo = selectedDeviceObj?.userId ? userDirectory[selectedDeviceObj.userId] : null;

  return (
    <PageContainer
      title="Hardware QR Provisioning Hub"
      subtitle="Generate, customize, and print high-contrast pairing QR badges for mobile app onboarding"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      actions={
        <div className="flex items-center gap-2">
          <button
            onClick={handlePrint}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:hover:bg-zinc-700 text-zinc-900 dark:text-white text-xs font-semibold transition cursor-pointer"
          >
            <Printer className="w-3.5 h-3.5" />
            <span>Print Label Sheet</span>
          </button>
          <button
            onClick={loadData}
            disabled={loading}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
            <span>Refresh Fleet</span>
          </button>
        </div>
      }
    >
      <div className="space-y-8">
        {/* Top Split Section: Controls & Live QR Badge Inspector */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          {/* Left Form: Parameters & Payload (6 Cols) */}
          <div className="lg:col-span-6 space-y-5">
            <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
              <div className="flex items-center justify-between">
                <div>
                  <h3 className="text-base font-bold text-zinc-900 dark:text-white flex items-center gap-2">
                    <QrCode className="w-4 h-4 text-emerald-500" />
                    <span>Pairing Payload Configuration</span>
                  </h3>
                  <p className="text-xs text-zinc-500 mt-0.5">
                    Configure the exact JSON scanned by the Flutter app QR pairing camera
                  </p>
                </div>
                <span className="text-[10px] font-mono font-bold uppercase tracking-wider text-emerald-600 dark:text-emerald-400 bg-emerald-500/10 px-2.5 py-1 rounded-full border border-emerald-500/20">
                  Standard Format
                </span>
              </div>

              {/* Device ID Input */}
              <div className="space-y-1.5">
                <label className="text-xs font-semibold text-zinc-700 dark:text-zinc-300 flex items-center justify-between">
                  <span>Device ID (AWS IoT Thing Name)</span>
                  {selectedDeviceObj && (
                    <span className="text-[11px] text-emerald-500 font-mono font-normal">
                      ✓ Registered in Fleet
                    </span>
                  )}
                </label>
                <div className="relative">
                  <input
                    type="text"
                    value={selectedDeviceId}
                    onChange={(e) => setSelectedDeviceId(e.target.value)}
                    placeholder="e.g. KitchenOS-A1B2C3D4E5F6"
                    className="w-full px-4 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs font-mono text-zinc-900 dark:text-white focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                  />
                </div>
              </div>

              {/* Quick Fleet Selection Pills */}
              {devices.length > 0 && (
                <div className="space-y-1.5">
                  <span className="text-[11px] text-zinc-500 font-medium block">
                    Quick-select from live AWS IoT fleet:
                  </span>
                  <div className="flex flex-wrap gap-1.5 max-h-28 overflow-y-auto pt-0.5">
                    {devices.map((d) => {
                      const isSel = d.deviceId === selectedDeviceId;
                      return (
                        <button
                          key={d.deviceId}
                          type="button"
                          onClick={() => {
                            setSelectedDeviceId(d.deviceId);
                            setDataCount(d.scaleCount || 1);
                          }}
                          className={`px-2.5 py-1 rounded-lg text-xs font-mono font-medium transition cursor-pointer flex items-center gap-1.5 ${
                            isSel
                              ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-sm"
                              : "bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
                          }`}
                        >
                          <span className={`w-1.5 h-1.5 rounded-full ${d.status === "ONLINE" ? "bg-emerald-500" : "bg-zinc-400"}`} />
                          <span>{d.deviceId}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}

              {/* DataCount Stepper */}
              <div className="space-y-1.5 pt-2 border-t border-zinc-100 dark:border-zinc-800/80">
                <div className="flex items-center justify-between">
                  <div>
                    <label className="text-xs font-semibold text-zinc-700 dark:text-zinc-300 block">
                      Scale Channel Count (<code className="text-emerald-500">dataCount</code>)
                    </label>
                    <p className="text-[11px] text-zinc-500">
                      Default is 1 (app allows stepping $N+1$ up to 6 load cells)
                    </p>
                  </div>
                  <div className="flex items-center gap-2 bg-zinc-100 dark:bg-zinc-800 p-1 rounded-xl border border-zinc-200 dark:border-zinc-700">
                    <button
                      type="button"
                      disabled={dataCount <= 1}
                      onClick={() => setDataCount((c) => Math.max(1, c - 1))}
                      className="w-7 h-7 rounded-lg bg-white dark:bg-zinc-900 text-zinc-800 dark:text-zinc-200 font-bold text-xs flex items-center justify-center hover:bg-zinc-200 dark:hover:bg-zinc-700 disabled:opacity-30 transition cursor-pointer"
                    >
                      -
                    </button>
                    <span className="w-8 text-center font-mono font-bold text-xs text-zinc-900 dark:text-white">
                      {dataCount}
                    </span>
                    <button
                      type="button"
                      disabled={dataCount >= 6}
                      onClick={() => setDataCount((c) => Math.min(6, c + 1))}
                      className="w-7 h-7 rounded-lg bg-white dark:bg-zinc-900 text-zinc-800 dark:text-zinc-200 font-bold text-xs flex items-center justify-center hover:bg-zinc-200 dark:hover:bg-zinc-700 disabled:opacity-30 transition cursor-pointer"
                    >
                      +
                    </button>
                  </div>
                </div>
              </div>

              {/* JSON Payload Preview Box */}
              <div className="space-y-1.5 pt-2 border-t border-zinc-100 dark:border-zinc-800/80">
                <div className="flex items-center justify-between">
                  <span className="text-[11px] font-mono text-zinc-500 uppercase tracking-wider">
                    Generated QR JSON String
                  </span>
                  <button
                    type="button"
                    onClick={handleCopyJson}
                    className="text-xs text-zinc-500 hover:text-zinc-900 dark:hover:text-white flex items-center gap-1 font-mono transition cursor-pointer"
                  >
                    {copied ? <Check className="w-3.5 h-3.5 text-emerald-500" /> : <Copy className="w-3.5 h-3.5" />}
                    <span>{copied ? "Copied" : "Copy Payload"}</span>
                  </button>
                </div>
                <div className="p-3.5 rounded-xl bg-zinc-950 border border-zinc-800 text-emerald-400 font-mono text-xs overflow-x-auto">
                  <pre className="whitespace-pre">{jsonPayload}</pre>
                </div>
              </div>

              {/* Assigned User Resolution Banner */}
              {selectedUserInfo && (
                <div className="p-3.5 rounded-xl bg-emerald-500/10 border border-emerald-500/20 flex items-center justify-between text-xs">
                  <div>
                    <span className="text-zinc-500 block text-[10px] uppercase font-mono tracking-wider">
                      Paired Account
                    </span>
                    <span className="font-bold text-zinc-900 dark:text-white">
                      {selectedUserInfo.name}
                    </span>
                    <span className="text-zinc-400 font-mono ml-2 text-[11px]">
                      ({selectedUserInfo.email})
                    </span>
                  </div>
                  <Badge variant="success">Paired</Badge>
                </div>
              )}
            </div>
          </div>

          {/* Right Card: High-Contrast QR Code Physical Badge (6 Cols) */}
          <div className="lg:col-span-6 flex flex-col items-center">
            <div className="w-full max-w-md p-6 rounded-3xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 shadow-xl flex flex-col items-center text-center space-y-5 print:shadow-none print:border-black">
              {/* Badge Brand Header */}
              <div className="w-full flex items-center justify-between pb-3 border-b border-zinc-100 dark:border-zinc-800">
                <div className="flex items-center gap-2">
                  <div className="w-6 h-6 rounded-lg bg-zinc-900 text-white dark:bg-white dark:text-black flex items-center justify-center font-bold text-[10px]">
                    K
                  </div>
                  <span className="text-xs font-bold tracking-tight text-zinc-900 dark:text-white">
                    KitchenOS Device Badge
                  </span>
                </div>
                <span className="text-[10px] font-mono uppercase tracking-wider text-zinc-500 bg-zinc-100 dark:bg-zinc-800 px-2 py-0.5 rounded">
                  Dual-Node ESP32
                </span>
              </div>

              {/* High-Contrast White Background Target Box for Reliable Camera Scanner Framing */}
              <div className="relative p-5 rounded-2xl bg-white border-2 border-zinc-900 shadow-inner flex flex-col items-center justify-center">
                {/* Visual Viewfinder Corner Crosshairs */}
                <div className="absolute top-2 left-2 w-3.5 h-3.5 border-t-2 border-l-2 border-zinc-800 rounded-tl-sm pointer-events-none" />
                <div className="absolute top-2 right-2 w-3.5 h-3.5 border-t-2 border-r-2 border-zinc-800 rounded-tr-sm pointer-events-none" />
                <div className="absolute bottom-2 left-2 w-3.5 h-3.5 border-b-2 border-l-2 border-zinc-800 rounded-bl-sm pointer-events-none" />
                <div className="absolute bottom-2 right-2 w-3.5 h-3.5 border-b-2 border-r-2 border-zinc-800 rounded-br-sm pointer-events-none" />

                {qrDataUrl ? (
                  <img
                    src={qrDataUrl}
                    alt={`QR Code for ${selectedDeviceId}`}
                    className="w-56 h-56 object-contain"
                  />
                ) : (
                  <div className="w-56 h-56 flex items-center justify-center text-zinc-400 text-xs">
                    <RefreshCw className="w-6 h-6 animate-spin text-zinc-400" />
                  </div>
                )}
              </div>

              {/* Printable Typography & Metadata */}
              <div className="w-full space-y-1">
                <div className="text-base font-extrabold font-mono tracking-tight text-zinc-900 dark:text-white break-all">
                  {selectedDeviceId}
                </div>
                <p className="text-xs text-zinc-500 font-sans">
                  Configured Scale Channels: <strong className="text-zinc-800 dark:text-zinc-200">{dataCount} Load Cells</strong>
                </p>
                <p className="text-[11px] text-zinc-400 pt-1">
                  Point the KitchenOS mobile app scanner directly inside the frame to pair
                </p>
              </div>

              {/* Action Buttons */}
              <div className="w-full pt-3 border-t border-zinc-100 dark:border-zinc-800 flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => handleDownload(selectedDeviceId, qrDataUrl)}
                  disabled={!qrDataUrl}
                  className="flex-1 py-2.5 rounded-xl bg-zinc-900 hover:bg-zinc-800 text-white dark:bg-white dark:text-black dark:hover:bg-zinc-200 text-xs font-semibold flex items-center justify-center gap-2 transition cursor-pointer disabled:opacity-50"
                >
                  <Download className="w-4 h-4" />
                  <span>Download Badge</span>
                </button>
                <button
                  type="button"
                  onClick={handlePrint}
                  className="px-4 py-2.5 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:hover:bg-zinc-700 text-zinc-800 dark:text-zinc-200 text-xs font-semibold flex items-center justify-center gap-2 transition cursor-pointer"
                >
                  <Printer className="w-4 h-4" />
                  <span>Print</span>
                </button>
              </div>
            </div>
          </div>
        </div>

        {/* Bottom Section: Fleet QR Code Gallery Grid */}
        <div className="space-y-4 pt-4 border-t border-zinc-200 dark:border-zinc-800">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
            <div>
              <h3 className="text-base font-bold text-zinc-900 dark:text-white">
                All Registered Fleet Devices ({devices.length})
              </h3>
              <p className="text-xs text-zinc-500">
                Live pairing QR codes for every device registered in your AWS IoT Core registry
              </p>
            </div>

            <div className="relative w-full sm:w-72">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Filter by device ID, user..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="w-full pl-10 pr-4 py-2 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
              />
            </div>
          </div>

          {loading ? (
            <div className="p-12 text-center text-xs text-zinc-500">
              <RefreshCw className="w-6 h-6 animate-spin mx-auto mb-2 text-zinc-400" />
              Loading AWS IoT fleet devices...
            </div>
          ) : filteredDevices.length === 0 ? (
            <div className="p-12 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 text-center text-xs text-zinc-500">
              No matching fleet devices found.
            </div>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
              {filteredDevices.map((device) => {
                const qrUrl = batchQrMap[device.deviceId];
                const isSelected = device.deviceId === selectedDeviceId;
                const user = device.userId ? userDirectory[device.userId] : null;

                return (
                  <div
                    key={device.deviceId}
                    onClick={() => {
                      setSelectedDeviceId(device.deviceId);
                      setDataCount(device.scaleCount || 1);
                    }}
                    className={`p-4 rounded-2xl border transition cursor-pointer flex flex-col justify-between space-y-3 group ${
                      isSelected
                        ? "bg-white dark:bg-zinc-900 border-zinc-900 dark:border-white ring-2 ring-zinc-900/10 dark:ring-white/10 shadow-md"
                        : "bg-white dark:bg-zinc-950/60 border-zinc-200 dark:border-zinc-800 hover:border-zinc-400 dark:hover:border-zinc-700"
                    }`}
                  >
                    <div className="flex items-center justify-between">
                      <Badge variant={device.status === "ONLINE" ? "success" : "neutral"}>
                        {device.status}
                      </Badge>
                      <span className="text-[11px] font-mono text-zinc-500">
                        {device.scaleCount} Scales
                      </span>
                    </div>

                    {/* QR Preview Thumbnail */}
                    <div className="p-3 rounded-xl bg-white border border-zinc-200 flex items-center justify-center shadow-inner">
                      {qrUrl ? (
                        <img
                          src={qrUrl}
                          alt={device.deviceId}
                          className="w-32 h-32 object-contain"
                        />
                      ) : (
                        <div className="w-32 h-32 flex items-center justify-center text-xs text-zinc-400">
                          <RefreshCw className="w-4 h-4 animate-spin" />
                        </div>
                      )}
                    </div>

                    <div className="space-y-0.5 pt-1">
                      <span className="font-bold text-xs font-mono text-zinc-900 dark:text-white truncate block">
                        {device.deviceId}
                      </span>
                      {user ? (
                        <p className="text-[11px] text-emerald-600 dark:text-emerald-400 font-medium truncate">
                          👤 {user.name}
                        </p>
                      ) : (
                        <p className="text-[11px] text-zinc-400 font-mono">
                          Unassigned
                        </p>
                      )}
                    </div>

                    <div className="pt-2 border-t border-zinc-100 dark:border-zinc-800/80 flex items-center justify-between text-xs">
                      <button
                        type="button"
                        onClick={(e) => {
                          e.stopPropagation();
                          if (qrUrl) handleDownload(device.deviceId, qrUrl);
                        }}
                        className="text-zinc-500 hover:text-zinc-900 dark:hover:text-white text-[11px] font-medium flex items-center gap-1 transition"
                      >
                        <Download className="w-3 h-3" />
                        <span>PNG</span>
                      </button>
                      <span className="text-[10px] font-mono text-zinc-400">
                        dataCount: {device.scaleCount || 1}
                      </span>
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

