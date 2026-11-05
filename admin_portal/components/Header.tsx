"use client";

import { isAwsConfigured } from "@/lib/aws";
import { Cloud, CloudOff, RefreshCw } from "lucide-react";
import { useState } from "react";
import { ThemeToggle } from "./ThemeToggle";

export function Header({ title, subtitle }: { title: string; subtitle?: string }) {
  const [refreshing, setRefreshing] = useState(false);

  const handleRefresh = () => {
    setRefreshing(true);
    setTimeout(() => {
      window.location.reload();
    }, 400);
  };

  return (
    <header className="sticky top-0 z-30 h-16 border-b border-zinc-200 dark:border-zinc-800 bg-white/80 dark:bg-zinc-950/80 backdrop-blur px-8 flex items-center justify-between transition-colors">
      <div>
        <h1 className="text-base font-bold text-zinc-900 dark:text-white tracking-tight">{title}</h1>
        {subtitle && <p className="text-xs text-zinc-500 dark:text-zinc-400">{subtitle}</p>}
      </div>

      <div className="flex items-center gap-3">
        {/* Real AWS Connection Status Badge */}
        {isAwsConfigured ? (
          <div className="flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-600 dark:text-emerald-400 text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
            <Cloud className="w-3.5 h-3.5" />
            <span>AWS Connected</span>
          </div>
        ) : (
          <div className="flex items-center gap-2 px-3 py-1 rounded-full bg-amber-500/10 border border-amber-500/20 text-amber-600 dark:text-amber-400 text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-amber-500" />
            <CloudOff className="w-3.5 h-3.5" />
            <span>AWS Credentials Required</span>
          </div>
        )}

        {/* Theme Toggle (Light / Dark) */}
        <ThemeToggle />

        {/* Refresh Page Button */}
        <button
          onClick={handleRefresh}
          className="p-2 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-400 border border-zinc-200 dark:border-zinc-800 transition"
          title="Reload Telemetry"
        >
          <RefreshCw className={`w-4 h-4 ${refreshing ? "animate-spin text-emerald-500" : ""}`} />
        </button>
      </div>
    </header>
  );
}
