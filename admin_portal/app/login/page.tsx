"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { 
  Scale, 
  Lock, 
  Mail, 
  ShieldAlert, 
  Cpu, 
  Database, 
  ArrowRight, 
  Eye, 
  EyeOff, 
  Flame,
  CheckCircle2
} from "lucide-react";
import { ThemeToggle } from "@/components/ThemeToggle";
import { Turnstile } from "@marsidev/react-turnstile";

export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [turnstileToken, setTurnstileToken] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const siteKey = process.env.NEXT_PUBLIC_TURNSTILE_SITE_KEY?.trim();

  const togglePasswordVisibility = (e?: React.MouseEvent) => {
    if (e) {
      e.preventDefault();
      e.stopPropagation();
    }
    const input = document.getElementById("admin-password-input") as HTMLInputElement | null;
    if (input) {
      const willShow = input.type === "password";
      input.type = willShow ? "text" : "password";
      setShowPassword(willShow);
    } else {
      setShowPassword((prev) => !prev);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (siteKey && !turnstileToken) {
      setError("Please complete the security challenge verification before signing in.");
      return;
    }

    setLoading(true);

    try {
      const res = await fetch("/api/auth/login", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password, turnstileToken }),
      });

      const data = await res.json();

      if (!res.ok || data.error) {
        setError(data.error || "Authentication failed. Please verify credentials.");
      } else {
        // Full window navigation ensures the newly set session cookie is immediately sent
        const params = new URLSearchParams(window.location.search);
        const targetRedirect = params.get("redirect") || data.redirect || "/overview";
        window.location.href = targetRedirect;
      }
    } catch (err: any) {
      setError("Network or server connection error: " + err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen w-full flex flex-col lg:flex-row bg-white text-zinc-900">
      {/* Left Panel: Vibrant Orange Theme */}
      <div className="w-full lg:w-1/2 bg-gradient-to-br from-orange-600 via-orange-500 to-amber-600 text-white p-8 sm:p-14 flex flex-col justify-between relative overflow-hidden shadow-2xl">
        {/* Subtle decorative glow shapes */}
        <div className="absolute -top-24 -left-24 w-96 h-96 rounded-full bg-white/10 blur-3xl pointer-events-none" />
        <div className="absolute -bottom-24 -right-24 w-96 h-96 rounded-full bg-amber-400/20 blur-3xl pointer-events-none" />

        {/* Brand Header linking back to Landing page */}
        <Link href="/" className="relative z-10 flex items-center gap-3 group w-fit">
          <div className="w-11 h-11 rounded-2xl bg-white/20 backdrop-blur-md border border-white/30 flex items-center justify-center text-white shadow-inner group-hover:bg-white/30 transition">
            <Scale className="w-6 h-6" />
          </div>
          <div>
            <div className="text-xl font-extrabold tracking-tight flex items-center gap-2">
              KitchenOS
              <span className="text-[10px] uppercase font-bold px-2 py-0.5 rounded-full bg-white/20 border border-white/30 tracking-wider">
                Admin
              </span>
            </div>
            <p className="text-xs text-orange-100 font-medium group-hover:underline">← Back to Portal Home</p>
          </div>
        </Link>

        {/* Hero Narrative */}
        <div className="relative z-10 space-y-6 my-10 lg:my-0 max-w-lg">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white/15 border border-white/25 text-white text-xs font-semibold backdrop-blur-md">
            <Flame className="w-3.5 h-3.5 text-amber-200" />
            Central Hardware & Telemetry Control
          </div>

          <h1 className="text-3xl sm:text-4xl font-extrabold tracking-tight leading-tight text-white drop-shadow-sm">
            Real-Time Dual-ESP32 & DynamoDB Administration
          </h1>

          <p className="text-sm text-orange-100 leading-relaxed font-normal">
            Orchestrate 6-channel load cells, Node A display states, Node B gateways, Sunrom MLT-8530 PWM buzzer alarms, and live food pantry weights.
          </p>

          <div className="grid grid-cols-2 gap-4 pt-2">
            <div className="p-4 rounded-2xl bg-white/10 backdrop-blur-md border border-white/20 space-y-1 shadow-sm">
              <Cpu className="w-5 h-5 text-amber-200" />
              <div className="text-xs font-bold text-white mt-2">Dual ESP32 Mesh</div>
              <div className="text-[11px] text-orange-100">Inter-UART @ 115.2k</div>
            </div>
            <div className="p-4 rounded-2xl bg-white/10 backdrop-blur-md border border-white/20 space-y-1 shadow-sm">
              <Database className="w-5 h-5 text-amber-200" />
              <div className="text-xs font-bold text-white mt-2">Live DynamoDB</div>
              <div className="text-[11px] text-orange-100">Direct DocumentClient v3</div>
            </div>
          </div>
        </div>

        {/* Left Panel Footer */}
        <div className="relative z-10 flex items-center justify-between text-xs text-orange-100 pt-6 border-t border-white/20">
          <span>AWS SAM Production Infrastructure</span>
          <span className="font-mono text-white font-semibold">v3.4.1</span>
        </div>
      </div>

      {/* Right Panel: Crisp White Layout */}
      <div className="w-full lg:w-1/2 bg-white flex flex-col justify-between p-8 sm:p-14 relative">
        <div className="flex justify-between items-center">
          <div className="text-xs font-bold uppercase tracking-wider text-orange-600 font-mono">
            Admin Authentication
          </div>
          <ThemeToggle />
        </div>

        <div className="w-full max-w-md mx-auto my-8 lg:my-0 space-y-7">
          <div className="space-y-2">
            <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-orange-50 border border-orange-200 text-orange-700 text-xs font-bold">
              <Lock className="w-3.5 h-3.5" />
              Restricted Portal Access
            </div>
            <h2 className="text-3xl font-extrabold tracking-tight text-zinc-950">
              Sign In to Admin Portal
            </h2>
            <p className="text-xs text-zinc-500 leading-relaxed">
              Authenticate with your AWS Cognito account assigned to the <span className="font-mono text-orange-600 font-bold">Admins</span> group.
            </p>
          </div>

          {error && (
            <div className="p-4 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-xs flex items-start gap-3 shadow-sm animate-shake">
              <ShieldAlert className="w-4 h-4 shrink-0 mt-0.5 text-rose-600" />
              <span>{error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-5">
            {/* Email Input */}
            <div>
              <label className="block text-xs font-bold text-zinc-700 mb-1.5">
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
                  className="w-full pl-10 pr-4 py-3 rounded-xl bg-zinc-50 hover:bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-none focus:border-orange-500 focus:bg-white focus:ring-2 focus:ring-orange-500/10 transition shadow-sm font-medium"
                />
              </div>
            </div>

            {/* Password Input with Eye / EyeOff Icon Toggle */}
            <div>
              <div className="flex items-center justify-between mb-1.5">
                <label htmlFor="admin-password-input" className="block text-xs font-bold text-zinc-700">
                  Password
                </label>
                <button
                  type="button"
                  data-password-toggle="true"
                  onMouseDown={(e) => e.preventDefault()}
                  onClick={togglePasswordVisibility}
                  className="text-xs font-semibold text-orange-600 hover:text-orange-700 flex items-center gap-1.5 transition select-none cursor-pointer"
                >
                  {showPassword ? (
                    <>
                      <EyeOff className="w-3.5 h-3.5" />
                      Hide password
                    </>
                  ) : (
                    <>
                      <Eye className="w-3.5 h-3.5" />
                      Show password
                    </>
                  )}
                </button>
              </div>

              <div className="relative flex items-center">
                <Lock className="w-4 h-4 text-zinc-400 absolute left-3.5 pointer-events-none z-10" />
                <input
                  id="admin-password-input"
                  type={showPassword ? "text" : "password"}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                  placeholder="••••••••••••"
                  className="w-full pl-10 pr-12 py-3 rounded-xl bg-zinc-50 hover:bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-none focus:border-orange-500 focus:bg-white focus:ring-2 focus:ring-orange-500/10 transition shadow-sm font-medium"
                />
                <button
                  type="button"
                  data-password-toggle="true"
                  onMouseDown={(e) => e.preventDefault()}
                  onClick={togglePasswordVisibility}
                  className="absolute right-3 p-2 rounded-lg text-zinc-500 hover:text-orange-600 hover:bg-orange-50 active:scale-95 transition z-30 cursor-pointer flex items-center justify-center"
                  aria-label={showPassword ? "Hide password" : "Show password"}
                  title={showPassword ? "Hide password" : "Show password"}
                >
                  {showPassword ? (
                    <EyeOff className="w-4 h-4 text-orange-600" />
                  ) : (
                    <Eye className="w-4 h-4 text-zinc-500" />
                  )}
                </button>
              </div>
            </div>

            {/* Cloudflare Turnstile Verification */}
            {siteKey && (
              <div className="flex justify-center my-3">
                <Turnstile
                  siteKey={siteKey}
                  onSuccess={(token) => {
                    setTurnstileToken(token);
                    setError(null);
                  }}
                  onExpire={() => setTurnstileToken(null)}
                  onError={(err) => {
                    const code = typeof err === "string" ? err : (err as any)?.message || "";
                    if (code.includes("110200") || code.includes("110100") || code.includes("110110")) {
                      setError(`Security challenge domain error (${code}): This deployment domain is not registered in your Cloudflare Turnstile allowed domains.`);
                    } else if (code) {
                      setError(`Security challenge failed (Code: ${code}). Please verify your Cloudflare Turnstile domain settings.`);
                    } else {
                      setError("Security challenge failed. Please verify that this deployment domain is added to your Cloudflare Turnstile widget settings.");
                    }
                  }}
                  options={{
                    theme: "light",
                    size: "normal",
                    retry: "auto",
                    refreshExpired: "auto",
                  }}
                />
              </div>
            )}

            {/* Submit Button */}
            <button
              type="submit"
              disabled={loading || (Boolean(siteKey) && !turnstileToken)}
              className="w-full py-3 px-4 rounded-xl bg-orange-600 hover:bg-orange-500 active:bg-orange-700 text-white font-bold text-sm transition shadow-lg shadow-orange-600/25 disabled:opacity-50 flex items-center justify-center gap-2 cursor-pointer"
            >
              {loading ? "Authenticating with Cognito..." : "Sign In to KitchenOS Admin"}
              {!loading && <ArrowRight className="w-4 h-4" />}
            </button>
          </form>

          {/* Compliance & Security Note */}
          <div className="p-4 rounded-xl bg-orange-50/70 border border-orange-100 text-xs text-zinc-600 space-y-1">
            <div className="font-bold text-zinc-800 flex items-center gap-1.5">
              <CheckCircle2 className="w-3.5 h-3.5 text-orange-600" />
              Cognito Group Verification:
            </div>
            <p className="text-[11px] leading-relaxed text-zinc-500">
              Accounts must belong to the <span className="font-mono font-semibold text-orange-600">Admins</span> group defined in <span className="font-mono">template.yaml</span>. Standard app users will receive a 403 response.
            </p>
          </div>
        </div>

        {/* Right Panel Footer */}
        <div className="flex items-center justify-between text-xs text-zinc-400 pt-6 border-t border-zinc-100">
          <span>KitchenOS Cloud Administration</span>
          <span>© 2026 KitchenOS</span>
        </div>
      </div>
    </div>
  );
}
