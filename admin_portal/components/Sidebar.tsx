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
  Sparkles,
  Wifi,
  Scale
} from "lucide-react";
import { cn } from "@/lib/utils";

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

  return (
    <aside className="w-64 bg-zinc-950 border-r border-zinc-800 flex flex-col shrink-0 min-h-screen text-zinc-200">
      {/* Brand Header */}
      <div className="h-16 flex items-center px-6 border-b border-zinc-800 gap-3">
        <div className="w-9 h-9 rounded-xl bg-emerald-500/20 border border-emerald-500/30 flex items-center justify-center text-emerald-400 font-bold">
          <Scale className="w-5 h-5 text-emerald-400" />
        </div>
        <div>
          <div className="text-base font-bold text-white tracking-tight flex items-center gap-1.5">
            KitchenOS
            <span className="text-[10px] uppercase font-semibold bg-emerald-500/10 text-emerald-400 border border-emerald-500/20 px-1.5 py-0.5 rounded">
              Admin
            </span>
          </div>
          <p className="text-xs text-zinc-400 font-medium">Smart Scale Portal</p>
        </div>
      </div>

      {/* Navigation Links */}
      <nav className="flex-1 px-3 py-4 space-y-1">
        {navigation.map((item) => {
          const isActive = pathname === item.href;
          const Icon = item.icon;

          return (
            <Link
              key={item.name}
              href={item.href}
              className={cn(
                "flex items-center gap-3 px-3.5 py-2.5 rounded-lg text-sm font-medium transition-colors",
                isActive
                  ? "bg-emerald-500/10 text-emerald-400 font-semibold border border-emerald-500/20"
                  : "text-zinc-400 hover:text-zinc-100 hover:bg-zinc-900"
              )}
            >
              <Icon className={cn("w-4 h-4", isActive ? "text-emerald-400" : "text-zinc-400")} />
              {item.name}
            </Link>
          );
        })}
      </nav>

      {/* Architecture Mini Status */}
      <div className="p-4 m-3 rounded-xl bg-zinc-900/60 border border-zinc-800 text-xs space-y-2">
        <div className="flex items-center justify-between text-zinc-400">
          <span>Firmware</span>
          <span className="text-zinc-200 font-mono">v3.4.1 (Node B)</span>
        </div>
        <div className="flex items-center justify-between text-zinc-400">
          <span>Buzzer Mode</span>
          <span className="text-emerald-400 font-mono">PWM 2.7kHz</span>
        </div>
        <div className="flex items-center justify-between text-zinc-400">
          <span>Scales/Node</span>
          <span className="text-zinc-200 font-mono">6x HX711</span>
        </div>
      </div>

      {/* Footer User Info */}
      <div className="p-4 border-t border-zinc-800 flex items-center gap-3">
        <div className="w-8 h-8 rounded-full bg-zinc-800 border border-zinc-700 flex items-center justify-center font-bold text-xs text-zinc-300">
          AD
        </div>
        <div className="flex-1 truncate">
          <p className="text-xs font-medium text-zinc-200 truncate">admin@kitchenos.io</p>
          <p className="text-[11px] text-zinc-400">Cognito: Admins</p>
        </div>
      </div>
    </aside>
  );
}

