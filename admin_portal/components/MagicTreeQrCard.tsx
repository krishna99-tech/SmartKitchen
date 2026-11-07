"use client";

import { useState } from "react";
import { BrandedQrCode, QrThemeKey } from "./BrandedQrCode";
import { 
  RotateCw, 
  QrCode, 
  MousePointerClick,
  Sparkles,
  Smartphone,
  Touchpad
} from "lucide-react";

interface MagicTreeQrCardProps {
  url: string;
  className?: string;
}

export function MagicTreeQrCard({ url, className = "" }: MagicTreeQrCardProps) {
  const [isFlipped, setIsFlipped] = useState<boolean>(false);
  const [theme, setTheme] = useState<QrThemeKey>("flame");

  const themeConfig = {
    flame: {
      name: "Kitchen Flame",
      primary: "#ea580c",
      gradient: "from-orange-500 to-amber-600",
      glowBg: "bg-orange-500/15",
      ringBorder: "border-orange-500/30",
      ringBorderDashed: "border-orange-500/20",
      shadow: "shadow-orange-500/30",
      pillBg: "bg-orange-500/10",
      pillText: "text-orange-600 dark:text-orange-400",
      pillBorder: "border-orange-500/20",
      btnBg: "bg-orange-600 hover:bg-orange-500 text-white",
    },
    amber: {
      name: "Solar Amber",
      primary: "#d97706",
      gradient: "from-amber-400 to-orange-500",
      glowBg: "bg-amber-500/15",
      ringBorder: "border-amber-500/30",
      ringBorderDashed: "border-amber-500/20",
      shadow: "shadow-amber-500/30",
      pillBg: "bg-amber-500/10",
      pillText: "text-amber-600 dark:text-amber-400",
      pillBorder: "border-amber-500/20",
      btnBg: "bg-amber-600 hover:bg-amber-500 text-white",
    },
    emerald: {
      name: "Spring Emerald",
      primary: "#059669",
      gradient: "from-emerald-400 to-teal-600",
      glowBg: "bg-emerald-500/15",
      ringBorder: "border-emerald-500/30",
      ringBorderDashed: "border-emerald-500/20",
      shadow: "shadow-emerald-500/30",
      pillBg: "bg-emerald-500/10",
      pillText: "text-emerald-600 dark:text-emerald-400",
      pillBorder: "border-emerald-500/20",
      btnBg: "bg-emerald-600 hover:bg-emerald-500 text-white",
    },
    obsidian: {
      name: "Cyber Obsidian",
      primary: "#4f46e5",
      gradient: "from-indigo-500 to-sky-500",
      glowBg: "bg-indigo-500/15",
      ringBorder: "border-indigo-500/30",
      ringBorderDashed: "border-indigo-500/20",
      shadow: "shadow-indigo-500/30",
      pillBg: "bg-indigo-500/10",
      pillText: "text-indigo-600 dark:text-indigo-400",
      pillBorder: "border-indigo-500/20",
      btnBg: "bg-zinc-900 hover:bg-zinc-800 text-white dark:bg-white dark:text-zinc-900",
    },
  }[theme];

  return (
    <div className={`flex flex-col items-center select-none ${className}`}>
      {/* Palette Selector */}
      <div className="flex items-center gap-1.5 p-1 rounded-2xl bg-zinc-100 dark:bg-zinc-800/80 border border-zinc-200 dark:border-zinc-700 mb-4 shadow-xs">
        {(
          [
            { id: "flame", label: "Flame", dot: "bg-orange-500" },
            { id: "amber", label: "Amber", dot: "bg-amber-500" },
            { id: "emerald", label: "Emerald", dot: "bg-emerald-500" },
            { id: "obsidian", label: "Cyber", dot: "bg-indigo-500" },
          ] as const
        ).map((item) => (
          <button
            key={item.id}
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              setTheme(item.id);
            }}
            className={`flex items-center gap-1.5 px-3 py-1 rounded-xl text-xs font-bold transition-all cursor-pointer ${
              theme === item.id
                ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-white shadow-xs scale-102"
                : "text-zinc-500 hover:text-zinc-900 dark:hover:text-zinc-100"
            }`}
          >
            <span className={`w-2 h-2 rounded-full ${item.dot}`} />
            <span>{item.label}</span>
          </button>
        ))}
      </div>

      {/* 3D Flip Card Container */}
      <div
        style={{ perspective: 1200 }}
        className="w-[280px] sm:w-[310px] h-[370px] relative cursor-pointer group"
        onClick={() => setIsFlipped((prev) => !prev)}
      >
        <div
          style={{
            transformStyle: "preserve-3d",
            transform: isFlipped ? "rotateY(180deg)" : "rotateY(0deg)",
          }}
          className="w-full h-full relative transition-transform duration-700 ease-[cubic-bezier(0.34,1.56,0.64,1)]"
        >
          {/* ============================================================= */}
          {/* FRONT FACE: Hand Click Tap Motion Card */}
          {/* ============================================================= */}
          <div
            style={{ backfaceVisibility: "hidden" }}
            className="absolute inset-0 w-full h-full rounded-3xl p-6 bg-gradient-to-b from-white via-orange-50/30 to-white dark:from-zinc-900 dark:via-zinc-950 dark:to-zinc-900 border border-orange-200/80 dark:border-zinc-800 shadow-xl flex flex-col justify-between items-center text-center overflow-hidden"
          >
            {/* Ambient Background Glow */}
            <div
              className="absolute -top-16 -right-16 w-44 h-44 rounded-full blur-3xl opacity-30 pointer-events-none"
              style={{ backgroundColor: themeConfig.primary }}
            />

            {/* Header Badge */}
            <div className="w-full flex items-center justify-between z-10">
              <div className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-white/80 dark:bg-zinc-800/80 border border-zinc-200 dark:border-zinc-700 backdrop-blur-md shadow-xs">
                <Sparkles className="w-3.5 h-3.5 text-orange-500" />
                <span className="text-[11px] font-extrabold tracking-tight text-zinc-900 dark:text-white">
                  Interactive Card
                </span>
              </div>
              <span className={`text-[10px] uppercase font-black px-2 py-0.5 rounded-full border ${themeConfig.pillBg} ${themeConfig.pillText} ${themeConfig.pillBorder}`}>
                Tap to Flip
              </span>
            </div>

            {/* Center: Hand Click Icon with Surrounding Radiating Motion */}
            <div className="relative flex-1 flex flex-col items-center justify-center my-3 w-full">
              {/* Outer Dashed Radar Ring (Slow Ambient Rotation) */}
              <div
                className={`absolute w-44 h-44 rounded-full border-2 border-dashed ${themeConfig.ringBorderDashed} animate-spin-slow pointer-events-none`}
              />

              {/* Middle Concentric Ripple Pulse Ring */}
              <div
                className={`absolute w-32 h-32 rounded-full border-2 ${themeConfig.ringBorder} animate-ping pointer-events-none opacity-40`}
                style={{ animationDuration: "2.4s" }}
              />

              {/* Secondary Pulsing Ring */}
              <div
                className={`absolute w-24 h-24 rounded-full border ${themeConfig.ringBorder} animate-pulse pointer-events-none`}
              />

              {/* Centered Glowing Hand Icon Button */}
              <div className="relative z-10 flex flex-col items-center">
                <div
                  className={`w-18 h-18 rounded-3xl bg-gradient-to-br ${themeConfig.gradient} text-white shadow-2xl ${themeConfig.shadow} flex items-center justify-center transform group-hover:scale-110 active:scale-95 transition-all duration-300 ring-4 ring-white dark:ring-zinc-900`}
                >
                  <MousePointerClick className="w-9 h-9 animate-bounce-subtle" />
                </div>

                <div className="mt-4 space-y-1">
                  <p className="font-extrabold text-sm text-zinc-900 dark:text-white tracking-tight">
                    Click Card to Flip
                  </p>
                  <p className="text-[11px] text-zinc-500 dark:text-zinc-400">
                    Reveals camera-ready QR code
                  </p>
                </div>
              </div>
            </div>
          </div>

          {/* ============================================================= */}
          {/* BACK FACE: High-Contrast Scannable Branded QR Code */}
          {/* ============================================================= */}
          <div
            style={{
              backfaceVisibility: "hidden",
              transform: "rotateY(180deg)",
            }}
            className="absolute inset-0 w-full h-full rounded-3xl p-5 bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 shadow-xl flex flex-col justify-between items-center text-center overflow-hidden"
          >
            {/* Header */}
            <div className="w-full flex items-center justify-between mb-1">
              <div className="flex items-center gap-1.5 text-xs font-bold text-zinc-900 dark:text-white">
                <QrCode className="w-4 h-4 text-orange-500" />
                <span>Camera Ready QR</span>
              </div>
              <span className="text-[10px] font-extrabold px-2 py-0.5 rounded bg-emerald-100 dark:bg-emerald-950/80 text-emerald-600 dark:text-emerald-400">
                100% Scannable
              </span>
            </div>

            {/* Canvas QR Component */}
            <div className="my-auto py-1">
              <BrandedQrCode
                url={url}
                size={195}
                showThemeSelector={false}
              />
            </div>

            {/* Subtle Flip Back Hint */}
            <p className="text-[11px] font-semibold text-zinc-400 hover:text-zinc-600 dark:hover:text-zinc-300 flex items-center justify-center gap-1.5 transition-colors pb-1">
              <RotateCw className="w-3 h-3" />
              <span>Click card to flip back</span>
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
