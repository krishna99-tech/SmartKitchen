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
  Radio,
  QrCode,
  Network,
  Terminal,
  FileSpreadsheet,
  X
} from "lucide-react";
import { cn } from "@/lib/utils";
import { logoutAdmin } from "@/lib/auth";
import { ThemeToggle } from "./ThemeToggle";
import { useNav } from "./NavContext";

const navigation = [
  { name: "Overview", href: "/overview", icon: LayoutDashboard },
  { name: "Devices & Fleet", href: "/devices", icon: Cpu },
  { name: "System Workflow", href: "/workflow", icon: Network },
  { name: "QR Provisioning", href: "/qr", icon: QrCode },
  { name: "Smart Inventory", href: "/inventory", icon: Boxes },
  { name: "Cognito Users", href: "/users", icon: Users },
  { name: "Kitchen Activity", href: "/activity", icon: Activity },
  { name: "Reports Center", href: "/reports", icon: FileSpreadsheet },
  { name: "Console Logs", href: "/logs", icon: Terminal },
  { name: "DynamoDB Explorer", href: "/explorer", icon: Database },
  { name: "System Settings", href: "/settings", icon: Settings },
];

export function Sidebar() {
  const pathname = usePathname();
  const { mobileOpen, closeMobile } = useNav();

  // Don't show sidebar on login page, public landing page, or error response pages
  const isPublicOrError = 
    pathname === "/" ||
    pathname === "/login" ||
    pathname === "/400" ||
    pathname === "/401" ||
    pathname === "/403" ||
    pathname === "/409" ||
    pathname === "/500";

  if (isPublicOrError) return null;

  const NavContent = () => (
    <div className="flex flex-col h-full bg-white dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      {/* Brand Header */}
      <div className="h-16 flex items-center justify-between px-6 border-b border-zinc-200 dark:border-zinc-800 shrink-0">
        <Link href="/overview" className="flex items-center gap-3 group">
          <div className="w-9 h-9 rounded-xl bg-zinc-900 dark:bg-white text-white dark:text-black flex items-center justify-center font-bold shadow-sm shrink-0 group-hover:opacity-90 transition">
            <Scale className="w-5 h-5" />
          </div>
          <div>
            <div className="text-base font-extrabold tracking-tight flex items-center gap-1.5">
              KitchenOS
              <span className="text-[10px] uppercase font-bold bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 border border-zinc-300 dark:border-zinc-700 px-1.5 py-0.5 rounded">
                Admin
              </span>
            </div>
            <p className="text-[11px] text-zinc-500 font-medium">AWS IoT Fleet Portal</p>
          </div>
        </Link>

        {/* Close button on mobile */}
        <button
          onClick={closeMobile}
          className="lg:hidden p-1.5 rounded-lg text-zinc-400 hover:text-zinc-900 dark:hover:text-white hover:bg-zinc-100 dark:hover:bg-zinc-900 transition"
        >
          <X className="w-5 h-5" />
        </button>
      </div>

      {/* Navigation Links */}
      <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
        {navigation.map((item) => {
          const isActive = item.href === "/overview" 
            ? (pathname === "/" || pathname === "/overview")
            : pathname === item.href;
          const Icon = item.icon;

          return (
            <Link
              key={item.name}
              href={item.href}
              onClick={closeMobile}
              className={cn(
                "flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all",
                isActive
                  ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-sm"
                  : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white hover:bg-zinc-100 dark:hover:bg-zinc-900"
              )}
            >
              <Icon className="w-4 h-4 shrink-0" />
              {item.name}
            </Link>
          );
        })}
      </nav>

      {/* Hardware Telemetry Snapshot in Monochrome */}
      <div className="p-3.5 m-3 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-[11px] space-y-1.5 font-mono">
        <div className="flex items-center justify-between text-zinc-500 dark:text-zinc-400">
          <span className="flex items-center gap-1.5 font-medium font-sans">
            <Radio className="w-3 h-3 text-zinc-900 dark:text-white animate-pulse" />
            Hardware Mesh
          </span>
          <span className="font-semibold text-zinc-800 dark:text-zinc-200">Node A + B</span>
        </div>
        <div className="flex items-center justify-between text-zinc-500 dark:text-zinc-400">
          <span className="font-sans">Buzzer Output</span>
          <span className="text-zinc-800 dark:text-zinc-200 font-semibold">MLT-8530 PWM</span>
        </div>
      </div>

      {/* Footer User Info & Theme Toggle */}
      <div className="p-4 border-t border-zinc-200 dark:border-zinc-800 space-y-3 shrink-0">
        <div className="flex items-center justify-between text-xs text-zinc-600 dark:text-zinc-400 font-medium">
          <span>Theme Mode</span>
          <ThemeToggle />
        </div>

        <div className="flex items-center justify-between pt-2 border-t border-zinc-100 dark:border-zinc-800/80">
          <div className="flex items-center gap-2.5 truncate">
            <div className="w-8 h-8 rounded-full bg-zinc-900 text-white dark:bg-white dark:text-black flex items-center justify-center font-bold text-xs shrink-0">
              AD
            </div>
            <div className="truncate">
              <p className="text-xs font-bold text-zinc-900 dark:text-white truncate">Cognito Admin</p>
              <p className="text-[10px] text-zinc-500 font-mono">Admins Group</p>
            </div>
          </div>

          <form action={logoutAdmin}>
            <button
              type="submit"
              className="p-1.5 rounded-lg text-zinc-400 hover:text-rose-600 hover:bg-zinc-100 dark:hover:bg-zinc-900 transition cursor-pointer"
              title="Sign Out"
            >
              <LogOut className="w-4 h-4" />
            </button>
          </form>
        </div>
      </div>
    </div>
  );

  return (
    <>
      {/* Desktop Sticky Sidebar */}
      <aside className="hidden lg:flex sticky top-0 h-screen w-64 border-r border-zinc-200 dark:border-zinc-800 flex-col shrink-0 z-40">
        <NavContent />
      </aside>

      {/* Mobile Drawer Overlay */}
      {mobileOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          {/* Backdrop */}
          <div 
            className="fixed inset-0 bg-black/60 backdrop-blur-xs transition-opacity"
            onClick={closeMobile}
          />
          {/* Slide-out panel */}
          <aside className="relative w-72 max-w-[85vw] h-full shadow-2xl flex flex-col z-10 border-r border-zinc-200 dark:border-zinc-800">
            <NavContent />
          </aside>
        </div>
      )}
    </>
  );
}
