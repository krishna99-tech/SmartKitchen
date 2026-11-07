"use client";

import Header from "./Header";
import { SystemStatsRibbon } from "./SystemStatsRibbon";
import { SystemStats } from "@/lib/actions/stats";
import { CheckCircle2, AlertCircle, X, ShieldAlert } from "lucide-react";

interface PageContainerProps {
  title: string;
  subtitle?: string;
  actions?: React.ReactNode;
  notice?: string | null;
  onDismissNotice?: () => void;
  error?: string | null;
  onDismissError?: () => void;
  showStatsRibbon?: boolean;
  initialStats?: SystemStats | null;
  children: React.ReactNode;
}

export function PageContainer({
  title,
  subtitle,
  actions,
  notice,
  onDismissNotice,
  error,
  onDismissError,
  showStatsRibbon = false, // Defaults to false; only Overview displays stats ribbon
  initialStats,
  children,
}: PageContainerProps) {
  // Authentication is securely enforced upstream by Next.js Edge Middleware (middleware.ts).
  // Pages render immediately without layout flicker or blocking spinners.

  return (
    <div className="flex-1 flex flex-col min-w-0">
      <Header title={title} subtitle={subtitle} actions={actions} />

      <main className="p-4 sm:p-6 lg:p-8 space-y-6 max-w-7xl w-full mx-auto flex-1">
        {/* Notice Banner */}
        {notice && (
          <div className="p-3.5 sm:p-4 rounded-xl sm:rounded-2xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold flex items-center justify-between gap-3 shadow-sm animate-in fade-in duration-200">
            <div className="flex items-center gap-2.5">
              <CheckCircle2 className="w-4 h-4 shrink-0 text-emerald-400 dark:text-emerald-600" />
              <span>{notice}</span>
            </div>
            {onDismissNotice && (
              <button
                onClick={onDismissNotice}
                className="opacity-70 hover:opacity-100 transition p-1"
                aria-label="Dismiss notice"
              >
                <X className="w-4 h-4" />
              </button>
            )}
          </div>
        )}

        {/* Error Banner */}
        {error && (
          <div className="p-3.5 sm:p-4 rounded-xl sm:rounded-2xl bg-rose-500/10 border border-rose-500/20 text-rose-700 dark:text-rose-400 text-xs font-semibold flex items-center justify-between gap-3 shadow-sm animate-in fade-in duration-200">
            <div className="flex items-center gap-2.5">
              <AlertCircle className="w-4 h-4 shrink-0 text-rose-500" />
              <span>{error}</span>
            </div>
            {onDismissError && (
              <button
                onClick={onDismissError}
                className="opacity-70 hover:opacity-100 transition p-1"
                aria-label="Dismiss error"
              >
                <X className="w-4 h-4" />
              </button>
            )}
          </div>
        )}

        {/* System Stats Ribbon (if enabled) */}
        {showStatsRibbon && <SystemStatsRibbon initialStats={initialStats || undefined} />}

        {/* Page Content */}
        {children}
      </main>
    </div>
  );
}

export default PageContainer;
