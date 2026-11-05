"use client";

import Link from "next/link";
import { Lock, LogIn, ArrowLeft } from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";

export default function UnauthorizedPage() {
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
          <Lock className="w-8 h-8" />
        </div>

        <div className="space-y-2">
          <div className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-mono font-bold bg-rose-500/10 text-rose-600 dark:text-rose-400 border border-rose-500/20">
            HTTP 401 UNAUTHORIZED
          </div>
          <h1 className="text-3xl font-extrabold tracking-tight">Authentication Expired</h1>
          <p className="text-xs text-zinc-500 dark:text-zinc-400 leading-relaxed">
            Your AWS Cognito Admin session token has expired, is invalid, or you have not yet authenticated into the KitchenOS Admin Portal.
          </p>
        </div>

        <div className="flex flex-col sm:flex-row gap-3 justify-center pt-2">
          <Link
            href="/login"
            className="px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-semibold text-xs flex items-center justify-center gap-2 transition shadow-md shadow-emerald-900/20"
          >
            <LogIn className="w-4 h-4" />
            Sign In with Admin Account
          </Link>
          <button
            onClick={() => window.history.back()}
            className="px-5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold flex items-center justify-center gap-2 transition"
          >
            <ArrowLeft className="w-4 h-4" />
            Go Back
          </button>
        </div>
      </div>

      <div className="text-center text-xs text-zinc-400 font-mono">
        KitchenOS Gateway • AWS Cognito User Pool Authenticator
      </div>
    </div>
  );
}

