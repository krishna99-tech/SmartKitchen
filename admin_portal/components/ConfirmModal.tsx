"use client";

import { useEffect, ReactNode } from "react";
import { AlertTriangle, Trash2, ShieldAlert, Info, X, Loader2 } from "lucide-react";

export interface ConfirmModalDetailItem {
  label: string;
  value: ReactNode;
  warning?: boolean;
}

export interface ConfirmModalProps {
  isOpen: boolean;
  onClose: () => void;
  onConfirm: () => Promise<void> | void;
  title: string;
  description?: ReactNode;
  confirmText?: string;
  cancelText?: string;
  variant?: "danger" | "warning" | "info" | "neutral";
  details?: ConfirmModalDetailItem[];
  isLoading?: boolean;
}

export function ConfirmModal({
  isOpen,
  onClose,
  onConfirm,
  title,
  description,
  confirmText = "Confirm",
  cancelText = "Cancel",
  variant = "danger",
  details,
  isLoading = false,
}: ConfirmModalProps) {
  // Close on Escape key press
  useEffect(() => {
    function handleKeyDown(e: KeyboardEvent) {
      if (!isOpen) return;
      if (e.key === "Escape" && !isLoading) {
        onClose();
      }
    }
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isOpen, isLoading, onClose]);

  if (!isOpen) return null;

  // Icon and badge styling based on variant
  const getIconAndColors = () => {
    switch (variant) {
      case "danger":
        return {
          icon: <Trash2 className="w-5 h-5 text-rose-500" />,
          iconBg: "bg-rose-500/10 border-rose-500/20 text-rose-500",
          buttonBg: "bg-rose-600 hover:bg-rose-700 text-white",
        };
      case "warning":
        return {
          icon: <AlertTriangle className="w-5 h-5 text-amber-500" />,
          iconBg: "bg-amber-500/10 border-amber-500/20 text-amber-500",
          buttonBg: "bg-amber-600 hover:bg-amber-700 text-white",
        };
      case "info":
        return {
          icon: <Info className="w-5 h-5 text-blue-500" />,
          iconBg: "bg-blue-500/10 border-blue-500/20 text-blue-500",
          buttonBg: "bg-zinc-900 hover:bg-black dark:bg-white dark:text-black dark:hover:bg-zinc-200 text-white",
        };
      default:
        return {
          icon: <ShieldAlert className="w-5 h-5 text-zinc-700 dark:text-zinc-300" />,
          iconBg: "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-900 dark:text-white",
          buttonBg: "bg-zinc-900 hover:bg-black dark:bg-white dark:text-black dark:hover:bg-zinc-200 text-white",
        };
    }
  };

  const { icon, iconBg, buttonBg } = getIconAndColors();

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="confirm-modal-title"
      className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs animate-in fade-in duration-150"
      onClick={(e) => {
        if (e.target === e.currentTarget && !isLoading) {
          onClose();
        }
      }}
    >
      <div className="relative w-full max-w-lg bg-white dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 rounded-2xl shadow-2xl overflow-hidden p-6 space-y-5 animate-in zoom-in-95 duration-150">
        {/* Top Header Section */}
        <div className="flex items-start justify-between gap-4">
          <div className="flex items-start gap-3.5">
            <div
              className={`w-11 h-11 rounded-xl border flex items-center justify-center shrink-0 shadow-xs ${iconBg}`}
            >
              {icon}
            </div>
            <div>
              <h3
                id="confirm-modal-title"
                className="text-base font-bold text-zinc-900 dark:text-white leading-tight"
              >
                {title}
              </h3>
              {description && (
                <div className="text-xs text-zinc-600 dark:text-zinc-400 mt-1 leading-relaxed">
                  {description}
                </div>
              )}
            </div>
          </div>

          <button
            onClick={onClose}
            disabled={isLoading}
            className="p-1 rounded-lg text-zinc-400 hover:text-zinc-700 dark:hover:text-zinc-200 transition disabled:opacity-50 cursor-pointer"
            aria-label="Close confirmation"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Highlighted Item Details Card */}
        {details && details.length > 0 && (
          <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-900/70 border border-zinc-200 dark:border-zinc-800 space-y-2 text-xs">
            {details.map((item, idx) => (
              <div
                key={idx}
                className="flex items-start justify-between gap-3 text-zinc-600 dark:text-zinc-400"
              >
                <span className="font-medium text-zinc-500 dark:text-zinc-400 shrink-0">
                  {item.label}:
                </span>
                <span
                  className={`font-mono text-right break-all ${
                    item.warning
                      ? "text-rose-600 dark:text-rose-400 font-semibold"
                      : "text-zinc-900 dark:text-zinc-100 font-semibold"
                  }`}
                >
                  {item.value}
                </span>
              </div>
            ))}
          </div>
        )}

        {/* Footer Actions */}
        <div className="flex items-center justify-end gap-3 pt-2">
          <button
            type="button"
            onClick={onClose}
            disabled={isLoading}
            className="px-4 py-2 rounded-xl text-xs font-semibold text-zinc-700 dark:text-zinc-300 bg-zinc-100 dark:bg-zinc-900 hover:bg-zinc-200 dark:hover:bg-zinc-800 border border-zinc-200 dark:border-zinc-800 transition disabled:opacity-50 cursor-pointer"
          >
            {cancelText}
          </button>

          <button
            type="button"
            onClick={async () => {
              await onConfirm();
            }}
            disabled={isLoading}
            className={`px-4 py-2 rounded-xl text-xs font-semibold shadow-sm transition flex items-center gap-2 cursor-pointer disabled:opacity-60 ${buttonBg}`}
          >
            {isLoading && <Loader2 className="w-3.5 h-3.5 animate-spin" />}
            <span>{confirmText}</span>
          </button>
        </div>
      </div>
    </div>
  );
}

