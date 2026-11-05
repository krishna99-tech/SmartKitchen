"use client";

import { useState, useEffect, useRef } from "react";
import { 
  Bell, 
  AlertTriangle, 
  Cpu, 
  Package, 
  Radio, 
  CheckCheck, 
  ArrowUpRight, 
  X,
  Scale
} from "lucide-react";
import Link from "next/link";

interface NotificationItem {
  id: string;
  type: "warning" | "alert" | "info" | "success";
  title: string;
  message: string;
  timeAgo: string;
  read: boolean;
  link?: string;
}

const defaultNotifications: NotificationItem[] = [
  {
    id: "notif-1",
    type: "warning",
    title: "Low Stock: Slot #1 (salt1)",
    message: "Container weight reached 0g (below minimum 150g threshold).",
    timeAgo: "Just now",
    read: false,
    link: "/inventory",
  },
  {
    id: "notif-2",
    type: "alert",
    title: "Hardware Fleet Notice",
    message: "KitchenOS-FC10E13B015C last seen in sleep mode (MQTT heartbeat pending).",
    timeAgo: "15m ago",
    read: false,
    link: "/devices",
  },
  {
    id: "notif-3",
    type: "info",
    title: "Dispense Logged",
    message: "15.6g salt1 dispensed on Node A HX711 scale #1.",
    timeAgo: "1h ago",
    read: false,
    link: "/activity",
  },
  {
    id: "notif-4",
    type: "success",
    title: "PIR Presence Sensor Armed",
    message: "Node B PIR sensor (GPIO 33) telemetry active.",
    timeAgo: "2h ago",
    read: true,
    link: "/activity",
  },
];

export function NotificationPopover() {
  const [isOpen, setIsOpen] = useState(false);
  const [notifications, setNotifications] = useState<NotificationItem[]>(defaultNotifications);
  const popoverRef = useRef<HTMLDivElement>(null);

  const unreadCount = notifications.filter((n) => !n.read).length;

  // Close when clicking outside
  useEffect(() => {
    function handleClickOutside(event: MouseEvent) {
      if (popoverRef.current && !popoverRef.current.contains(event.target as Node)) {
        setIsOpen(false);
      }
    }
    if (isOpen) {
      document.addEventListener("mousedown", handleClickOutside);
    }
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
    };
  }, [isOpen]);

  // Close on Escape key
  useEffect(() => {
    function handleKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape" && isOpen) {
        setIsOpen(false);
      }
    }
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isOpen]);

  const markAllAsRead = () => {
    setNotifications((prev) => prev.map((n) => ({ ...n, read: true })));
  };

  const markAsRead = (id: string) => {
    setNotifications((prev) =>
      prev.map((n) => (n.id === id ? { ...n, read: true } : n))
    );
  };

  function getNotificationIcon(type: NotificationItem["type"]) {
    switch (type) {
      case "warning":
        return <AlertTriangle className="w-4 h-4 text-amber-500" />;
      case "alert":
        return <Cpu className="w-4 h-4 text-rose-500" />;
      case "success":
        return <Radio className="w-4 h-4 text-emerald-500" />;
      default:
        return <Scale className="w-4 h-4 text-zinc-500" />;
    }
  }

  return (
    <div className="relative" ref={popoverRef}>
      {/* Bell Trigger Button */}
      <button
        onClick={() => setIsOpen(!isOpen)}
        className="p-2 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-300 border border-zinc-200 dark:border-zinc-800 transition cursor-pointer relative shadow-xs"
        aria-label="View notifications"
        title="System Notifications"
      >
        <Bell className="w-4 h-4" />
        {unreadCount > 0 && (
          <span className="absolute top-1.5 right-1.5 flex h-2 w-2">
            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-rose-400 opacity-75" />
            <span className="relative inline-flex rounded-full h-2 w-2 bg-rose-500" />
          </span>
        )}
      </button>

      {/* Flyout Card Modal */}
      {isOpen && (
        <div className="absolute right-0 top-full mt-2 w-80 sm:w-96 rounded-2xl bg-white dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 shadow-2xl z-50 overflow-hidden animate-in fade-in zoom-in-95 duration-150">
          {/* Header */}
          <div className="px-4 py-3.5 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <h3 className="text-xs font-bold text-zinc-900 dark:text-white">
                Notifications & Alerts
              </h3>
              {unreadCount > 0 && (
                <span className="px-1.5 py-0.5 rounded-full text-[10px] font-bold bg-rose-500/10 text-rose-600 dark:text-rose-400 border border-rose-500/20">
                  {unreadCount} new
                </span>
              )}
            </div>

            {unreadCount > 0 && (
              <button
                onClick={markAllAsRead}
                className="text-[11px] text-zinc-500 hover:text-zinc-900 dark:hover:text-white flex items-center gap-1 font-semibold transition cursor-pointer"
              >
                <CheckCheck className="w-3.5 h-3.5" />
                <span>Mark read</span>
              </button>
            )}
          </div>

          {/* Notifications List */}
          <div className="max-h-80 overflow-y-auto divide-y divide-zinc-100 dark:divide-zinc-900">
            {notifications.length === 0 ? (
              <div className="p-8 text-center text-xs text-zinc-500">
                <Bell className="w-6 h-6 mx-auto text-zinc-400 mb-2 opacity-50" />
                <p>No new notifications</p>
              </div>
            ) : (
              notifications.map((notif) => (
                <div
                  key={notif.id}
                  onClick={() => markAsRead(notif.id)}
                  className={`p-3.5 flex items-start gap-3 transition cursor-pointer hover:bg-zinc-50 dark:hover:bg-zinc-900/60 ${
                    !notif.read
                      ? "bg-zinc-50/70 dark:bg-zinc-900/30"
                      : "opacity-75"
                  }`}
                >
                  <div className="w-8 h-8 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center shrink-0 mt-0.5">
                    {getNotificationIcon(notif.type)}
                  </div>

                  <div className="flex-1 min-w-0">
                    <div className="flex items-center justify-between gap-2">
                      <p className="text-xs font-bold text-zinc-900 dark:text-white truncate">
                        {notif.title}
                      </p>
                      <span className="text-[10px] font-mono text-zinc-400 shrink-0">
                        {notif.timeAgo}
                      </span>
                    </div>

                    <p className="text-[11px] text-zinc-600 dark:text-zinc-400 mt-0.5 leading-relaxed">
                      {notif.message}
                    </p>

                    {notif.link && (
                      <Link
                        href={notif.link}
                        onClick={() => setIsOpen(false)}
                        className="inline-flex items-center gap-1 text-[11px] font-semibold text-zinc-900 dark:text-zinc-200 hover:underline mt-1.5"
                      >
                        <span>View details</span>
                        <ArrowUpRight className="w-3 h-3 opacity-60" />
                      </Link>
                    )}
                  </div>

                  {!notif.read && (
                    <span className="w-2 h-2 rounded-full bg-rose-500 shrink-0 mt-1.5" />
                  )}
                </div>
              ))
            )}
          </div>

          {/* Footer */}
          <div className="p-2.5 border-t border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900/50 text-center">
            <Link
              href="/activity"
              onClick={() => setIsOpen(false)}
              className="text-xs font-semibold text-zinc-700 dark:text-zinc-300 hover:text-zinc-900 dark:hover:text-white transition"
            >
              View full activity stream →
            </Link>
          </div>
        </div>
      )}
    </div>
  );
}

