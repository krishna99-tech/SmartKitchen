"use client";

import { Cloud, CloudOff, RefreshCw, Menu } from "lucide-react";
import { useState, useEffect } from "react";
import { ThemeToggle } from "./ThemeToggle";
import { NotificationPopover } from "./NotificationPopover";
import { LiveClock } from "./LiveClock";
import { useNav } from "./NavContext";

interface HeaderProps {
  title: string;
  subtitle?: string;
  isConnected?: boolean;
  actions?: React.ReactNode;
}

export default function Header({ title, subtitle, isConnected, actions }: HeaderProps) {
  const [mounted, setMounted] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const { toggleMobile } = useNav();

  useEffect(() => {
    setMounted(true);
  }, []);

  const handleRefresh = () => {
    setRefreshing(true);
    setTimeout(() => {
      window.location.reload();
    }, 400);
  };

  const isAwsActive = isConnected ?? (process.env.NEXT_PUBLIC_AWS_CONFIGURED === "true");

  return (
    <header className="sticky top-0 z-30 h-16 border-b border-zinc-200 dark:border-zinc-800 bg-white/95 dark:bg-black/95 backdrop-blur px-4 sm:px-6 lg:px-8 flex items-center justify-between transition-colors">
      <div className="flex items-center gap-3 truncate">
        {/* Mobile Hamburger Menu Toggle */}
        <button
          onClick={toggleMobile}
          className="lg:hidden p-2 rounded-xl text-zinc-600 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 transition shrink-0 cursor-pointer"
          aria-label="Toggle navigation menu"
        >
          <Menu className="w-5 h-5" />
        </button>

        <div className="truncate">
          <h1 className="text-sm sm:text-base font-bold text-zinc-900 dark:text-white tracking-tight truncate">
            {title}
          </h1>
          {subtitle && (
            <p className="hidden sm:block text-xs text-zinc-500 dark:text-zinc-400 truncate">
              {subtitle}
            </p>
          )}
        </div>
      </div>

      <div className="flex items-center gap-2 sm:gap-3 shrink-0">
        {/* Live IST 24-Hour Clock */}
        <LiveClock />

        {/* Custom Actions (e.g. Page specific controls) */}
        {actions}

        {/* Real AWS Connection Status Badge in Monochrome */}
        {!mounted ? (
          <div className="hidden sm:flex items-center gap-2 px-3 py-1 rounded-full bg-zinc-100 dark:bg-zinc-900 border border-zinc-300 dark:border-zinc-700 text-zinc-700 dark:text-zinc-300 text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-zinc-400" />
            <Cloud className="w-3.5 h-3.5" />
            <span className="hidden md:inline">AWS Telemetry</span>
          </div>
        ) : isAwsActive ? (
          <div className="flex items-center gap-1.5 sm:gap-2 px-2.5 sm:px-3 py-1 rounded-full bg-zinc-100 dark:bg-zinc-900 border border-zinc-300 dark:border-zinc-700 text-zinc-900 dark:text-zinc-100 text-[11px] sm:text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-zinc-900 dark:bg-white animate-pulse" />
            <Cloud className="w-3.5 h-3.5" />
            <span className="hidden md:inline">AWS Live</span>
          </div>
        ) : (
          <div className="flex items-center gap-1.5 sm:gap-2 px-2.5 sm:px-3 py-1 rounded-full bg-zinc-100 dark:bg-zinc-900 border border-zinc-300 dark:border-zinc-700 text-zinc-500 text-[11px] sm:text-xs font-semibold">
            <span className="w-2 h-2 rounded-full bg-zinc-400" />
            <CloudOff className="w-3.5 h-3.5" />
            <span className="hidden md:inline">Keys Required</span>
          </div>
        )}

        {/* System Notifications Popover */}
        <NotificationPopover />

        {/* Theme Toggle (Light / Dark) */}
        <ThemeToggle />

        {/* Refresh Page Button */}
        <button
          onClick={handleRefresh}
          className="p-2 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-300 border border-zinc-200 dark:border-zinc-800 transition cursor-pointer"
          title="Reload Telemetry"
        >
          <RefreshCw className={`w-4 h-4 ${refreshing ? "animate-spin text-zinc-900 dark:text-white" : ""}`} />
        </button>
      </div>
    </header>
  );
}
export { Header };
