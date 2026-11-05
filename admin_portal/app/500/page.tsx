"use client";

import Link from "next/link";
import { AlertOctagon, RotateCcw, LayoutDashboard, Terminal } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function ServerErrorPage() {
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
          <h1 className="text-3xl font-extrabold tracking-tight">AWS Service / Backend Fault</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            A backend exception occurred while querying AWS DynamoDB, executing an IoT command, or communicating with AWS Cognito.
          </p>
        </div>

        <div className="p-4 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-left space-y-2 text-xs">
          <div className="flex items-center gap-2 font-mono font-bold text-zinc-700 dark:text-zinc-300">
            <Terminal className="w-3.5 h-3.5 text-rose-500" />
            Possible Root Causes:
          </div>
          <ul className="list-disc list-inside space-y-1 text-zinc-500 dark:text-zinc-400 text-[11px] font-mono">
            <li>Invalid AWS credentials or expired IAM session</li>
            <li>DynamoDB table name mismatch or throughput throttling</li>
            <li>AWS IoT Core topic policy restriction</li>
          </ul>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <button
            onClick={() => window.location.reload()}
            className="px-5 py-2.5 rounded-xl bg-orange-600 hover:bg-orange-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-orange-900/20"
          >
            <RotateCcw className="w-4 h-4" />
            Reload Page
          </button>
          <Link
            href="/overview"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center gap-2 transition"
          >
            <LayoutDashboard className="w-4 h-4" />
            Console
          </Link>
          <Link
            href="/settings"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center transition"
          >
            Settings
          </Link>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Gateway • AWS CloudWatch Telemetry
      </div>
    </div>
  );
}

