"use client";

import Link from "next/link";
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
  CheckCircle2
} from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";
import { LiveClock } from "@/components/LiveClock";

export default function LandingPage() {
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
          <Link
            href="/login"
            className="w-full sm:w-auto px-7 py-3.5 rounded-xl border border-orange-200 dark:border-orange-900/60 bg-white dark:bg-zinc-900 text-zinc-800 dark:text-zinc-200 hover:text-orange-600 dark:hover:text-orange-400 hover:border-orange-400 font-bold text-sm flex items-center justify-center shadow-xs hover:shadow-md transition-all duration-200"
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

        {/* 4. Bottom Banner CTA */}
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
    </div>
  );
}
