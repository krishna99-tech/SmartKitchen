"use client";

import { useEffect, useRef, useState } from "react";
import QRCode from "qrcode";
import { Download, Sparkles, Scale, RefreshCw, Check } from "lucide-react";

export type QrThemeKey = "flame" | "amber" | "emerald" | "obsidian";

interface QrThemeConfig {
  name: string;
  dotColor1: string;
  dotColor2: string;
  eyeOuterColor: string;
  eyeInnerColor: string;
  badgeBg: string;
  badgeBorder: string;
  badgeIconColor: string;
}

const QR_THEMES: Record<QrThemeKey, QrThemeConfig> = {
  flame: {
    name: "Kitchen Flame",
    dotColor1: "#f97316", // Tailwind orange-500
    dotColor2: "#ea580c", // Tailwind orange-600
    eyeOuterColor: "#c2410c", // Tailwind orange-700
    eyeInnerColor: "#ea580c",
    badgeBg: "#ffffff",
    badgeBorder: "#ea580c",
    badgeIconColor: "#ea580c",
  },
  amber: {
    name: "Solar Amber",
    dotColor1: "#fbbf24", // Tailwind amber-400
    dotColor2: "#d97706", // Tailwind amber-600
    eyeOuterColor: "#b45309",
    eyeInnerColor: "#d97706",
    badgeBg: "#ffffff",
    badgeBorder: "#d97706",
    badgeIconColor: "#d97706",
  },
  emerald: {
    name: "IoT Emerald",
    dotColor1: "#34d399", // Tailwind emerald-400
    dotColor2: "#059669", // Tailwind emerald-600
    eyeOuterColor: "#047857",
    eyeInnerColor: "#059669",
    badgeBg: "#ffffff",
    badgeBorder: "#059669",
    badgeIconColor: "#059669",
  },
  obsidian: {
    name: "Obsidian Contrast",
    dotColor1: "#18181b", // Tailwind zinc-900
    dotColor2: "#27272a", // Tailwind zinc-800
    eyeOuterColor: "#ea580c", // Sharp orange eyes
    eyeInnerColor: "#ea580c",
    badgeBg: "#ffffff",
    badgeBorder: "#ea580c",
    badgeIconColor: "#ea580c",
  },
};

interface BrandedQrCodeProps {
  url: string;
  size?: number;
  showThemeSelector?: boolean;
  className?: string;
}

export function BrandedQrCode({
  url,
  size = 260,
  showThemeSelector = true,
  className = "",
}: BrandedQrCodeProps) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [selectedTheme, setSelectedTheme] = useState<QrThemeKey>("flame");
  const [downloading, setDownloading] = useState(false);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas || !url) return;

    try {
      // 1. Generate QR matrix with High Error Correction (30% recoverable)
      const qr = QRCode.create(url, { errorCorrectionLevel: "H" });
      const moduleCount = qr.modules.size;
      const marginModules = 3;
      const totalModules = moduleCount + marginModules * 2;

      // High-DPI canvas setup
      const scaleFactor = 3;
      const canvasSize = size * scaleFactor;
      canvas.width = canvasSize;
      canvas.height = canvasSize;
      const ctx = canvas.getContext("2d");
      if (!ctx) return;

      const cellSize = canvasSize / totalModules;
      const theme = QR_THEMES[selectedTheme];

      // Clear with clean background
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, canvasSize, canvasSize);

      // Create diagonal gradient for QR data dots
      const gradient = ctx.createLinearGradient(0, 0, canvasSize, canvasSize);
      gradient.addColorStop(0, theme.dotColor1);
      gradient.addColorStop(1, theme.dotColor2);

      // Calculate Center Cutout for Logo Badge
      const centerModule = moduleCount / 2;
      const cutoutRadiusModules = 3.8; // Cutout size in modules

      // Helper: check if coordinate is inside finder patterns (top-left, top-right, bottom-left)
      const isFinderPattern = (r: number, c: number) => {
        if (r < 7 && c < 7) return true; // Top-left
        if (r < 7 && c >= moduleCount - 7) return true; // Top-right
        if (r >= moduleCount - 7 && c < 7) return true; // Bottom-left
        return false;
      };

      // Helper: check if coordinate is inside center logo cutout
      const isCenterCutout = (r: number, c: number) => {
        const dist = Math.hypot(r - centerModule + 0.5, c - centerModule + 0.5);
        return dist < cutoutRadiusModules;
      };

      // 2. Draw Data Modules with organic rounded dots
      ctx.fillStyle = gradient;
      for (let r = 0; r < moduleCount; r++) {
        for (let c = 0; c < moduleCount; c++) {
          if (isFinderPattern(r, c) || isCenterCutout(r, c)) continue;

          if (qr.modules.get(r, c)) {
            const x = (c + marginModules) * cellSize;
            const y = (r + marginModules) * cellSize;
            const radius = cellSize * 0.42;

            ctx.beginPath();
            ctx.arc(x + cellSize / 2, y + cellSize / 2, radius, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      }

      // 3. Draw Stylized Modern Finder Pattern Eyes
      const drawEye = (startRow: number, startCol: number) => {
        const eyeX = (startCol + marginModules) * cellSize;
        const eyeY = (startRow + marginModules) * cellSize;
        const eyeSize = 7 * cellSize;

        // Outer Ring (Smooth Rounded Rectangle)
        ctx.fillStyle = theme.eyeOuterColor;
        ctx.beginPath();
        ctx.roundRect(eyeX, eyeY, eyeSize, eyeSize, cellSize * 1.8);
        ctx.fill();

        // Inner White Gap
        ctx.fillStyle = "#ffffff";
        ctx.beginPath();
        ctx.roundRect(
          eyeX + cellSize,
          eyeY + cellSize,
          eyeSize - cellSize * 2,
          eyeSize - cellSize * 2,
          cellSize * 1.2
        );
        ctx.fill();

        // Center Pupil Dot
        ctx.fillStyle = theme.eyeInnerColor;
        ctx.beginPath();
        ctx.roundRect(
          eyeX + cellSize * 2,
          eyeY + cellSize * 2,
          eyeSize - cellSize * 4,
          eyeSize - cellSize * 4,
          cellSize * 0.8
        );
        ctx.fill();
      };

      // Draw 3 Eyes
      drawEye(0, 0); // Top-Left
      drawEye(0, moduleCount - 7); // Top-Right
      drawEye(moduleCount - 7, 0); // Bottom-Left

      // 4. Draw Center Branded Logo Badge
      const badgeCenterX = canvasSize / 2;
      const badgeCenterY = canvasSize / 2;
      const badgeRadius = cellSize * 3.4;

      // Badge Outer Glow / Border
      ctx.save();
      ctx.shadowColor = "rgba(0, 0, 0, 0.15)";
      ctx.shadowBlur = 10;
      ctx.shadowOffsetY = 2;

      ctx.fillStyle = theme.badgeBg;
      ctx.beginPath();
      ctx.roundRect(
        badgeCenterX - badgeRadius,
        badgeCenterY - badgeRadius,
        badgeRadius * 2,
        badgeRadius * 2,
        badgeRadius * 0.4
      );
      ctx.fill();
      ctx.restore();

      // Badge Colored Outline
      ctx.strokeStyle = theme.badgeBorder;
      ctx.lineWidth = cellSize * 0.55;
      ctx.beginPath();
      ctx.roundRect(
        badgeCenterX - badgeRadius,
        badgeCenterY - badgeRadius,
        badgeRadius * 2,
        badgeRadius * 2,
        badgeRadius * 0.4
      );
      ctx.stroke();

      // Draw KitchenOS Scale Logo inside badge
      const iconSize = badgeRadius * 1.1;
      ctx.strokeStyle = theme.badgeIconColor;
      ctx.fillStyle = theme.badgeIconColor;
      ctx.lineWidth = cellSize * 0.45;
      ctx.lineCap = "round";
      ctx.lineJoin = "round";

      // Draw Center Pivot Pillar
      ctx.beginPath();
      ctx.moveTo(badgeCenterX, badgeCenterY - iconSize * 0.5);
      ctx.lineTo(badgeCenterX, badgeCenterY + iconSize * 0.55);
      ctx.stroke();

      // Draw Top Balance Beam
      ctx.beginPath();
      ctx.moveTo(badgeCenterX - iconSize * 0.55, badgeCenterY - iconSize * 0.25);
      ctx.lineTo(badgeCenterX + iconSize * 0.55, badgeCenterY - iconSize * 0.25);
      ctx.stroke();

      // Left Scale Pan
      const leftPanX = badgeCenterX - iconSize * 0.55;
      const panY = badgeCenterY + iconSize * 0.15;
      ctx.beginPath();
      ctx.moveTo(leftPanX, badgeCenterY - iconSize * 0.25);
      ctx.lineTo(leftPanX - iconSize * 0.2, panY);
      ctx.lineTo(leftPanX + iconSize * 0.2, panY);
      ctx.closePath();
      ctx.fill();

      // Right Scale Pan
      const rightPanX = badgeCenterX + iconSize * 0.55;
      ctx.beginPath();
      ctx.moveTo(rightPanX, badgeCenterY - iconSize * 0.25);
      ctx.lineTo(rightPanX - iconSize * 0.2, panY);
      ctx.lineTo(rightPanX + iconSize * 0.2, panY);
      ctx.closePath();
      ctx.fill();

      // Base Platform
      ctx.beginPath();
      ctx.moveTo(badgeCenterX - iconSize * 0.35, badgeCenterY + iconSize * 0.55);
      ctx.lineTo(badgeCenterX + iconSize * 0.35, badgeCenterY + iconSize * 0.55);
      ctx.stroke();
    } catch (err) {
      console.error("Custom QR Render Error:", err);
    }
  }, [url, size, selectedTheme]);

  const handleDownloadImage = () => {
    const canvas = canvasRef.current;
    if (!canvas) return;

    setDownloading(true);
    const link = document.createElement("a");
    link.download = `kitchenos-qr-${selectedTheme}.png`;
    link.href = canvas.toDataURL("image/png");
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    setTimeout(() => setDownloading(false), 1200);
  };

  return (
    <div className={`flex flex-col items-center ${className}`}>
      {/* Optional Theme Palette Switcher */}
      {showThemeSelector && (
        <div className="flex items-center gap-1.5 p-1 rounded-xl bg-zinc-100 dark:bg-zinc-800/80 border border-zinc-200 dark:border-zinc-700 mb-3.5 shadow-2xs">
          {(Object.keys(QR_THEMES) as QrThemeKey[]).map((key) => {
            const active = selectedTheme === key;
            const theme = QR_THEMES[key];
            return (
              <button
                key={key}
                type="button"
                onClick={() => setSelectedTheme(key)}
                className={`flex items-center gap-1.5 px-2.5 py-1 rounded-lg text-[11px] font-bold transition-all cursor-pointer ${
                  active
                    ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-white shadow-xs"
                    : "text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200"
                }`}
              >
                <span
                  className="w-2.5 h-2.5 rounded-full"
                  style={{
                    background: `linear-gradient(135deg, ${theme.dotColor1}, ${theme.dotColor2})`,
                  }}
                />
                <span className="hidden sm:inline">{theme.name.split(" ")[0]}</span>
              </button>
            );
          })}
        </div>
      )}

      {/* Styled Canvas Card */}
      <div className="relative p-3.5 rounded-3xl bg-white border border-zinc-200 dark:border-zinc-800 shadow-md hover:shadow-xl transition-shadow duration-300 flex flex-col items-center">
        <canvas
          ref={canvasRef}
          style={{ width: `${size}px`, height: `${size}px` }}
          className="rounded-2xl"
        />

        {/* High-Res PNG Download Button */}
        <button
          type="button"
          onClick={handleDownloadImage}
          className="mt-3 flex items-center gap-1.5 text-[11px] font-bold text-zinc-600 hover:text-orange-600 dark:text-zinc-400 dark:hover:text-orange-400 transition cursor-pointer"
        >
          {downloading ? (
            <>
              <Check className="w-3.5 h-3.5 text-emerald-500" />
              <span>Saved High-Res PNG!</span>
            </>
          ) : (
            <>
              <Download className="w-3.5 h-3.5" />
              <span>Save Artwork (.png)</span>
            </>
          )}
        </button>
      </div>
    </div>
  );
}

