"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { 
  LayoutDashboard, 
  Cpu, 
  Boxes, 
  Users, 
  Activity, 
  Database, 
  Settings,
  Scale,
  LogOut,
  Radio
} from "lucide-react";
import { cn } from "@/lib/utils";
import { logoutAdmin } from "@/lib/auth";
import { ThemeToggle } from "./ThemeToggle";

const navigation = [
  { name: "Overview", href: "/", icon: LayoutDashboard },
  { name: "Devices & Fleet", href: "/devices", icon: Cpu },
  { name: "Smart Inventory", href: "/inventory", icon: Boxes },
  { name: "Cognito Users", href: "/users", icon: Users },
  { name: "Kitchen Activity", href: "/activity", icon: Activity },
  { name: "DynamoDB Explorer", href: "/explorer", icon: Database },
  { name: "System Settings", href: "/settings", icon: Settings },
];

export function Sidebar() {
  const pathname = usePathname();

  // Don't show sidebar on login page
  if (pathname === "/login") return null;

  return (
    <aside className="sticky top-0 h-screen w-64 bg-white dark:bg-zinc-950 border-r border-zinc-200 dark:border-zinc-800 flex flex-col shrink-0 text-zinc-900 dark:text-zinc-100 z-40 transition-colors">
      {/* Brand Header */}
      <div className="h-16 flex items-center px-6 border-b border-zinc-200 dark:border-zinc-800 gap-3">
        <div className="w-9 h-9 rounded-xl bg-emerald-500/10 border border-emerald-500/30 flex items-center justify-center text-emerald-600 dark:text-emerald-400 font-bold">
          <Scale className="w-5 h-5 text-emerald-600 dark:text-emerald-400" />
        </div>
        <div>
          <div className="text-base font-bold tracking-tight flex items-center gap-1.5">
            KitchenOS
            <span className="text-[10px] uppercase font-bold bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20 px-1.5 py-0.5 rounded">
              Admin
            </span>
          </div>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 font-medium">AWS IoT Fleet Portal</p>
        </div>
      </div>

      {/* Navigation Links */}
      <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
        {navigation.map((item) => {
          const isActive = pathname === item.href;
          const Icon = item.icon;

          return (
            <Link
              key={item.name}
              href={item.href}
              className={cn(
                "flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all",
                isActive
                  ? "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20 shadow-sm"
                  : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-zinc-100 hover:bg-zinc-100 dark:hover:bg-zinc-900"
              )}
            >
              <Icon className={cn("w-4 h-4", isActive ? "text-emerald-600 dark:text-emerald-400" : "text-zinc-400")} />
              {item.name}
            </Link>
          );
        })}
      </nav>

      {/* Hardware Telemetry Snapshot */}
      <div className="p-3.5 m-3 rounded-xl bg-zinc-50 dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 text-[11px] space-y-1.5">
        <div className="flex items-center justify-between text-zinc-500 dark:text-zinc-400">
          <span className="flex items-center gap-1 font-medium">
            <Radio className="w-3 h-3 text-emerald-500 animate-pulse" />
            Hardware Nodes
          </span>
          <span className="font-mono text-zinc-800 dark:text-zinc-200 font-semibold">Node A + B</span>
        </div>
        <div className="flex items-center justify-between text-zinc-500 dark:text-zinc-400">
          <span>Buzzer Driver</span>
          <span className="font-mono text-emerald-600 dark:text-emerald-400 font-semibold">MLT-8530 PWM</span>
        </div>
      </div>

      {/* Footer User Info & Theme Toggle */}
      <div className="p-4 border-t border-zinc-200 dark:border-zinc-800 space-y-3">
        <div className="flex items-center justify-between text-xs text-zinc-600 dark:text-zinc-400">
          <span>Interface Theme</span>
          <ThemeToggle />
        </div>

        <div className="flex items-center justify-between pt-2 border-t border-zinc-100 dark:border-zinc-800/80">
          <div className="flex items-center gap-2.5 truncate">
            <div className="w-8 h-8 rounded-full bg-emerald-500/20 border border-emerald-500/30 flex items-center justify-center font-bold text-xs text-emerald-600 dark:text-emerald-400">
              AD
            </div>
            <div className="truncate">
              <p className="text-xs font-bold text-zinc-800 dark:text-zinc-200 truncate">Cognito Admin</p>
              <p className="text-[10px] text-zinc-500 font-mono">Admins Group</p>
            </div>
          </div>

          <form action={logoutAdmin}>
            <button
              type="submit"
              className="p-1.5 rounded-lg text-zinc-400 hover:text-rose-500 hover:bg-rose-500/10 transition"
              title="Sign Out"
            >
              <LogOut className="w-4 h-4" />
            </button>
          </form>
        </div>
      </div>
    </aside>
  );
}
