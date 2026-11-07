"use client";

import { useState, useEffect } from "react";
import { Clock } from "lucide-react";

interface LiveClockProps {
  className?: string;
  variant?: "pill" | "minimal" | "badge";
}

/**
 * Live 24-Hour Digital Clock strictly synchronized to Indian Standard Time (IST - Asia/Kolkata, UTC+5:30)
 */
export function LiveClock({ className = "", variant = "pill" }: LiveClockProps) {
  const [timeStr, setTimeStr] = useState<string>("");
  const [dateStr, setDateStr] = useState<string>("");
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
    const updateTime = () => {
      const now = new Date();

      // 24-Hour Time strictly formatted in IST
      const formattedTime = new Intl.DateTimeFormat("en-IN", {
        timeZone: "Asia/Kolkata",
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit",
        hour12: false,
      }).format(now);

      // Compact Date in IST
      const formattedDate = new Intl.DateTimeFormat("en-IN", {
        timeZone: "Asia/Kolkata",
        day: "2-digit",
        month: "short",
      }).format(now);

      setTimeStr(formattedTime);
      setDateStr(formattedDate);
    };

    updateTime();
    const interval = setInterval(updateTime, 1000);
    return () => clearInterval(interval);
  }, []);

  if (!mounted || !timeStr) {
    return (
      <div className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-zinc-100 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-[11px] font-mono text-zinc-400 ${className}`}>
        <Clock className="w-3.5 h-3.5" />
        <span>--:--:-- IST</span>
      </div>
    );
  }

  if (variant === "minimal") {
    return (
      <div className={`inline-flex items-center gap-1.5 text-xs font-mono font-medium text-zinc-600 dark:text-zinc-300 ${className}`}>
        <Clock className="w-3.5 h-3.5 text-orange-500" />
        <span>{timeStr}</span>
        <span className="text-[10px] font-bold text-orange-600 dark:text-orange-400">IST</span>
      </div>
    );
  }

  return (
    <div
      className={`inline-flex items-center gap-2 px-3 py-1 rounded-full bg-zinc-100/90 dark:bg-zinc-900/90 border border-zinc-200/90 dark:border-zinc-800 text-zinc-800 dark:text-zinc-200 shadow-sm backdrop-blur transition-colors ${className}`}
      title="Current Indian Standard Time (IST - UTC+05:30)"
    >
      <Clock className="w-3.5 h-3.5 text-orange-500 shrink-0 animate-pulse" />
      <span className="text-[11px] font-mono font-semibold tracking-tight text-zinc-900 dark:text-white">
        {timeStr}
      </span>
      <span className="text-[9px] font-extrabold uppercase px-1.5 py-0.5 rounded bg-orange-500/10 dark:bg-orange-400/10 text-orange-600 dark:text-orange-400 border border-orange-500/20 font-mono tracking-wider">
        IST (24H)
      </span>
      <span className="hidden sm:inline text-[10px] text-zinc-400 font-mono">
        {dateStr}
      </span>
    </div>
  );
}

