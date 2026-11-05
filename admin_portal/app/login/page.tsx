"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Scale, Lock, Mail, ShieldAlert, Cpu, Database, ArrowRight } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);

    try {
      const res = await fetch("/api/auth/login", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password }),
      });

      const data = await res.json();

      if (!res.ok || data.error) {
        if (res.status === 403) {
          router.push("/403");
          return;
        }
        setError(data.error || "Authentication failed.");
      } else {
        router.push("/");
        router.refresh();
      }
    } catch (err: any) {
      setError("Network or server connection error: " + err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen w-full flex bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      {/* Left Section: Architecture Showcase */}
      <div className="hidden lg:flex lg:w-1/2 bg-zinc-900 text-white p-12 flex-col justify-between relative overflow-hidden border-r border-zinc-800">
        <div className="absolute inset-0 bg-gradient-to-br from-emerald-500/10 via-transparent to-blue-500/10 pointer-events-none" />

        {/* Brand */}
        <div className="relative z-10 flex items-center gap-3">
          <div className="w-10 h-10 rounded-2xl bg-emerald-500/20 border border-emerald-500/40 flex items-center justify-center text-emerald-400">
            <Scale className="w-5 h-5 text-emerald-400" />
          </div>
          <div>
            <h2 className="text-lg font-bold tracking-tight">KitchenOS</h2>
            <p className="text-xs text-zinc-400">Smart Kitchen Scale Platform</p>
          </div>
        </div>

        {/* Architecture Highlights */}
        <div className="relative z-10 space-y-6 max-w-lg">
          <h1 className="text-3xl font-extrabold tracking-tight leading-tight">
            Centralized Cloud & Hardware Administration
          </h1>
          <p className="text-sm text-zinc-400 leading-relaxed">
            Manage your entire KitchenOS ecosystem: 6-channel load cells, Node A TFT Display, Node B Gateway, Sunrom MLT-8530 PWM buzzer alerts, and live AWS DynamoDB data.
          </p>

          <div className="grid grid-cols-2 gap-4 pt-4">
            <div className="p-4 rounded-xl bg-zinc-950/60 border border-zinc-800 space-y-1">
              <Cpu className="w-5 h-5 text-emerald-400" />
              <div className="text-xs font-bold text-white mt-2">Dual-Node ESP32</div>
              <div className="text-[11px] text-zinc-400">UART Serial2 @ 115.2k</div>
            </div>
            <div className="p-4 rounded-xl bg-zinc-950/60 border border-zinc-800 space-y-1">
              <Database className="w-5 h-5 text-blue-400" />
              <div className="text-xs font-bold text-white mt-2">Direct DynamoDB</div>
              <div className="text-[11px] text-zinc-400">DocumentClient v3 SDK</div>
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="relative z-10 text-xs text-zinc-500 font-mono">
          KitchenOS AWS SAM Backend • Cognito Group RBAC
        </div>
      </div>

      {/* Right Section: Admin Sign-in Form */}
      <div className="w-full lg:w-1/2 flex flex-col justify-between p-8 sm:p-12 relative">
        <div className="flex justify-end">
          <ThemeToggle />
        </div>

        <div className="w-full max-w-md mx-auto space-y-6">
          <div className="space-y-2">
            <div className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-600 dark:text-emerald-400 text-xs font-semibold">
              <Lock className="w-3.5 h-3.5" />
              Restricted Access
            </div>
            <h2 className="text-2xl font-bold tracking-tight">Admin Portal Sign In</h2>
            <p className="text-xs text-zinc-500 dark:text-zinc-400">
              Enter your credentials for the AWS Cognito <span className="font-mono text-emerald-600 dark:text-emerald-400">Admins</span> user group.
            </p>
          </div>

          {error && (
            <div className="p-4 rounded-xl bg-rose-500/10 border border-rose-500/20 text-rose-600 dark:text-rose-400 text-xs flex items-start gap-3">
              <ShieldAlert className="w-4 h-4 shrink-0 mt-0.5" />
              <span>{error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-xs font-medium text-zinc-700 dark:text-zinc-300 mb-1.5">
                Admin Email Address
              </label>
              <div className="relative">
                <Mail className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  required
                  placeholder="admin@smartkitchen.io"
                  className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-sm focus:outline-none focus:border-emerald-500 transition shadow-sm"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-medium text-zinc-700 dark:text-zinc-300 mb-1.5">
                Password
              </label>
              <div className="relative">
                <Lock className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                  placeholder="••••••••••••"
                  className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-sm focus:outline-none focus:border-emerald-500 transition shadow-sm"
                />
              </div>
            </div>

            <button
              type="submit"
              disabled={loading}
              className="w-full py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-semibold text-sm transition shadow-lg shadow-emerald-900/20 disabled:opacity-50 flex items-center justify-center gap-2"
            >
              {loading ? "Authenticating..." : "Sign In to Admin Portal"}
              {!loading && <ArrowRight className="w-4 h-4" />}
            </button>
          </form>

          <div className="p-4 rounded-xl bg-zinc-100 dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-600 dark:text-zinc-400 space-y-1">
            <div className="font-semibold text-zinc-800 dark:text-zinc-200">Production Authentication Note:</div>
            <p>
              Users must be assigned to the <span className="font-mono text-emerald-600 dark:text-emerald-400">Admins</span> group in Cognito (precedence 1 in SAM template.yaml).
            </p>
          </div>
        </div>

        <div className="text-center text-xs text-zinc-400">
          KitchenOS © 2026. All rights reserved.
        </div>
      </div>
    </div>
  );
}
