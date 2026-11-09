"use client";

import Link from "next/link";
import { Compass, ArrowLeft, LayoutDashboard, Search } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function NotFound() {
  return (
    <div className="min-h-screen w-full flex flex-col justify-between p-8 bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      <div className="flex justify-between items-center max-w-6xl w-full mx-auto">
        <div className="font-bold text-sm tracking-tight flex items-center gap-2">
          <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
          KitchenOS Admin
        </div>
        <ThemeToggle />
      </div>

      <div className="max-w-md w-full mx-auto text-center space-y-6">
        <div className="w-16 h-16 rounded-3xl bg-amber-500/10 border border-amber-500/20 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto shadow-sm">
          <Compass className="w-8 h-8 animate-spin" style={{ animationDuration: "12s" }} />
        </div>

        <div className="space-y-2">
          <div className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-mono font-bold bg-amber-500/10 text-amber-600 dark:text-amber-400 border border-amber-500/20">
            HTTP 404 NOT FOUND
          </div>
          <h1 className="text-3xl font-extrabold tracking-tight">Telemetry Resource Missing</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            The admin route, device endpoint, or DynamoDB table view you requested could not be located in the current KitchenOS gateway schema.
          </p>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <Link
            href="/overview"
            className="px-5 py-2.5 rounded-xl bg-orange-600 hover:bg-orange-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-orange-900/20"
          >
            <LayoutDashboard className="w-4 h-4" />
            Back to Console
          </Link>
          <button
            onClick={() => window.history.back()}
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center gap-2 transition"
          >
            <ArrowLeft className="w-4 h-4" />
            Go Back
          </button>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Gateway • AWS CloudFront / Next.js Router
      </div>
    </div>
  );
}

