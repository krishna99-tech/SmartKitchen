"use client";

import Link from "next/link";
import { RefreshCw, LayoutDashboard, Layers, ArrowLeft } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function ConflictPage() {
  const handleHardRefresh = () => {
    // Clear application session cache and hard reload
    if (typeof window !== "undefined") {
      window.location.href = window.location.pathname;
      window.location.reload();
    }
  };

  return (
    <div className="min-h-screen w-full flex flex-col justify-between p-8 bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      <div className="flex justify-between items-center max-w-6xl w-full mx-auto">
        <div className="font-bold text-sm tracking-tight flex items-center gap-2">
          <span className="w-2.5 h-2.5 rounded-full bg-blue-500" />
          KitchenOS Gateway
        </div>
        <ThemeToggle />
      </div>

      <div className="max-w-lg w-full mx-auto text-center space-y-6">
        <div className="w-16 h-16 rounded-3xl bg-blue-500/10 border border-blue-500/20 text-blue-600 dark:text-blue-400 flex items-center justify-center mx-auto shadow-sm">
          <Layers className="w-8 h-8" />
        </div>

        <div className="space-y-2">
          <div className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-mono font-bold bg-blue-500/10 text-blue-600 dark:text-blue-400 border border-blue-500/20">
            HTTP 409 CONFLICT / SERVER ACTION DESYNC
          </div>
          <h1 className="text-3xl font-extrabold tracking-tight">Deployment Action Mismatch</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            The browser client requested a Server Action compiled in a previous deployment build. A hot-reload or background recompile occurred while the browser session was active.
          </p>
        </div>

        <div className="p-4 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-left text-xs font-mono text-zinc-600 dark:text-zinc-400 space-y-2">
          <div className="font-bold text-zinc-800 dark:text-zinc-200 flex items-center gap-1.5">
            <RefreshCw className="w-3.5 h-3.5 text-blue-500" />
            Automatic Resolution:
          </div>
          <p className="text-[11px] text-zinc-500 leading-relaxed">
            Clicking <strong>&ldquo;Synchronize Client Cache&rdquo;</strong> will refresh your browser with the latest Next.js action manifest and resume all administrative operations.
          </p>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <button
            onClick={handleHardRefresh}
            className="px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-emerald-900/20"
          >
            <RefreshCw className="w-4 h-4" />
            Synchronize Client Cache
          </button>
          <Link
            href="/"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center gap-2 transition"
          >
            <LayoutDashboard className="w-4 h-4" />
            Dashboard
          </Link>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Gateway • Next.js Server Action Desync Handler
      </div>
    </div>
  );
}

