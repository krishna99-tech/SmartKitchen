"use client";

import { useEffect } from "react";
import Link from "next/link";
import { AlertOctagon, RotateCcw, LayoutDashboard, Terminal } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function Error({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    console.error("KitchenOS Application Runtime Exception:", error);
  }, [error]);

  return (
    <div className="min-h-screen w-full flex flex-col justify-between p-8 bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      <div className="flex justify-between items-center max-w-6xl w-full mx-auto">
        <div className="font-bold text-sm tracking-tight flex items-center gap-2">
          <span className="w-2.5 h-2.5 rounded-full bg-rose-500" />
          KitchenOS Gateway
        </div>
        <ThemeToggle />
      </div>

      <div className="max-w-lg w-full mx-auto text-center space-y-6">
        <div className="w-16 h-16 rounded-3xl bg-rose-500/10 border border-rose-500/20 text-rose-600 dark:text-rose-400 flex items-center justify-center mx-auto shadow-sm">
          <AlertOctagon className="w-8 h-8" />
        </div>

        <div className="space-y-2">
          <div className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-mono font-bold bg-rose-500/10 text-rose-600 dark:text-rose-400 border border-rose-500/20">
            HTTP 500 INTERNAL SERVER ERROR
          </div>
          <h1 className="text-3xl font-extrabold tracking-tight">Backend Execution Exception</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            An unhandled runtime error occurred during communication with AWS DynamoDB or during Server Action processing.
          </p>
        </div>

        {/* Error Details Box */}
        <div className="p-4 rounded-xl bg-zinc-100 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-left space-y-2">
          <div className="flex items-center gap-2 text-xs font-mono font-bold text-zinc-700 dark:text-zinc-300">
            <Terminal className="w-3.5 h-3.5 text-rose-500" />
            Exception Message
          </div>
          <div className="p-3 rounded-lg bg-white dark:bg-zinc-950 font-mono text-[11px] text-rose-600 dark:text-rose-400 break-all select-all">
            {error.message || "Unknown internal error"}
          </div>
          {error.digest && (
            <p className="text-[10px] text-zinc-400 font-mono">
              Error Digest: {error.digest}
            </p>
          )}
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <button
            onClick={() => reset()}
            className="px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-emerald-900/20"
          >
            <RotateCcw className="w-4 h-4" />
            Retry Request
          </button>
          <Link
            href="/"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center gap-2 transition"
          >
            <LayoutDashboard className="w-4 h-4" />
            Dashboard
          </Link>
          <Link
            href="/settings"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center transition"
          >
            Verify .env.local
          </Link>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Production Hardening • React Error Boundary
      </div>
    </div>
  );
}

