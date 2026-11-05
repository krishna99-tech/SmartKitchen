"use client";

import Link from "next/link";
import { ShieldAlert, LogOut, LayoutDashboard } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";
import { logoutAdmin } from "@/lib/auth";

export default function ForbiddenPage() {
  return (
    <div className="min-h-screen w-full flex flex-col justify-between p-8 bg-zinc-50 dark:bg-black text-zinc-900 dark:text-zinc-100 transition-colors">
      <div className="flex justify-between items-center max-w-6xl w-full mx-auto">
        <div className="font-bold text-sm tracking-tight flex items-center gap-2">
          <span className="w-2.5 h-2.5 rounded-full bg-rose-500" />
          KitchenOS Gateway
        </div>
        <ThemeToggle />
      </div>

      <div className="max-w-md w-full mx-auto text-center space-y-6">
        <div className="w-16 h-16 rounded-3xl bg-rose-500/10 border border-rose-500/20 text-rose-600 dark:text-rose-400 flex items-center justify-center mx-auto shadow-sm">
          <ShieldAlert className="w-8 h-8" />
        </div>

        <div className="space-y-2">
          <div className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-mono font-bold bg-rose-500/10 text-rose-600 dark:text-rose-400 border border-rose-500/20">
            HTTP 403 FORBIDDEN
          </div>
          <h1 className="text-3xl font-extrabold tracking-tight">Admin Privileges Required</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            Your user account authenticated successfully with AWS Cognito, but is missing membership in the <span className="font-mono text-emerald-600 dark:text-emerald-400 font-bold">Admins</span> group defined in your SAM template.
          </p>
        </div>

        <div className="p-4 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-left text-xs text-zinc-600 dark:text-zinc-400 space-y-1">
          <div className="font-bold text-zinc-800 dark:text-zinc-200">How to Resolve:</div>
          <p className="text-[11px] leading-relaxed">
            An existing administrator must add your Cognito username to the <span className="font-mono">Admins</span> group via the AWS Console or the CLI:
          </p>
          <div className="p-2 rounded bg-zinc-100 dark:bg-zinc-950 font-mono text-[10px] text-zinc-700 dark:text-zinc-300 overflow-x-auto">
            aws cognito-idp admin-add-user-to-group --user-pool-id &lt;PoolId&gt; --username &lt;user&gt; --group-name Admins
          </div>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <form action={logoutAdmin} className="w-full sm:w-auto">
            <button
              type="submit"
              className="w-full px-5 py-2.5 rounded-xl bg-rose-600 hover:bg-rose-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-rose-900/20"
            >
              <LogOut className="w-4 h-4" />
              Sign Out & Switch Account
            </button>
          </form>
          <Link
            href="/login"
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center transition"
          >
            Back to Login
          </Link>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Gateway • AWS IAM & Cognito RBAC Enforcer
      </div>
    </div>
  );
}

