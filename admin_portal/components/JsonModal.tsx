"use client";

import { useState, useEffect } from "react";
import { X, Check, Copy, LayoutGrid, Code, Cpu, Database, User, Calendar, Sliders, Shield, Mail } from "lucide-react";
import { Badge } from "./Badge";
import { getUserDirectory, UserDirectoryMap } from "@/lib/actions/users";

interface JsonModalProps {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  data: any;
  onSave?: (updatedJson: string) => Promise<void>;
  readOnly?: boolean;
  userMap?: UserDirectoryMap;
}

export function JsonModal({
  isOpen,
  onClose,
  title,
  data,
  onSave,
  readOnly = false,
  userMap,
}: JsonModalProps) {
  const [viewMode, setViewMode] = useState<"card" | "json">("card");
  const [text, setText] = useState(() => JSON.stringify(data, null, 2));
  const [copied, setCopied] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [userDirectory, setUserDirectory] = useState<UserDirectoryMap>(userMap || {});

  useEffect(() => {
    if (userMap && Object.keys(userMap).length > 0) {
      setUserDirectory(userMap);
      return;
    }
    let isMounted = true;
    getUserDirectory().then((map) => {
      if (isMounted && map) {
        setUserDirectory(map);
      }
    }).catch(() => {});
    return () => { isMounted = false; };
  }, [userMap]);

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

  // Helper: Detect specific data patterns to render rich cards
  const isDeviceItem = data && (data.deviceId || (data.labels && Array.isArray(data.labels)));
  const labels: any[] = Array.isArray(data?.labels) ? data.labels : [];

  // Resolve Owner / User identity from Cognito map
  const ownerIdValue = data?.ownerId || data?.userId || data?.sub;
  const ownerInfo = ownerIdValue ? userDirectory[String(ownerIdValue)] : null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/75 backdrop-blur-sm p-4">
      <div className="w-full max-w-2xl rounded-2xl bg-zinc-950 border border-zinc-800 shadow-2xl flex flex-col overflow-hidden max-h-[85vh]">
        {/* Modal Header */}
        <div className="px-6 py-4 border-b border-zinc-800 flex items-center justify-between bg-zinc-950">
          <div className="flex items-center gap-3">
            <h3 className="text-sm font-semibold text-white">{title}</h3>
            {/* View Mode Toggle Switch */}
            <div className="flex items-center rounded-lg bg-zinc-900 border border-zinc-800 p-0.5">
              <button
                type="button"
                onClick={() => setViewMode("card")}
                className={`px-2.5 py-1 rounded-md text-xs font-medium flex items-center gap-1.5 transition ${
                  viewMode === "card"
                    ? "bg-zinc-800 text-white shadow-sm"
                    : "text-zinc-400 hover:text-zinc-200"
                }`}
              >
                <LayoutGrid className="w-3.5 h-3.5" />
                <span>Card Layout</span>
              </button>
              <button
                type="button"
                onClick={() => setViewMode("json")}
                className={`px-2.5 py-1 rounded-md text-xs font-medium flex items-center gap-1.5 transition ${
                  viewMode === "json"
                    ? "bg-zinc-800 text-white shadow-sm"
                    : "text-zinc-400 hover:text-zinc-200"
                }`}
              >
                <Code className="w-3.5 h-3.5" />
                <span>JSON Editor</span>
              </button>
            </div>
          </div>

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

        {/* Owner / User Identity Banner (Visible in both Card & JSON Editor) */}
        {ownerIdValue && (
          <div className="px-6 py-2.5 bg-emerald-950/20 border-b border-emerald-500/20 flex flex-wrap items-center justify-between gap-2">
            <div className="flex items-center gap-2.5 min-w-0">
              <div className="w-6 h-6 rounded-md bg-emerald-500/20 border border-emerald-500/40 flex items-center justify-center text-emerald-400 shrink-0">
                <User className="w-3.5 h-3.5" />
              </div>
              <div className="min-w-0 flex items-center gap-2 flex-wrap text-xs">
                <span className="font-bold text-white">
                  {ownerInfo ? ownerInfo.name : "Cognito Account"}
                </span>
                {ownerInfo?.email && (
                  <span className="text-zinc-400 flex items-center gap-1 font-sans">
                    <Mail className="w-3 h-3 text-emerald-400 shrink-0" />
                    <span>{ownerInfo.email}</span>
                  </span>
                )}
                <span className="text-[10px] font-mono text-zinc-500 bg-zinc-900 px-1.5 py-0.5 rounded border border-zinc-800">
                  {String(ownerIdValue)}
                </span>
              </div>
            </div>
            <span className="text-[10px] font-mono font-semibold uppercase tracking-wider text-emerald-400 bg-emerald-500/10 px-2 py-0.5 rounded border border-emerald-500/20">
              {data.ownerId ? "Device Owner" : "Assigned User"}
            </span>
          </div>
        )}

        {/* Modal Body */}
        <div className="flex-1 p-6 overflow-auto bg-zinc-950/60">
          {error && (
            <div className="mb-4 p-3 rounded-lg bg-rose-500/10 border border-rose-500/20 text-xs text-rose-400">
              {error}
            </div>
          )}

          {viewMode === "card" ? (
            <div className="space-y-5">
              {/* Device Overview Banner */}
              {data.deviceId && (
                <div className="p-4 rounded-xl bg-zinc-900/80 border border-zinc-800 flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-xl bg-emerald-500/10 border border-emerald-500/20 flex items-center justify-center text-emerald-400">
                      <Cpu className="w-5 h-5" />
                    </div>
                    <div>
                      <h4 className="text-sm font-bold text-white font-mono">{data.deviceId}</h4>
                      <p className="text-[11px] text-zinc-400">
                        {data.configured ? "Configured & Active" : "Unconfigured / Fresh Node"} • {labels.length} Configured Scales
                      </p>
                    </div>
                  </div>
                  <Badge variant={data.isOnline ? "success" : "neutral"}>
                    {data.isOnline ? "ONLINE" : "OFFLINE"}
                  </Badge>
                </div>
              )}

              {/* Top Attribute Cards Grid */}
              <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-3">
                {Object.entries(data).map(([key, val]) => {
                  if (key === "labels" || (typeof val === "object" && val !== null)) return null;

                  const isUserField = key === "ownerId" || key === "userId" || Boolean(userDirectory[String(val)]);
                  const userDetail = userDirectory[String(val)];

                  if (isUserField) {
                    return (
                      <div
                        key={key}
                        className="p-3.5 rounded-xl bg-emerald-950/20 border border-emerald-500/30 space-y-1 sm:col-span-2"
                      >
                        <div className="flex items-center justify-between">
                          <span className="text-[11px] font-mono text-emerald-400 uppercase tracking-wider flex items-center gap-1.5">
                            <User className="w-3 h-3" />
                            {key}
                          </span>
                          <span className="text-[10px] font-mono text-emerald-300">
                            Cognito User Account
                          </span>
                        </div>
                        <div className="pt-0.5 space-y-0.5">
                          <p className="text-xs font-bold text-white">
                            {userDetail ? userDetail.name : "Cognito User"}
                          </p>
                          {userDetail?.email && (
                            <p className="text-[11px] text-zinc-400 flex items-center gap-1">
                              <Mail className="w-3 h-3 text-emerald-400 shrink-0" />
                              <span>{userDetail.email}</span>
                            </p>
                          )}
                          <p className="text-[10px] font-mono text-zinc-500 truncate pt-1">
                            UUID: {String(val ?? "null")}
                          </p>
                        </div>
                      </div>
                    );
                  }

                  return (
                    <div
                      key={key}
                      className="p-3.5 rounded-xl bg-zinc-900/60 border border-zinc-800/80 space-y-1"
                    >
                      <span className="text-[11px] font-mono text-zinc-500 uppercase tracking-wider block truncate">
                        {key}
                      </span>
                      <span className="text-xs font-semibold text-zinc-200 font-mono block truncate">
                        {typeof val === "boolean" ? (val ? "true" : "false") : String(val ?? "null")}
                      </span>
                    </div>
                  );
                })}
              </div>

              {/* Configured Scale Labels Grid (Card Layout instead of JSON array) */}
              {labels.length > 0 && (
                <div className="space-y-3 pt-2">
                  <div className="flex items-center justify-between">
                    <h4 className="text-xs font-bold text-zinc-300 uppercase tracking-wider flex items-center gap-1.5">
                      <Database className="w-3.5 h-3.5 text-emerald-400" />
                      Configured Load Cell Channels ({labels.length})
                    </h4>
                    <span className="text-[11px] text-zinc-500 font-mono">HX711 Calibration & Limits</span>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    {labels.map((lbl: any, idx: number) => {
                      const name = lbl.name || lbl.material || lbl.materialName || `Scale #${idx + 1}`;
                      const cap = lbl.capacity ?? 0;
                      const limit = lbl.weeklyLimit ?? 0;
                      return (
                        <div
                          key={idx}
                          className="p-4 rounded-xl bg-zinc-900/90 border border-zinc-800 space-y-2.5 relative group hover:border-zinc-700 transition"
                        >
                          <div className="flex items-center justify-between">
                            <span className="px-2 py-0.5 rounded bg-zinc-800 text-[10px] font-mono font-bold text-zinc-400">
                              Channel #{idx + 1}
                            </span>
                            <span className="text-xs font-bold text-emerald-400 font-mono">
                              {name}
                            </span>
                          </div>

                          <div className="grid grid-cols-2 gap-2 text-xs pt-1 border-t border-zinc-800/60">
                            <div>
                              <p className="text-[10px] text-zinc-500 uppercase tracking-wider">Capacity</p>
                              <p className="font-mono text-zinc-200 font-semibold">{cap}g</p>
                            </div>
                            <div>
                              <p className="text-[10px] text-zinc-500 uppercase tracking-wider">Weekly Limit</p>
                              <p className="font-mono text-amber-400 font-semibold">{limit}g/wk</p>
                            </div>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>
          ) : (
            <textarea
              value={text}
              onChange={(e) => setText(e.target.value)}
              disabled={readOnly}
              className="w-full h-96 p-4 rounded-xl bg-zinc-900/80 border border-zinc-800 text-xs font-mono text-emerald-400 focus:outline-none focus:border-emerald-500 selection:bg-emerald-500/30 resize-none"
              spellCheck={false}
            />
          )}
        </div>

        {/* Modal Footer */}
        <div className="px-6 py-4 border-t border-zinc-800 flex items-center justify-between bg-zinc-950">
          <span className="text-[11px] text-zinc-500 font-mono">
            {viewMode === "card" ? "Showing interactive visual card layout" : "Raw JSON editing mode"}
          </span>
          <div className="flex items-center gap-3">
            <button
              onClick={onClose}
              className="px-4 py-2 rounded-lg bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 hover:bg-zinc-800 transition"
            >
              Close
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
    </div>
  );
}
