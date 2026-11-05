"use client";

import { useState } from "react";
import { X, Check, Copy } from "lucide-react";

interface JsonModalProps {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  data: any;
  onSave?: (updatedJson: string) => Promise<void>;
  readOnly?: boolean;
}

export function JsonModal({
  isOpen,
  onClose,
  title,
  data,
  onSave,
  readOnly = false,
}: JsonModalProps) {
  const [text, setText] = useState(() => JSON.stringify(data, null, 2));
  const [copied, setCopied] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  if (!isOpen) return null;

  const handleCopy = () => {
    navigator.clipboard.writeText(text);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const handleSave = async () => {
    try {
      JSON.parse(text); // validate syntax
      setError(null);
      if (onSave) {
        setSaving(true);
        await onSave(text);
        setSaving(false);
        onClose();
      }
    } catch (e: any) {
      setError("Invalid JSON format: " + e.message);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 backdrop-blur-sm p-4">
      <div className="w-full max-w-2xl rounded-2xl bg-zinc-950 border border-zinc-800 shadow-2xl flex flex-col overflow-hidden max-h-[85vh]">
        {/* Modal Header */}
        <div className="px-6 py-4 border-b border-zinc-800 flex items-center justify-between">
          <h3 className="text-sm font-semibold text-white">{title}</h3>
          <div className="flex items-center gap-2">
            <button
              onClick={handleCopy}
              className="px-2.5 py-1 rounded bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 hover:text-white flex items-center gap-1.5 transition"
            >
              {copied ? <Check className="w-3.5 h-3.5 text-emerald-400" /> : <Copy className="w-3.5 h-3.5" />}
              {copied ? "Copied" : "Copy"}
            </button>
            <button
              onClick={onClose}
              className="p-1 rounded text-zinc-400 hover:text-white transition"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        {/* Modal Body */}
        <div className="flex-1 p-6 overflow-auto">
          {error && (
            <div className="mb-3 p-3 rounded-lg bg-rose-500/10 border border-rose-500/20 text-xs text-rose-400">
              {error}
            </div>
          )}
          <textarea
            value={text}
            onChange={(e) => setText(e.target.value)}
            disabled={readOnly}
            className="w-full h-96 p-4 rounded-xl bg-zinc-900/80 border border-zinc-800 text-xs font-mono text-emerald-400 focus:outline-none focus:border-emerald-500 selection:bg-emerald-500/30 resize-none"
            spellCheck={false}
          />
        </div>

        {/* Modal Footer */}
        <div className="px-6 py-4 border-t border-zinc-800 flex items-center justify-end gap-3 bg-zinc-950">
          <button
            onClick={onClose}
            className="px-4 py-2 rounded-lg bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 hover:bg-zinc-800 transition"
          >
            Cancel
          </button>
          {!readOnly && onSave && (
            <button
              onClick={handleSave}
              disabled={saving}
              className="px-4 py-2 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-xs font-semibold text-white transition disabled:opacity-50"
            >
              {saving ? "Saving..." : "Save to DynamoDB"}
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

