"use client";

import { isAwsConfigured } from "@/lib/aws";
import { Cloud, CloudOff, RefreshCw, Bell, Terminal } from "lucide-react";
import { useState } from "react";

export function Header({ title, subtitle }: { title: string; subtitle?: string }) {
  const [refreshing, setRefreshing] = useState(false);

  const handleRefresh = () => {
    setRefreshing(true);
    setTimeout(() => {
      window.location.reload();
    }, 400);
  };

  return (
    <header className="h-16 border-b border-zinc-800 bg-zinc-950/70 backdrop-blur px-8 flex items-center justify-between sticky top-0 z-30">
      <div>
        <h1 className="text-lg font-bold text-white tracking-tight">{title}</h1>
        {subtitle && <p className="text-xs text-zinc-400">{subtitle}</p>}
      </div>

      <div className="flex items-center gap-3">
        {/* Real AWS vs Hybrid Simulator Badge */}
        {isAwsConfigured ? (
          <div className="flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs font-medium">
            <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
            <Cloud className="w-3.5 h-3.5" />
            <span>AWS Live Connected</span>
          </div>
        ) : (
          <div className="flex items-center gap-2 px-3 py-1 rounded-full bg-amber-500/10 border border-amber-500/20 text-amber-400 text-xs font-medium">
            <span className="w-2 h-2 rounded-full bg-amber-400" />
            <CloudOff className="w-3.5 h-3.5" />
            <span>Hybrid Preview Mode</span>
          </div>
        )}

        {/* Reload button */}
        <button
          onClick={handleRefresh}
          className="p-2 rounded-lg bg-zinc-900 border border-zinc-800 text-zinc-400 hover:text-white hover:bg-zinc-800 transition"
          title="Reload Page Data"
        >
          <RefreshCw className={`w-4 h-4 ${refreshing ? "animate-spin text-emerald-400" : ""}`} />
        </button>
      </div>
    </header>
  );
}

