"use client";

import { useEffect, useState } from "react";
import { getAdminSession } from "@/lib/auth";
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
  const [isAuthenticated, setIsAuthenticated] = useState<boolean | null>(null);

  useEffect(() => {
    let isMounted = true;
    async function verifyAuth() {
      try {
        const session = await getAdminSession();
        if (!session || !session.isAdmin) {
          window.location.href = "/login";
        } else if (isMounted) {
          setIsAuthenticated(true);
        }
      } catch (err) {
        window.location.href = "/login";
      }
    }
    verifyAuth();
    return () => {
      isMounted = false;
    };
  }, []);

  // Show a secure verification state before revealing console contents
  if (isAuthenticated === null) {
    return (
      <div className="flex-1 flex flex-col items-center justify-center min-h-[70vh] text-center p-6 space-y-3">
        <div className="w-9 h-9 border-3 border-orange-500 border-t-transparent rounded-full animate-spin" />
        <p className="text-xs font-semibold text-zinc-600 dark:text-zinc-400">
          Verifying administrator credentials...
        </p>
      </div>
    );
  }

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
