"use client";

import { useState, useEffect } from "react";
import Link from "next/link";
import QRCode from "qrcode";
import { 
  Scale, 
  Boxes, 
  Activity, 
  ShieldCheck, 
  ArrowRight, 
  Radio, 
  ChevronRight, 
  Sliders, 
  Lock, 
  Layers, 
  Flame,
  Sparkles,
  BarChart3,
  CheckCircle2,
  Smartphone,
  Download,
  QrCode,
  AlertTriangle,
  Settings,
  Shield,
  X,
  FileCheck2,
  Copy,
  Check
} from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";
import { LiveClock } from "@/components/LiveClock";
import { BrandedQrCode } from "@/components/BrandedQrCode";
import { MagicTreeQrCard } from "@/components/MagicTreeQrCard";

export default function LandingPage() {
  const [downloadQr, setDownloadQr] = useState<string>("");
  const [downloadUrlText, setDownloadUrlText] = useState<string>("/api/download/apk");
  const [copied, setCopied] = useState<boolean>(false);
  const [showModal, setShowModal] = useState<boolean>(false);

  useEffect(() => {
    // Generate QR code pointing to public APK download link
    const downloadUrl = typeof window !== "undefined"
      ? `${window.location.origin}/api/download/apk`
      : "/api/download/apk";

    setDownloadUrlText(downloadUrl);

    QRCode.toDataURL(downloadUrl, {
      width: 260,
      margin: 2,
      color: {
        dark: "#09090b", // Deep black for instantaneous optical phone scanning
        light: "#ffffff",
      },
    })
      .then(setDownloadQr)
      .catch((err) => console.error("QR generation error:", err));
  }, []);

  const handleCopyLink = () => {
    if (typeof navigator !== "undefined" && navigator.clipboard) {
      navigator.clipboard.writeText(downloadUrlText);
      setCopied(true);
      setTimeout(() => setCopied(false), 2200);
    }
  };

  const handleTriggerDownload = (e?: React.MouseEvent) => {
    if (e) e.preventDefault();
    setShowModal(true);

    // Trigger direct APK file download from GitHub Releases proxy
    const link = document.createElement("a");
    link.href = "/api/download/apk";
    link.download = "KitchenOS.apk";
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };
  return (
    <div className="min-h-screen bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 flex flex-col transition-colors relative overflow-hidden selection:bg-orange-500 selection:text-white">
      
      {/* Dynamic Ambient Background Motion Glow Orbs (Matching Login Page Theme) */}
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full max-w-7xl h-[560px] pointer-events-none overflow-hidden z-0">
        <div className="absolute -top-32 left-1/4 w-[500px] h-[500px] rounded-full bg-gradient-to-br from-orange-500/20 via-amber-500/15 to-transparent blur-3xl animate-float-slow pointer-events-none" />
        <div className="absolute top-20 right-1/4 w-[420px] h-[420px] rounded-full bg-gradient-to-bl from-orange-600/15 via-orange-400/10 to-transparent blur-3xl animate-float-delayed pointer-events-none" />
        <div className="absolute top-48 left-1/3 w-[360px] h-[360px] rounded-full bg-amber-400/10 blur-2xl animate-pulse-glow pointer-events-none" />
      </div>

      {/* 1. Header / Navbar */}
      <header className="sticky top-0 z-40 border-b border-orange-100/80 dark:border-zinc-800/80 bg-white/85 dark:bg-black/85 backdrop-blur-md px-6 lg:px-12 h-16 flex items-center justify-between transition-colors">
        <Link href="/" className="flex items-center gap-3 group">
          <div className="w-9 h-9 rounded-xl bg-gradient-to-br from-orange-600 via-orange-500 to-amber-600 text-white flex items-center justify-center font-bold shadow-md shadow-orange-600/25 group-hover:scale-105 transition-transform duration-300">
            <Scale className="w-5 h-5" />
          </div>
          <span className="font-extrabold tracking-tight text-base flex items-center gap-2">
            KitchenOS
            <span className="text-[10px] uppercase font-bold tracking-wider px-2 py-0.5 rounded-full bg-orange-50 dark:bg-orange-950/50 text-orange-600 dark:text-orange-400 border border-orange-200 dark:border-orange-800/60">
              Admin
            </span>
          </span>
        </Link>

        <div className="flex items-center gap-3">
          <LiveClock />
          <div className="hidden sm:flex items-center gap-2 px-3 py-1 rounded-full border border-orange-500/20 bg-orange-500/10 text-orange-600 dark:text-orange-400 text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-orange-500 animate-ping" />
            <span>Platform Active</span>
          </div>
          <ThemeToggle />
          <Link
            href="/login"
            className="text-xs font-bold px-3.5 py-2 rounded-xl text-zinc-700 dark:text-zinc-300 hover:text-orange-600 dark:hover:text-orange-400 hover:bg-orange-50/50 dark:hover:bg-zinc-900 transition-colors"
          >
            Sign In
          </Link>
          <Link
            href="/overview"
            className="text-xs font-bold px-4 py-2 rounded-xl bg-gradient-to-r from-orange-600 to-amber-600 hover:from-orange-500 hover:to-amber-500 text-white shadow-md shadow-orange-600/25 hover:shadow-orange-600/40 hover:scale-[1.02] active:scale-[0.98] transition-all flex items-center gap-1.5"
          >
            <span>Open Console</span>
            <ArrowRight className="w-3.5 h-3.5" />
          </Link>
        </div>
      </header>

      {/* 2. Hero Section */}
      <main className="flex-1 max-w-6xl mx-auto px-6 lg:px-8 py-16 sm:py-24 flex flex-col items-center text-center relative z-10">
        
        {/* Animated Badge */}
        <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full border border-orange-500/30 bg-orange-500/10 text-orange-700 dark:text-orange-300 text-xs font-semibold mb-6 shadow-xs animate-bounce-subtle">
          <Flame className="w-3.5 h-3.5 text-orange-500" />
          <span>Real-Time Kitchen Intelligence & Telemetry</span>
        </div>

        {/* Headline with Orange Gradient */}
        <h1 className="text-4xl sm:text-6xl font-black tracking-tight text-zinc-900 dark:text-white max-w-3xl leading-[1.1]">
          Unified Control for{" "}
          <span className="bg-gradient-to-r from-orange-600 via-orange-500 to-amber-500 bg-clip-text text-transparent">
            Smart Kitchen
          </span>{" "}
          Operations
        </h1>

        <p className="mt-6 text-sm sm:text-base text-zinc-600 dark:text-zinc-400 max-w-2xl leading-relaxed">
          Comprehensive administrative portal for orchestrating connected kitchen fleets, automated canister fill tracking, live dispensing streams, and secure role-based access.
        </p>

        {/* Hero CTAs */}
        <div className="mt-9 flex flex-col sm:flex-row items-center gap-3.5 w-full sm:w-auto">
          <Link
            href="/overview"
            className="w-full sm:w-auto px-7 py-3.5 rounded-xl bg-gradient-to-r from-orange-600 via-orange-500 to-amber-600 hover:from-orange-500 hover:to-amber-500 text-white font-bold text-sm flex items-center justify-center gap-2 shadow-lg shadow-orange-600/30 hover:shadow-orange-600/50 hover:scale-[1.03] active:scale-[0.98] transition-all duration-200"
          >
            <span>Launch Admin Console</span>
            <ArrowRight className="w-4 h-4" />
          </Link>
          <a
            href="#download"
            className="w-full sm:w-auto px-6 py-3.5 rounded-xl border border-orange-200 dark:border-orange-900/60 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 hover:text-orange-600 dark:hover:text-orange-400 hover:border-orange-400 font-bold text-sm flex items-center justify-center gap-2 shadow-xs hover:shadow-md hover:scale-[1.02] active:scale-[0.98] transition-all duration-200 group cursor-pointer"
          >
            <Smartphone className="w-4 h-4 text-orange-500 group-hover:scale-110 transition-transform" />
            <span>Download App (.apk)</span>
            <span className="text-[10px] font-extrabold uppercase px-1.5 py-0.5 rounded bg-orange-100 dark:bg-orange-950/80 text-orange-600 dark:text-orange-400">
              v1.0.0
            </span>
          </a>
          <Link
            href="/login"
            className="w-full sm:w-auto px-6 py-3.5 rounded-xl border border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-950 text-zinc-700 dark:text-zinc-300 hover:text-orange-600 dark:hover:text-orange-400 hover:border-zinc-400 font-bold text-sm flex items-center justify-center shadow-xs hover:shadow-md transition-all duration-200"
          >
            Operator Sign In
          </Link>
        </div>

        {/* Value Highlights Ribbon */}
        <div className="mt-16 w-full grid grid-cols-2 sm:grid-cols-4 gap-3.5 text-left">
          {[
            { label: "Fleet Sync", value: "Multi-Station", sub: "Centralized kitchen sync" },
            { label: "Fill Accuracy", value: "Sub-Gram", sub: "Live container levels" },
            { label: "Activity Logs", value: "Real-Time", sub: "Dispense & presence stream" },
            { label: "Governance", value: "Role-Based", sub: "Cognito enterprise IAM" },
          ].map((stat, i) => (
            <div 
              key={i} 
              className="p-4 sm:p-5 rounded-2xl border border-orange-100 dark:border-zinc-800/80 bg-white/80 dark:bg-zinc-900/50 backdrop-blur-sm hover:border-orange-400/50 hover:-translate-y-1 transition-all duration-300 shadow-xs hover:shadow-lg hover:shadow-orange-500/5"
            >
              <p className="text-[11px] text-orange-600 dark:text-orange-400 uppercase tracking-wider font-bold">{stat.label}</p>
              <p className="text-xl font-black text-zinc-900 dark:text-white mt-1">{stat.value}</p>
              <p className="text-[11px] text-zinc-500 mt-0.5">{stat.sub}</p>
            </div>
          ))}
        </div>

        {/* 3. Administrative Modules Showcase */}
        <div className="mt-20 w-full text-left">
          <div className="flex items-center justify-between mb-6">
            <div>
              <h2 className="text-xl font-bold tracking-tight text-zinc-900 dark:text-white">
                Core Administrative Modules
              </h2>
              <p className="text-xs text-zinc-500 mt-0.5">Everything needed to supervise, audit, and calibrate kitchen operations</p>
            </div>
            <Link
              href="/overview"
              className="hidden sm:flex items-center gap-1 text-xs font-bold text-orange-600 hover:text-orange-500 transition-colors"
            >
              <span>Explore all</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {[
              {
                icon: Layers,
                title: "Station Fleet Management",
                desc: "Monitor operational status, network connectivity, and operational health states across all connected kitchen stations.",
                href: "/devices"
              },
              {
                icon: Boxes,
                title: "Smart Canister Inventory",
                desc: "Real-time ingredient levels, automated low-stock warnings, capacity thresholds, and container fill tracking.",
                href: "/inventory"
              },
              {
                icon: Activity,
                title: "Live Activity & Audit Stream",
                desc: "Hierarchical event tracking by unit and material, dispensing telemetry, container refills, and presence detection.",
                href: "/activity"
              },
              {
                icon: ShieldCheck,
                title: "User Directory & Access Control",
                desc: "Manage team memberships, promote administrators, suspend accounts, and enforce secure operational permissions.",
                href: "/users"
              },
              {
                icon: Sliders,
                title: "Diagnostics & Fleet Settings",
                desc: "Verify cloud service health, configure alert thresholds, set notification cadences, and manage data maintenance.",
                href: "/settings"
              },
              {
                icon: Lock,
                title: "Enterprise Authentication",
                desc: "Centralized sign-in with session management, role verification, and Cloudflare Turnstile bot protection.",
                href: "/login"
              },
            ].map((feature, i) => {
              const Icon = feature.icon;
              return (
                <Link
                  key={i}
                  href={feature.href}
                  className="group p-5 rounded-2xl border border-zinc-200/80 dark:border-zinc-800/80 bg-white dark:bg-zinc-900/50 hover:bg-gradient-to-br hover:from-white hover:to-orange-50/30 dark:hover:from-zinc-900 dark:hover:to-orange-950/20 hover:border-orange-500/40 hover:-translate-y-1.5 transition-all duration-300 flex flex-col justify-between shadow-xs hover:shadow-xl hover:shadow-orange-500/5"
                >
                  <div>
                    <div className="w-10 h-10 rounded-xl bg-orange-500/10 border border-orange-500/20 flex items-center justify-center text-orange-600 dark:text-orange-400 mb-4 group-hover:scale-110 group-hover:bg-orange-500 group-hover:text-white transition-all duration-300">
                      <Icon className="w-5 h-5" />
                    </div>
                    <h3 className="font-bold text-sm text-zinc-900 dark:text-white group-hover:text-orange-600 dark:group-hover:text-orange-400 transition-colors">
                      {feature.title}
                    </h3>
                    <p className="mt-2 text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
                      {feature.desc}
                    </p>
                  </div>
                  <div className="mt-4 pt-3 border-t border-zinc-100 dark:border-zinc-800/80 flex items-center text-xs font-bold text-zinc-800 dark:text-zinc-200 group-hover:text-orange-600 dark:group-hover:text-orange-400 group-hover:translate-x-1 transition-all">
                    <span>Open module</span>
                    <ChevronRight className="w-3.5 h-3.5 ml-1" />
                  </div>
                </Link>
              );
            })}
          </div>
        </div>

        {/* 4. Mobile App Download & Sideload Instructions Section */}
        <section id="download" className="mt-24 w-full text-left scroll-mt-20">
          <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 mb-8">
            <div>
              <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full border border-orange-500/20 bg-orange-500/10 text-orange-600 dark:text-orange-400 text-xs font-semibold mb-2">
                <Smartphone className="w-3.5 h-3.5" />
                <span>Android Mobile Client</span>
              </div>
              <h2 className="text-2xl sm:text-3xl font-extrabold tracking-tight text-zinc-900 dark:text-white">
                Get the KitchenOS Mobile App
              </h2>
              <p className="text-xs sm:text-sm text-zinc-500 dark:text-zinc-400 mt-1 max-w-xl">
                Direct Android installation with automated container fill tracking, station QR pairing, live motion radar, and instant tare synchronization.
              </p>
            </div>
            <div className="flex items-center gap-2">
              <span className="text-[11px] font-bold px-3 py-1 rounded-full bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20 flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
                Latest Build: v1.0.0
              </span>
            </div>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-stretch">
            {/* Left Column: QR Code & Direct Download (5 cols) */}
            <div className="lg:col-span-5 rounded-3xl border border-orange-100 dark:border-zinc-800 bg-white/90 dark:bg-zinc-900/60 backdrop-blur-md p-6 sm:p-8 flex flex-col justify-between shadow-xs hover:border-orange-500/40 transition-all duration-300">
              <div>
                <div className="flex items-center justify-between mb-4">
                  <h3 className="font-extrabold text-base text-zinc-900 dark:text-white flex items-center gap-2">
                    <QrCode className="w-4 h-4 text-orange-500" />
                    <span>Scan to Download</span>
                  </h3>
                  <span className="text-[10px] font-bold px-2 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400">
                    No Sign-in
                  </span>
                </div>
                <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
                  Point your Android phone camera at the QR code below to download the APK directly onto your device.
                </p>

                {/* 3D Magic Tree Flip-to-QR Interactive Card */}
                <div className="mt-4 flex flex-col items-center justify-center">
                  <MagicTreeQrCard url={downloadUrlText} />
                </div>

                {/* Copyable Direct Link Bar */}
                <div className="mt-4 flex items-center gap-1.5 p-1.5 pl-3 rounded-xl bg-zinc-100 dark:bg-zinc-800/80 border border-zinc-200 dark:border-zinc-700">
                  <span className="text-[11px] font-mono text-zinc-600 dark:text-zinc-300 truncate flex-1 select-all">
                    {downloadUrlText}
                  </span>
                  <button
                    type="button"
                    onClick={handleCopyLink}
                    className="shrink-0 px-2.5 py-1 rounded-lg bg-white dark:bg-zinc-700 text-zinc-800 dark:text-zinc-200 hover:text-orange-600 dark:hover:text-orange-400 font-semibold text-[11px] shadow-xs flex items-center gap-1 transition cursor-pointer"
                  >
                    {copied ? (
                      <>
                        <Check className="w-3 h-3 text-emerald-500" />
                        <span className="text-emerald-600 dark:text-emerald-400">Copied!</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3 h-3" />
                        <span>Copy</span>
                      </>
                    )}
                  </button>
                </div>
              </div>

              {/* Direct Download Button & Specs */}
              <div className="mt-6 space-y-3">
                <button
                  type="button"
                  onClick={handleTriggerDownload}
                  className="w-full py-3.5 rounded-xl bg-gradient-to-r from-orange-600 via-orange-500 to-amber-600 hover:from-orange-500 hover:to-amber-500 text-white font-bold text-sm flex items-center justify-center gap-2 shadow-lg shadow-orange-600/30 hover:shadow-orange-600/50 hover:scale-[1.02] active:scale-[0.98] transition-all cursor-pointer"
                >
                  <Download className="w-4 h-4" />
                  <span>Download KitchenOS APK</span>
                </button>

                <div className="pt-2 grid grid-cols-2 gap-2 text-[11px] text-zinc-500">
                  <div className="px-2.5 py-1.5 rounded-lg bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-100 dark:border-zinc-800">
                    <span className="text-zinc-400 block text-[10px]">Architecture</span>
                    <span className="font-semibold text-zinc-800 dark:text-zinc-200">arm64-v8a / Univ</span>
                  </div>
                  <div className="px-2.5 py-1.5 rounded-lg bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-100 dark:border-zinc-800">
                    <span className="text-zinc-400 block text-[10px]">Compatibility</span>
                    <span className="font-semibold text-zinc-800 dark:text-zinc-200">Android 8.0+</span>
                  </div>
                </div>
              </div>
            </div>

            {/* Right Column: Step-by-Step Android Installation Guide (7 cols) */}
            <div className="lg:col-span-7 flex flex-col justify-between space-y-4">
              {/* Step 1 Card */}
              <div className="p-5 sm:p-6 rounded-2xl border border-orange-100/80 dark:border-zinc-800 bg-white dark:bg-zinc-900/50 hover:border-orange-500/30 transition-all flex items-start gap-4 shadow-xs">
                <div className="w-10 h-10 rounded-xl bg-amber-500/10 border border-amber-500/20 text-amber-600 dark:text-amber-400 font-black text-sm flex items-center justify-center shrink-0">
                  1
                </div>
                <div className="space-y-1 flex-1">
                  <div className="flex items-center justify-between">
                    <h4 className="font-bold text-sm text-zinc-900 dark:text-white">
                      Confirm Browser Download Prompt
                    </h4>
                    <span className="text-[10px] font-semibold text-amber-600 dark:text-amber-400 bg-amber-500/10 px-2 py-0.5 rounded-full">
                      Download anyway
                    </span>
                  </div>
                  <p className="text-xs text-zinc-600 dark:text-zinc-400 leading-relaxed">
                    Because this APK is downloaded directly from your private kitchen fleet server rather than the Play Store, Chrome or Samsung Internet may display <em>"File might be harmful"</em>. Tap <strong>Download anyway</strong> to proceed.
                  </p>
                </div>
              </div>

              {/* Step 2 Card */}
              <div className="p-5 sm:p-6 rounded-2xl border border-orange-100/80 dark:border-zinc-800 bg-white dark:bg-zinc-900/50 hover:border-orange-500/30 transition-all flex items-start gap-4 shadow-xs">
                <div className="w-10 h-10 rounded-xl bg-blue-500/10 border border-blue-500/20 text-blue-600 dark:text-blue-400 font-black text-sm flex items-center justify-center shrink-0">
                  2
                </div>
                <div className="space-y-1 flex-1">
                  <div className="flex items-center justify-between">
                    <h4 className="font-bold text-sm text-zinc-900 dark:text-white">
                      Enable "Install Unknown Apps"
                    </h4>
                    <span className="text-[10px] font-semibold text-blue-600 dark:text-blue-400 bg-blue-500/10 px-2 py-0.5 rounded-full">
                      Settings Toggle
                    </span>
                  </div>
                  <p className="text-xs text-zinc-600 dark:text-zinc-400 leading-relaxed">
                    Tap the completed download from your notification panel. If Android prompts <em>"For your security, your phone is not allowed to install unknown apps"</em>, tap <strong>Settings</strong>, switch <strong>Allow from this source</strong> to ON, then tap the Back arrow.
                  </p>
                </div>
              </div>

              {/* Step 3 Card */}
              <div className="p-5 sm:p-6 rounded-2xl border border-orange-100/80 dark:border-zinc-800 bg-white dark:bg-zinc-900/50 hover:border-orange-500/30 transition-all flex items-start gap-4 shadow-xs">
                <div className="w-10 h-10 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-600 dark:text-emerald-400 font-black text-sm flex items-center justify-center shrink-0">
                  3
                </div>
                <div className="space-y-1 flex-1">
                  <div className="flex items-center justify-between">
                    <h4 className="font-bold text-sm text-zinc-900 dark:text-white">
                      Tap Install & Grant Hardware Permissions
                    </h4>
                    <span className="text-[10px] font-semibold text-emerald-600 dark:text-emerald-400 bg-emerald-500/10 px-2 py-0.5 rounded-full">
                      Hardware Sync
                    </span>
                  </div>
                  <p className="text-xs text-zinc-600 dark:text-zinc-400 leading-relaxed">
                    Tap <strong>Install</strong>, then open the app. When prompted, allow:
                  </p>
                  <ul className="mt-1.5 space-y-1 text-xs text-zinc-600 dark:text-zinc-400 list-disc list-inside">
                    <li><strong className="text-zinc-800 dark:text-zinc-200">Camera:</strong> To scan hardware QR provisioning badges.</li>
                    <li><strong className="text-zinc-800 dark:text-zinc-200">Bluetooth / Nearby Devices:</strong> To configure dual ESP32 Wi-Fi credentials.</li>
                  </ul>
                </div>
              </div>

              {/* Security Guarantee Banner */}
              <div className="p-4 rounded-2xl bg-orange-500/5 border border-orange-500/20 flex items-center gap-3">
                <ShieldCheck className="w-5 h-5 text-orange-600 dark:text-orange-400 shrink-0" />
                <p className="text-xs text-zinc-600 dark:text-zinc-400 leading-relaxed">
                  <strong className="text-zinc-900 dark:text-white font-semibold">100% Direct & Safe:</strong> This binary is compiled directly from the verified <code className="text-[11px] bg-orange-500/10 text-orange-600 dark:text-orange-400 px-1 rounded font-mono">work-from-8e09dc8</code> source repository and contains zero tracking or ad libraries.
                </p>
              </div>
            </div>
          </div>
        </section>

        {/* 5. Bottom Banner CTA */}
        <div className="mt-20 w-full p-8 sm:p-10 rounded-3xl bg-gradient-to-br from-orange-600 via-orange-500 to-amber-600 text-white relative overflow-hidden shadow-2xl text-left flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
          <div className="absolute -top-16 -right-16 w-64 h-64 rounded-full bg-white/10 blur-2xl pointer-events-none" />
          <div className="absolute -bottom-16 -left-16 w-64 h-64 rounded-full bg-amber-400/20 blur-2xl pointer-events-none" />
          
          <div className="relative z-10 space-y-2 max-w-lg">
            <div className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full bg-white/20 text-white text-[10px] font-bold tracking-wider uppercase backdrop-blur-md">
              <Sparkles className="w-3 h-3 text-amber-200" />
              Production Ready
            </div>
            <h3 className="text-2xl sm:text-3xl font-extrabold tracking-tight">
              Ready to supervise your smart kitchen?
            </h3>
            <p className="text-xs sm:text-sm text-orange-100 leading-relaxed font-medium">
              Access real-time telemetry, canister fill levels, and operator governance directly from the admin console.
            </p>
          </div>

          <div className="relative z-10 flex items-center gap-3 shrink-0 w-full md:w-auto">
            <Link
              href="/overview"
              className="w-full md:w-auto px-6 py-3.5 rounded-xl bg-white text-orange-600 hover:bg-orange-50 font-bold text-sm shadow-md hover:scale-105 active:scale-95 transition-all text-center flex items-center justify-center gap-2"
            >
              <span>Enter Console</span>
              <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
        </div>
      </main>

      {/* 5. Footer */}
      <footer className="border-t border-orange-100 dark:border-zinc-800/80 py-8 px-6 lg:px-12 text-xs text-zinc-500 flex flex-col sm:flex-row items-center justify-between gap-4 relative z-10 bg-white/40 dark:bg-black/40 backdrop-blur-sm">
        <div className="flex items-center gap-2">
          <div className="w-5 h-5 rounded-md bg-orange-600 text-white flex items-center justify-center">
            <Scale className="w-3 h-3" />
          </div>
          <p>© KitchenOS Administrative Portal. All systems operational.</p>
        </div>
        <div className="flex items-center gap-6">
          <Link href="/overview" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors">Console</Link>
          <Link href="/devices" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors">Stations</Link>
          <Link href="/inventory" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors">Inventory</Link>
          <Link href="/activity" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors">Activity</Link>
          <Link href="/settings" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors">Settings</Link>
          <Link href="/login" className="hover:text-orange-600 dark:hover:text-orange-400 transition-colors font-semibold">Sign In</Link>
        </div>
      </footer>

      {/* 6. Interactive Download & Instructions Modal */}
      {showModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/75 backdrop-blur-md animate-in fade-in duration-200">
          <div className="bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 rounded-3xl max-w-xl w-full p-6 sm:p-8 shadow-2xl relative text-left overflow-hidden">
            {/* Ambient Background Accent */}
            <div className="absolute top-0 right-0 w-48 h-48 bg-orange-500/10 rounded-full blur-2xl pointer-events-none" />

            {/* Close Button */}
            <button
              type="button"
              onClick={() => setShowModal(false)}
              className="absolute top-5 right-5 p-2 rounded-full hover:bg-zinc-100 dark:hover:bg-zinc-800 text-zinc-400 hover:text-zinc-900 dark:hover:text-white transition cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>

            {/* Header */}
            <div className="flex items-center gap-3 mb-5">
              <div className="w-11 h-11 rounded-2xl bg-orange-500/10 border border-orange-500/20 text-orange-600 dark:text-orange-400 flex items-center justify-center shadow-xs">
                <Smartphone className="w-6 h-6" />
              </div>
              <div>
                <h3 className="text-lg font-black tracking-tight text-zinc-900 dark:text-white">
                  Downloading KitchenOS.apk
                </h3>
                <p className="text-xs text-zinc-500 dark:text-zinc-400 flex items-center gap-2 mt-0.5">
                  <span className="w-2 h-2 rounded-full bg-emerald-500 animate-ping" />
                  <span>v1.0.0 Release • 98.7 MB • Android 8.0+</span>
                </p>
              </div>
            </div>

            {/* Mobile Scan Option inside Modal */}
            <div className="flex items-center gap-3.5 p-3 rounded-2xl bg-orange-50/70 dark:bg-orange-950/30 border border-orange-100 dark:border-orange-900/50 mb-4">
              <div className="shrink-0">
                <BrandedQrCode url={downloadUrlText} size={76} showThemeSelector={false} />
              </div>
              <div className="flex-1 text-xs">
                <p className="font-bold text-zinc-900 dark:text-white flex items-center gap-1.5">
                  <QrCode className="w-3.5 h-3.5 text-orange-600 dark:text-orange-400" />
                  <span>On Desktop? Scan with your phone</span>
                </p>
                <p className="text-[11px] text-zinc-600 dark:text-zinc-400 mt-0.5 leading-relaxed">
                  Open your camera app to download and install straight onto your Android device.
                </p>
              </div>
            </div>

            {/* Instructions Cards */}
            <div className="space-y-3.5 my-5">
              <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200/80 dark:border-zinc-800 flex items-start gap-3">
                <div className="w-7 h-7 rounded-lg bg-amber-500/10 text-amber-600 dark:text-amber-400 font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  1
                </div>
                <div className="text-xs text-zinc-600 dark:text-zinc-400">
                  <p className="font-bold text-zinc-900 dark:text-white">If Chrome warns "File might be harmful"</p>
                  <p className="mt-0.5">Tap <strong className="text-amber-600 dark:text-amber-400">Download anyway</strong>. This warning appears for all direct APK downloads outside the Google Play Store.</p>
                </div>
              </div>

              <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200/80 dark:border-zinc-800 flex items-start gap-3">
                <div className="w-7 h-7 rounded-lg bg-blue-500/10 text-blue-600 dark:text-blue-400 font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  2
                </div>
                <div className="text-xs text-zinc-600 dark:text-zinc-400">
                  <p className="font-bold text-zinc-900 dark:text-white">Tap completed file in your notifications</p>
                  <p className="mt-0.5">If prompted, tap <strong className="text-blue-600 dark:text-blue-400">Settings</strong> $\rightarrow$ toggle <strong className="text-blue-600 dark:text-blue-400">Allow from this source</strong> to ON, then tap the Back arrow.</p>
                </div>
              </div>

              <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-800/50 border border-zinc-200/80 dark:border-zinc-800 flex items-start gap-3">
                <div className="w-7 h-7 rounded-lg bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  3
                </div>
                <div className="text-xs text-zinc-600 dark:text-zinc-400">
                  <p className="font-bold text-zinc-900 dark:text-white">Install & Allow Camera + Bluetooth</p>
                  <p className="mt-0.5">Tap <strong className="text-emerald-600 dark:text-emerald-400">Install</strong>. When opened, grant Camera (for QR scans) and Bluetooth (for Wi-Fi provisioning).</p>
                </div>
              </div>
            </div>

            {/* Modal Actions */}
            <div className="mt-6 pt-4 border-t border-zinc-100 dark:border-zinc-800 flex items-center justify-between gap-3">
              <button
                type="button"
                onClick={handleTriggerDownload}
                className="text-xs font-bold text-orange-600 dark:text-orange-400 hover:underline flex items-center gap-1.5 cursor-pointer"
              >
                <Download className="w-3.5 h-3.5" />
                <span>Download Again</span>
              </button>
              <button
                type="button"
                onClick={() => setShowModal(false)}
                className="px-6 py-2.5 rounded-xl bg-zinc-900 dark:bg-white text-white dark:text-zinc-900 font-bold text-xs hover:bg-zinc-800 dark:hover:bg-zinc-100 transition shadow-xs cursor-pointer"
              >
                Got It, Thanks!
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
