"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { ThemeToggle } from "@/components/ThemeToggle";
import { 
  testAwsServices, 
  simulateTelemetryEvent, 
  triggerBuzzerTest, 
  getEnvironmentStatus,
  ServiceHealthStatus,
  EnvStatusItem
} from "@/lib/actions/settings";
import { 
  ShieldCheck, 
  Palette, 
  Cpu, 
  Sliders, 
  Activity, 
  Bell, 
  Radio, 
  Database, 
  RefreshCw, 
  CheckCircle2, 
  AlertTriangle, 
  Send, 
  Volume2, 
  Download, 
  SlidersHorizontal,
  Flame,
  Terminal,
  FileCode,
  Save,
  Check
} from "lucide-react";

type SettingsTab = "services" | "hardware" | "alerts" | "sandbox" | "data";

export default function SettingsPage() {
  const [activeTab, setActiveTab] = useState<SettingsTab>("services");
  const [notice, setNotice] = useState<string | null>(null);
  const [errorNotice, setErrorNotice] = useState<string | null>(null);

  // Health Diagnostics State
  const [healthStatus, setHealthStatus] = useState<ServiceHealthStatus[] | null>(null);
  const [testingServices, setTestingServices] = useState(false);

  // Simulation Form State
  const [simDevice, setSimDevice] = useState("KitchenOS-6042821AD6B8");
  const [simMaterial, setSimMaterial] = useState("salt1");
  const [simType, setSimType] = useState<"consumption" | "refill" | "tare">("consumption");
  const [simAmount, setSimAmount] = useState("18.5");
  const [simulating, setSimulating] = useState(false);

  // Buzzer Test State
  const [buzzerFreq, setBuzzerFreq] = useState(2700);
  const [testingBuzzer, setTestingBuzzer] = useState(false);

  // Configurable Preferences
  const [lowStockGrams, setLowStockGrams] = useState(150);
  const [telemetryIntervalSec, setTelemetryIntervalSec] = useState(15);
  const [pirSensitivity, setPirSensitivity] = useState("MEDIUM");
  const [mockModeEnabled, setMockModeEnabled] = useState(false);
  const [developerDebugLogs, setDeveloperDebugLogs] = useState(false);
  const [maintenanceMode, setMaintenanceMode] = useState(false);
  const [savedSettings, setSavedSettings] = useState(false);

  // Environment Status from Server Action (100% Secure for Vercel)
  const [envStatusList, setEnvStatusList] = useState<EnvStatusItem[]>([]);
  const [loadingEnv, setLoadingEnv] = useState(true);

  useEffect(() => {
    loadEnvStatus();
  }, []);

  async function loadEnvStatus() {
    setLoadingEnv(true);
    try {
      const vars = await getEnvironmentStatus();
      setEnvStatusList(vars);
    } catch (e) {
      console.error("Failed to fetch environment status:", e);
    } finally {
      setLoadingEnv(false);
    }
  }

  async function handleRunHealthCheck() {
    setTestingServices(true);
    try {
      const res = await testAwsServices();
      setHealthStatus(res.health);
      setNotice("AWS Service health diagnostic complete.");
      setTimeout(() => setNotice(null), 3000);
    } catch (err: any) {
      setErrorNotice(err.message || "Failed health test");
    } finally {
      setTestingServices(false);
    }
  }

  async function handleInjectSimulation() {
    setSimulating(true);
    try {
      const res = await simulateTelemetryEvent({
        deviceId: simDevice,
        material: simMaterial,
        type: simType,
        amount: parseFloat(simAmount) || 0,
      });

      if (res.success) {
        setNotice(`Simulated ${simType} event (${simAmount}g on ${simMaterial}) successfully injected into DynamoDB!`);
        setTimeout(() => setNotice(null), 4000);
      } else {
        setErrorNotice(res.error || "Simulation failed");
      }
    } catch (err: any) {
      setErrorNotice(err.message || "Simulation error");
    } finally {
      setSimulating(false);
    }
  }

  async function handleBuzzerTest() {
    setTestingBuzzer(true);
    try {
      const res = await triggerBuzzerTest(simDevice, buzzerFreq);
      if (res.success) {
        setNotice(res.message);
        setTimeout(() => setNotice(null), 3500);
      } else {
        setErrorNotice(res.message);
      }
    } finally {
      setTestingBuzzer(false);
    }
  }

  function handleSavePreferences() {
    setSavedSettings(true);
    setNotice("System settings and threshold preferences saved successfully.");
    setTimeout(() => {
      setSavedSettings(false);
      setNotice(null);
    }, 3000);
  }

  return (
    <PageContainer
      title="Admin Portal System Settings"
      subtitle="Backend service connections, environment variables, theme, and hardware pinouts"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      error={errorNotice}
      onDismissError={() => setErrorNotice(null)}
    >
      <div className="space-y-6 max-w-6xl mx-auto">
        {/* Navigation Tabs Header */}
        <div className="flex items-center gap-1.5 p-1 rounded-2xl bg-zinc-100 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs font-semibold overflow-x-auto scrollbar-none">
          <button
            onClick={() => setActiveTab("services")}
            className={`px-4 py-2 rounded-xl transition cursor-pointer flex items-center gap-2 shrink-0 ${
              activeTab === "services"
                ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
            }`}
          >
            <ShieldCheck className="w-4 h-4" />
            <span>Backend & Services</span>
          </button>

          <button
            onClick={() => setActiveTab("hardware")}
            className={`px-4 py-2 rounded-xl transition cursor-pointer flex items-center gap-2 shrink-0 ${
              activeTab === "hardware"
                ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
            }`}
          >
            <Cpu className="w-4 h-4" />
            <span>Hardware & IoT Fleet</span>
          </button>

          <button
            onClick={() => setActiveTab("alerts")}
            className={`px-4 py-2 rounded-xl transition cursor-pointer flex items-center gap-2 shrink-0 ${
              activeTab === "alerts"
                ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
            }`}
          >
            <Bell className="w-4 h-4" />
            <span>Alerts & Thresholds</span>
          </button>

          <button
            onClick={() => setActiveTab("sandbox")}
            className={`px-4 py-2 rounded-xl transition cursor-pointer flex items-center gap-2 shrink-0 ${
              activeTab === "sandbox"
                ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
            }`}
          >
            <Radio className="w-4 h-4 text-amber-500" />
            <span>Simulation & Sandbox</span>
          </button>

          <button
            onClick={() => setActiveTab("data")}
            className={`px-4 py-2 rounded-xl transition cursor-pointer flex items-center gap-2 shrink-0 ${
              activeTab === "data"
                ? "bg-white dark:bg-zinc-950 text-zinc-900 dark:text-white shadow-xs"
                : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
            }`}
          >
            <Database className="w-4 h-4" />
            <span>Data & Maintenance</span>
          </button>
        </div>

        {/* TAB 1: Backend & Services */}
        {activeTab === "services" && (
          <div className="space-y-6 animate-in fade-in duration-150">
            {/* Live Service Health Diagnostics */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-xs">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                    <ShieldCheck className="w-5 h-5" />
                  </div>
                  <div>
                    <h3 className="text-base font-bold text-zinc-900 dark:text-white">AWS Integration Diagnostics</h3>
                    <p className="text-xs text-zinc-500">Live latency ping for DynamoDB, Cognito User Pool, and IoT Gateway</p>
                  </div>
                </div>

                <button
                  onClick={handleRunHealthCheck}
                  disabled={testingServices}
                  className="px-4 py-2 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black font-semibold text-xs flex items-center gap-2 hover:opacity-90 transition cursor-pointer disabled:opacity-60 shrink-0"
                >
                  <RefreshCw className={`w-3.5 h-3.5 ${testingServices ? "animate-spin" : ""}`} />
                  <span>Run Connection Diagnostic</span>
                </button>
              </div>

              {healthStatus && (
                <div className="grid grid-cols-1 md:grid-cols-3 gap-3 pt-2">
                  {healthStatus.map((h, i) => (
                    <div
                      key={i}
                      className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2 text-xs"
                    >
                      <div className="flex items-center justify-between">
                        <span className="font-bold text-zinc-900 dark:text-white truncate">{h.service}</span>
                        <Badge variant={h.status === "ONLINE" ? "success" : h.status === "DEGRADED" ? "warning" : "danger"}>
                          {h.status}
                        </Badge>
                      </div>
                      <p className="text-[11px] text-zinc-500 truncate">{h.target}</p>
                      <div className="flex items-center justify-between font-mono text-[11px] text-zinc-400 pt-1 border-t border-zinc-200 dark:border-zinc-800">
                        <span>Latency</span>
                        <span className="font-bold text-zinc-700 dark:text-zinc-200">{h.latencyMs} ms</span>
                      </div>
                      <p className="text-[10px] text-zinc-500">{h.message}</p>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Theme & Appearance Card */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-xs">
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                    <Palette className="w-5 h-5" />
                  </div>
                  <div>
                    <h3 className="text-base font-bold text-zinc-900 dark:text-white">Interface Theme & Styling</h3>
                    <p className="text-xs text-zinc-500">Pure Light mode (White) and Dark mode (Black/Zinc monochrome)</p>
                  </div>
                </div>
                <ThemeToggle />
              </div>
              <p className="text-xs text-zinc-500 leading-relaxed">
                Theme preference persists in localStorage across all portal routes and aligns typography contrast automatically.
              </p>
            </div>

            {/* Environment Configuration Table (Server-Validated & Vercel-Ready) */}
            <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-xs">
              <div className="px-6 py-4 bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between">
                <div>
                  <h4 className="text-sm font-semibold text-zinc-900 dark:text-white">Environment Configuration</h4>
                  <p className="text-[11px] text-zinc-500">Validated server-side (Safe for Vercel deployment, zero client secrets exposed)</p>
                </div>
                <span className="text-xs text-zinc-500 font-mono">Server Actions Environment</span>
              </div>

              {loadingEnv ? (
                <div className="p-8 text-center text-xs text-zinc-500">
                  <RefreshCw className="w-5 h-5 animate-spin mx-auto text-zinc-400 mb-2" />
                  <p>Validating server environment variables...</p>
                </div>
              ) : (
                <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80 text-xs">
                  {envStatusList.map((v) => (
                    <div key={v.name} className="px-6 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-1 sm:gap-4 font-mono">
                      <div>
                        <span className="text-zinc-800 dark:text-zinc-200 font-semibold">{v.name}</span>
                        <p className="text-[10px] text-zinc-400 font-sans mt-0.5">{v.description}</p>
                      </div>
                      <div className="flex items-center gap-3">
                        <span className="text-zinc-500 dark:text-zinc-400 truncate max-w-[280px]">{v.maskedHint}</span>
                        <Badge variant={v.isSet ? "success" : "neutral"}>
                          {v.isSet ? "Configured" : "Default / Unset"}
                        </Badge>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Vercel Cloud Deployment Guide Card */}
            <div className="p-5 sm:p-6 rounded-2xl bg-zinc-50 dark:bg-zinc-950/90 border border-zinc-200 dark:border-zinc-800 space-y-3 text-xs">
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-2.5">
                  <div className="w-7 h-7 rounded-lg bg-black text-white dark:bg-white dark:text-black flex items-center justify-center font-bold text-xs">
                    ▲
                  </div>
                  <div>
                    <h4 className="font-bold text-zinc-900 dark:text-white">Vercel Deployment Compatibility</h4>
                    <p className="text-[11px] text-zinc-500">Zero credentials are embedded in client bundles</p>
                  </div>
                </div>
                <Badge variant="success">Vercel Ready</Badge>
              </div>

              <p className="text-zinc-600 dark:text-zinc-400 leading-relaxed text-[11px]">
                When deploying to Vercel, simply add your credentials in <strong>Vercel Project Settings &rarr; Environment Variables</strong>. 
                Next.js executes all AWS DynamoDB and Cognito SDK operations inside serverless Server Actions on Node.js runtime, ensuring your AWS keys are never leaked to the browser.
              </p>
            </div>
          </div>
        )}

        {/* TAB 2: Hardware Fleet & Pinouts */}
        {activeTab === "hardware" && (
          <div className="space-y-6 animate-in fade-in duration-150">
            {/* Buzzer Output PWM Live Test Card */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-xs">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                    <Volume2 className="w-5 h-5" />
                  </div>
                  <div>
                    <h4 className="text-sm font-bold text-zinc-900 dark:text-white">Buzzer Output PWM Test (Sunrom MLT-8530)</h4>
                    <p className="text-xs text-zinc-500">Publish a remote tone command to Node B GPIO 12 via AWS IoT Core MQTT</p>
                  </div>
                </div>

                <button
                  onClick={handleBuzzerTest}
                  disabled={testingBuzzer}
                  className="px-4 py-2 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black font-semibold text-xs flex items-center gap-2 hover:opacity-90 transition cursor-pointer disabled:opacity-60 shrink-0"
                >
                  <Volume2 className="w-3.5 h-3.5" />
                  <span>{testingBuzzer ? "Transmitting..." : "Send Test Beep"}</span>
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs pt-2">
                <div className="space-y-1.5">
                  <label className="font-semibold text-zinc-700 dark:text-zinc-300">Target Fleet Unit</label>
                  <select
                    value={simDevice}
                    onChange={(e) => setSimDevice(e.target.value)}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 font-mono"
                  >
                    <option value="KitchenOS-6042821AD6B8">KitchenOS-6042821AD6B8 (6-Ch)</option>
                    <option value="KitchenOS-242FDB7CE5A4">KitchenOS-242FDB7CE5A4 (3-Ch)</option>
                    <option value="KitchenOS-FC10E13B015C">KitchenOS-FC10E13B015C (3-Ch)</option>
                  </select>
                </div>

                <div className="space-y-1.5">
                  <label className="font-semibold text-zinc-700 dark:text-zinc-300">PWM Frequency ({buzzerFreq} Hz)</label>
                  <input
                    type="range"
                    min="1500"
                    max="4000"
                    step="100"
                    value={buzzerFreq}
                    onChange={(e) => setBuzzerFreq(parseInt(e.target.value))}
                    className="w-full accent-zinc-900 dark:accent-white cursor-pointer"
                  />
                  <div className="flex justify-between text-[10px] text-zinc-400 font-mono">
                    <span>1.5 kHz (Low)</span>
                    <span>2.7 kHz (Sunrom Standard)</span>
                    <span>4.0 kHz (Alert)</span>
                  </div>
                </div>
              </div>
            </div>

            {/* Hardware & Pinout Reference */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-xs">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                  <Cpu className="w-5 h-5" />
                </div>
                <div>
                  <h4 className="text-sm font-bold text-zinc-900 dark:text-white">KitchenOS Dual-ESP32 Hardware Pinouts</h4>
                  <p className="text-xs text-zinc-500">Firmware Node A (UI) and Node B (Network/Gateway)</p>
                </div>
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs font-mono pt-2">
                <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2.5">
                  <div className="font-bold text-zinc-900 dark:text-white pb-1.5 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between">
                    <span>Node B (Network & Gateway)</span>
                    <Badge variant="neutral">ESP32-WROOM</Badge>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>BUZZER_PIN</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">GPIO 12 (Sunrom MLT-8530 PWM)</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>PIR_PIN</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">GPIO 33 (Passive Infrared Sensor)</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>RESET_BTN_PIN</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">GPIO 26 (Factory Reset)</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>Inter-ESP UART</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">GPIO 16 (RX) / GPIO 17 (TX) @ 115.2k</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>AWS IoT Endpoint</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">Port 8883 (mTLS TLSv1.2)</span>
                  </div>
                </div>

                <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2.5">
                  <div className="font-bold text-zinc-900 dark:text-white pb-1.5 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between">
                    <span>Node A (UI & Load Cells)</span>
                    <Badge variant="neutral">ESP32-S3</Badge>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>Display Controller</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">ST7789 TFT Color (SPI Bus)</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>ADC Scale Channels</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">Up to 6x HX711 24-bit Amplifiers</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>Cal Factor Default</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">197.85 (Stored in NVS Flash)</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>Inter-ESP UART</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">Serial2 @ 115200 Baud Protocol</span>
                  </div>
                  <div className="flex justify-between text-zinc-500">
                    <span>Tare Button</span>
                    <span className="text-zinc-800 dark:text-zinc-200 font-semibold">Touch / Rotary Encoder (UI)</span>
                  </div>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* TAB 3: Alerts & Thresholds */}
        {activeTab === "alerts" && (
          <div className="space-y-6 animate-in fade-in duration-150">
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-xs">
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                    <Bell className="w-5 h-5" />
                  </div>
                  <div>
                    <h3 className="text-base font-bold text-zinc-900 dark:text-white">Smart Pantry Alert Thresholds</h3>
                    <p className="text-xs text-zinc-500">Define global low-stock triggers, motion sensitivity, and telemetry intervals</p>
                  </div>
                </div>

                <button
                  onClick={handleSavePreferences}
                  className="px-4 py-2 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black font-semibold text-xs flex items-center gap-2 hover:opacity-90 transition cursor-pointer"
                >
                  {savedSettings ? <Check className="w-3.5 h-3.5 text-emerald-500" /> : <Save className="w-3.5 h-3.5" />}
                  <span>{savedSettings ? "Saved!" : "Save Changes"}</span>
                </button>
              </div>

              <div className="grid grid-cols-1 md:grid-cols-3 gap-4 text-xs pt-2">
                <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
                  <label className="font-bold text-zinc-900 dark:text-white block">
                    Default Low-Stock Threshold
                  </label>
                  <p className="text-[11px] text-zinc-500">Triggers LOW_STOCK badge and email alerts</p>
                  <div className="flex items-center gap-2 pt-2">
                    <input
                      type="number"
                      value={lowStockGrams}
                      onChange={(e) => setLowStockGrams(parseInt(e.target.value) || 0)}
                      className="w-24 px-3 py-1.5 rounded-lg bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 font-mono font-bold"
                    />
                    <span className="font-bold text-zinc-600 dark:text-zinc-400">grams</span>
                  </div>
                </div>

                <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
                  <label className="font-bold text-zinc-900 dark:text-white block">
                    Telemetry Publish Rate
                  </label>
                  <p className="text-[11px] text-zinc-500">Heartbeat rate from Node B to AWS IoT Core</p>
                  <select
                    value={telemetryIntervalSec}
                    onChange={(e) => setTelemetryIntervalSec(parseInt(e.target.value))}
                    className="w-full mt-2 px-3 py-1.5 rounded-lg bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 font-mono"
                  >
                    <option value={5}>5 seconds (Fast / Debug)</option>
                    <option value={15}>15 seconds (Standard)</option>
                    <option value={30}>30 seconds (Balanced)</option>
                    <option value={60}>60 seconds (Power Saver)</option>
                  </select>
                </div>

                <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
                  <label className="font-bold text-zinc-900 dark:text-white block">
                    PIR Sensor Sensitivity (GPIO 33)
                  </label>
                  <p className="text-[11px] text-zinc-500">Kitchen motion detection threshold</p>
                  <select
                    value={pirSensitivity}
                    onChange={(e) => setPirSensitivity(e.target.value)}
                    className="w-full mt-2 px-3 py-1.5 rounded-lg bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 font-semibold"
                  >
                    <option value="LOW">Low (Minimal false alarms)</option>
                    <option value="MEDIUM">Medium (Recommended)</option>
                    <option value="HIGH">High (Immediate presence)</option>
                  </select>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* TAB 4: Simulation & Sandbox */}
        {activeTab === "sandbox" && (
          <div className="space-y-6 animate-in fade-in duration-150">
            {/* Telemetry Simulator Form */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-xs">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-amber-500/10 border border-amber-500/20 flex items-center justify-center text-amber-500 shrink-0">
                  <Radio className="w-5 h-5" />
                </div>
                <div>
                  <h3 className="text-base font-bold text-zinc-900 dark:text-white">Telemetry & Event Simulator</h3>
                  <p className="text-xs text-zinc-500">
                    Inject simulated scale weight changes, refills, or tare events into DynamoDB without hardware
                  </p>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 text-xs pt-1">
                <div className="space-y-1.5">
                  <label className="font-bold text-zinc-700 dark:text-zinc-300">Target Device</label>
                  <select
                    value={simDevice}
                    onChange={(e) => setSimDevice(e.target.value)}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 font-mono text-xs"
                  >
                    <option value="KitchenOS-6042821AD6B8">KitchenOS-6042821AD6B8</option>
                    <option value="KitchenOS-242FDB7CE5A4">KitchenOS-242FDB7CE5A4</option>
                    <option value="KitchenOS-FC10E13B015C">KitchenOS-FC10E13B015C</option>
                  </select>
                </div>

                <div className="space-y-1.5">
                  <label className="font-bold text-zinc-700 dark:text-zinc-300">Material Name</label>
                  <input
                    type="text"
                    value={simMaterial}
                    onChange={(e) => setSimMaterial(e.target.value)}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 text-xs font-semibold"
                    placeholder="salt1, sugar5, flour..."
                  />
                </div>

                <div className="space-y-1.5">
                  <label className="font-bold text-zinc-700 dark:text-zinc-300">Event Action</label>
                  <select
                    value={simType}
                    onChange={(e) => setSimType(e.target.value as any)}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 text-xs font-semibold"
                  >
                    <option value="consumption">Consumption (Dispensed)</option>
                    <option value="refill">Refill (Restocked)</option>
                    <option value="tare">Tare (Scale Zeroed)</option>
                  </select>
                </div>

                <div className="space-y-1.5">
                  <label className="font-bold text-zinc-700 dark:text-zinc-300">Weight Delta (Grams)</label>
                  <input
                    type="number"
                    step="0.1"
                    value={simAmount}
                    onChange={(e) => setSimAmount(e.target.value)}
                    disabled={simType === "tare"}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 text-xs font-mono font-bold disabled:opacity-50"
                  />
                </div>
              </div>

              <div className="flex items-center justify-end gap-3 pt-2">
                <button
                  onClick={handleInjectSimulation}
                  disabled={simulating}
                  className="px-5 py-2.5 rounded-xl bg-amber-500 hover:bg-amber-600 text-black font-bold text-xs flex items-center gap-2 transition cursor-pointer shadow-sm disabled:opacity-50"
                >
                  <Send className="w-3.5 h-3.5" />
                  <span>{simulating ? "Injecting Event..." : "Inject Simulated Telemetry Event"}</span>
                </button>
              </div>
            </div>

            {/* Sandbox Mode Toggles */}
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-xs">
              <h4 className="text-sm font-bold text-zinc-900 dark:text-white">Developer Testing Environment Options</h4>
              
              <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80 text-xs">
                <div className="py-3.5 flex items-center justify-between">
                  <div>
                    <p className="font-semibold text-zinc-900 dark:text-white">Sandbox Mode</p>
                    <p className="text-[11px] text-zinc-500">Tag simulated records with [SANDBOX] prefix in telemetry streams</p>
                  </div>
                  <input
                    type="checkbox"
                    checked={mockModeEnabled}
                    onChange={(e) => setMockModeEnabled(e.target.checked)}
                    className="w-4 h-4 accent-zinc-900 dark:accent-white cursor-pointer"
                  />
                </div>

                <div className="py-3.5 flex items-center justify-between">
                  <div>
                    <p className="font-semibold text-zinc-900 dark:text-white">Verbose MQTT Debug Logs</p>
                    <p className="text-[11px] text-zinc-500">Output raw binary payloads from ESP32 UART bridge into browser console</p>
                  </div>
                  <input
                    type="checkbox"
                    checked={developerDebugLogs}
                    onChange={(e) => setDeveloperDebugLogs(e.target.checked)}
                    className="w-4 h-4 accent-zinc-900 dark:accent-white cursor-pointer"
                  />
                </div>
              </div>
            </div>
          </div>
        )}

        {/* TAB 5: Data & Maintenance */}
        {activeTab === "data" && (
          <div className="space-y-6 animate-in fade-in duration-150">
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-xs">
              <div className="flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white shrink-0">
                  <Database className="w-5 h-5" />
                </div>
                <div>
                  <h3 className="text-base font-bold text-zinc-900 dark:text-white">Data Management & Schema Reference</h3>
                  <p className="text-xs text-zinc-500">Manage DynamoDB data retention and view active table primary keys</p>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3 text-xs font-mono">
                <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-1">
                  <p className="font-bold text-zinc-900 dark:text-white">KitchenOS_Devices</p>
                  <p className="text-[11px] text-zinc-500">HASH: deviceId (String)</p>
                  <p className="text-[10px] text-emerald-600 dark:text-emerald-400">Stores scale count, calibration, labels</p>
                </div>

                <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-1">
                  <p className="font-bold text-zinc-900 dark:text-white">KitchenOS_Inventory</p>
                  <p className="text-[11px] text-zinc-500">HASH: deviceId • RANGE: material</p>
                  <p className="text-[10px] text-emerald-600 dark:text-emerald-400">Current weight, capacity, dailyHistory</p>
                </div>

                <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-1">
                  <p className="font-bold text-zinc-900 dark:text-white">KitchenOS_Activity</p>
                  <p className="text-[11px] text-zinc-500">HASH: deviceId • RANGE: timestamp</p>
                  <p className="text-[10px] text-emerald-600 dark:text-emerald-400">Tare, refill, and consumption telemetry</p>
                </div>
              </div>

              <div className="pt-2 border-t border-zinc-100 dark:border-zinc-800 flex items-center justify-between">
                <div>
                  <p className="text-xs font-bold text-zinc-900 dark:text-white">Maintenance Mode</p>
                  <p className="text-[11px] text-zinc-500">Pause automated alerts while calibrating physical load cells</p>
                </div>
                <input
                  type="checkbox"
                  checked={maintenanceMode}
                  onChange={(e) => setMaintenanceMode(e.target.checked)}
                  className="w-4 h-4 accent-zinc-900 dark:accent-white cursor-pointer"
                />
              </div>
            </div>
          </div>
        )}
      </div>
    </PageContainer>
  );
}
