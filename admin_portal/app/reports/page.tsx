"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { getDevices } from "@/lib/actions/devices";
import { 
  getReportSchedules, 
  saveReportSchedule, 
  deleteReportSchedule, 
  toggleReportSchedule, 
  triggerReportScheduleNow, 
  sendReportNow, 
  downloadReportCsv,
  downloadReportPdf
} from "@/lib/actions/reports";
import { DeviceItem, ReportScheduleItem } from "@/lib/types";
import { 
  FileSpreadsheet, 
  FileText,
  Mail, 
  Calendar, 
  Clock, 
  Send, 
  Plus, 
  X, 
  Check, 
  Trash2, 
  Play, 
  Pause, 
  Download, 
  RefreshCw, 
  ShieldCheck, 
  Cpu, 
  CheckCircle2, 
  AlertCircle,
  HelpCircle,
  Sliders,
  Sparkles
} from "lucide-react";
import { ConfirmModal } from "@/components/ConfirmModal";

export default function ReportsPage() {
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [schedules, setSchedules] = useState<ReportScheduleItem[]>([]);
  const [loading, setLoading] = useState(true);

  // Form State
  const [selectedDevice, setSelectedDevice] = useState<string>("all");
  const [dateMode, setDateMode] = useState<"preset" | "single" | "range">("preset");
  const [selectedPreset, setSelectedPreset] = useState<"today" | "yesterday" | "last_7_days" | "this_month">("today");
  
  const todayStr = new Date().toISOString().split("T")[0];
  const yesterdayStr = new Date(Date.now() - 86400000).toISOString().split("T")[0];
  
  const [singleDate, setSingleDate] = useState<string>(todayStr);
  const [startDate, setStartDate] = useState<string>(yesterdayStr);
  const [endDate, setEndDate] = useState<string>(todayStr);

  // Multi-recipient emails state
  const [recipients, setRecipients] = useState<string[]>(["electrogadgedc@gmail.com"]);
  const [emailInput, setEmailInput] = useState<string>("");
  const [scheduleName, setScheduleName] = useState<string>("");

  // Processing indicators
  const [sendingNow, setSendingNow] = useState(false);
  const [savingSchedule, setSavingSchedule] = useState(false);
  const [downloading, setDownloading] = useState(false);
  const [downloadingPdf, setDownloadingPdf] = useState(false);
  const [actionLoadingId, setActionLoadingId] = useState<string | null>(null);

  // Feedback notifications
  const [notice, setNotice] = useState<string | null>(null);
  const [errorNotice, setErrorNotice] = useState<string | null>(null);

  // Modal confirmation
  const [confirmModal, setConfirmModal] = useState<{
    isOpen: boolean;
    title: string;
    description: React.ReactNode;
    confirmText: string;
    variant: "danger" | "warning" | "info";
    onConfirm: () => Promise<void>;
  } | null>(null);

  useEffect(() => {
    loadInitialData();
  }, []);

  async function loadInitialData() {
    setLoading(true);
    try {
      const [devRes, schedRes] = await Promise.all([
        getDevices(),
        getReportSchedules(),
      ]);

      if (devRes && devRes.devices) {
        setDevices(devRes.devices);
      }
      if (schedRes.success && schedRes.schedules) {
        setSchedules(schedRes.schedules);
      }
    } catch (err: any) {
      setErrorNotice(err.message || "Failed to load reports data.");
    } finally {
      setLoading(false);
    }
  }

  // Calculate active date strings based on mode
  function getEffectiveDateRange() {
    if (dateMode === "preset") {
      if (selectedPreset === "today") return { start: todayStr, end: todayStr, label: "Today (IST)" };
      if (selectedPreset === "yesterday") return { start: yesterdayStr, end: yesterdayStr, label: "Yesterday (IST)" };
      if (selectedPreset === "last_7_days") {
        const s7 = new Date(Date.now() - 7 * 86400000).toISOString().split("T")[0];
        return { start: s7, end: todayStr, label: "Past 7 Days (IST)" };
      }
      if (selectedPreset === "this_month") {
        const m = new Date();
        const startOfMonth = `${m.getFullYear()}-${String(m.getMonth() + 1).padStart(2, "0")}-01`;
        return { start: startOfMonth, end: todayStr, label: "This Month (IST)" };
      }
    } else if (dateMode === "single") {
      return { start: singleDate, end: singleDate, label: singleDate };
    } else {
      return { start: startDate, end: endDate, label: `${startDate} to ${endDate}` };
    }
    return { start: todayStr, end: todayStr, label: todayStr };
  }

  // Handle adding email chip
  function handleAddEmail() {
    const val = emailInput.trim().toLowerCase();
    if (!val) return;
    if (!val.includes("@") || !val.includes(".")) {
      setErrorNotice("Please enter a valid email address.");
      return;
    }
    if (recipients.includes(val)) {
      setEmailInput("");
      return;
    }
    setRecipients([...recipients, val]);
    setEmailInput("");
    setErrorNotice(null);
  }

  function handleRemoveEmail(emailToRemove: string) {
    setRecipients(recipients.filter(e => e !== emailToRemove));
  }

  function handleAddOwnerEmail() {
    const activeDev = devices.find(d => d.deviceId === selectedDevice);
    if (activeDev?.reportEmail) {
      if (!recipients.includes(activeDev.reportEmail)) {
        setRecipients([...recipients, activeDev.reportEmail]);
        setNotice(`Added owner email: ${activeDev.reportEmail}`);
      }
    } else {
      setNotice("No dedicated owner email associated with this appliance.");
    }
  }

  // ACTION 1: Send CSV Now
  async function handleSendNow() {
    if (recipients.length === 0) {
      setErrorNotice("Please add at least one recipient email address.");
      return;
    }

    const { start, end } = getEffectiveDateRange();
    const devObj = devices.find(d => d.deviceId === selectedDevice);
    const devName = selectedDevice === "all" ? "All Fleet Appliances" : (devObj?.deviceName || selectedDevice);

    setSendingNow(true);
    setNotice(null);
    setErrorNotice(null);

    try {
      const res = await sendReportNow({
        deviceId: selectedDevice,
        deviceName: devName,
        startDate: start,
        endDate: end,
        recipients,
      });

      if (res.success) {
        setNotice(res.message || "Report sent successfully!");
      } else {
        setErrorNotice(res.error || "Failed to send report.");
      }
    } catch (err: any) {
      setErrorNotice(err.message || "An unexpected error occurred while sending report.");
    } finally {
      setSendingNow(false);
    }
  }

  // ACTION 2: Save & Send Later (Every Day Schedule)
  async function handleSaveSchedule() {
    if (recipients.length === 0) {
      setErrorNotice("Please add at least one recipient email address.");
      return;
    }

    const devObj = devices.find(d => d.deviceId === selectedDevice);
    const devName = selectedDevice === "all" ? "All Fleet Appliances" : (devObj?.deviceName || selectedDevice);
    const { start, end } = getEffectiveDateRange();

    setSavingSchedule(true);
    setNotice(null);
    setErrorNotice(null);

    try {
      const dateRangeType = dateMode === "preset" ? selectedPreset : (dateMode === "single" ? "today" : "custom");
      const res = await saveReportSchedule({
        name: scheduleName.trim() || `Daily Digest - ${selectedDevice === "all" ? "Fleet" : devName}`,
        deviceId: selectedDevice,
        deviceName: devName,
        frequency: "daily",
        recipients,
        dateRangeType: dateRangeType as any,
        startDate: dateMode === "range" ? start : null,
        endDate: dateMode === "range" ? end : null,
        enabled: true,
      });

      if (res.success) {
        setNotice("Automated Daily Schedule activated! Reports will be dispatched daily via SES us-east-1 at Midnight (12:00 AM IST).");
        setScheduleName("");
        await loadInitialData();
      } else {
        setErrorNotice(res.error || "Failed to save schedule.");
      }
    } catch (err: any) {
      setErrorNotice(err.message || "An unexpected error occurred.");
    } finally {
      setSavingSchedule(false);
    }
  }

  // ACTION 3: Direct CSV Download
  async function handleDownloadNow() {
    const { start, end } = getEffectiveDateRange();
    const devObj = devices.find(d => d.deviceId === selectedDevice);
    const devName = selectedDevice === "all" ? "All Fleet Appliances" : (devObj?.deviceName || selectedDevice);

    setDownloading(true);
    setNotice(null);
    setErrorNotice(null);

    try {
      const res = await downloadReportCsv({
        deviceId: selectedDevice,
        deviceName: devName,
        startDate: start,
        endDate: end,
      });

      if (res.success && res.csvContent && res.fileName) {
        const blob = new Blob([res.csvContent], { type: "text/csv;charset=utf-8;" });
        const url = URL.createObjectURL(blob);
        const link = document.createElement("a");
        link.setAttribute("href", url);
        link.setAttribute("download", res.fileName);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(url);
        setNotice(`Downloaded ${res.fileName} (${res.totalEvents} scale events)`);
      } else {
        setErrorNotice(res.error || "Failed to compile CSV data.");
      }
    } catch (err: any) {
      setErrorNotice(err.message || "Failed to download CSV.");
    } finally {
      setDownloading(false);
    }
  }

  // ACTION 4: Direct Executive PDF Download
  async function handleDownloadPdfNow() {
    const { start, end } = getEffectiveDateRange();
    const devObj = devices.find(d => d.deviceId === selectedDevice);
    const devName = selectedDevice === "all" ? "All Fleet Appliances" : (devObj?.deviceName || selectedDevice);

    setDownloadingPdf(true);
    setNotice(null);
    setErrorNotice(null);

    try {
      const res = await downloadReportPdf({
        deviceId: selectedDevice,
        deviceName: devName,
        startDate: start,
        endDate: end,
      });

      if (res.success && res.pdfBase64 && res.fileName) {
        const byteCharacters = atob(res.pdfBase64);
        const byteNumbers = new Array(byteCharacters.length);
        for (let i = 0; i < byteCharacters.length; i++) {
          byteNumbers[i] = byteCharacters.charCodeAt(i);
        }
        const byteArray = new Uint8Array(byteNumbers);
        const blob = new Blob([byteArray], { type: "application/pdf" });
        const url = URL.createObjectURL(blob);
        const link = document.createElement("a");
        link.setAttribute("href", url);
        link.setAttribute("download", res.fileName);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
        URL.revokeObjectURL(url);
        setNotice(`Downloaded Executive PDF: ${res.fileName} (${res.totalEvents} scale events)`);
      } else {
        setErrorNotice(res.error || "Failed to generate Executive PDF.");
      }
    } catch (err: any) {
      setErrorNotice(err.message || "Failed to download PDF report.");
    } finally {
      setDownloadingPdf(false);
    }
  }

  // Toggle Schedule Pause / Active
  async function handleToggleSchedule(sched: ReportScheduleItem) {
    setActionLoadingId(sched.scheduleId);
    try {
      const res = await toggleReportSchedule(sched.scheduleId, !sched.enabled);
      if (res.success) {
        setNotice(`Schedule ${!sched.enabled ? "resumed" : "paused"}.`);
        await loadInitialData();
      } else {
        setErrorNotice(res.error || "Failed to toggle schedule.");
      }
    } catch (e: any) {
      setErrorNotice(e.message || "Error toggling schedule.");
    } finally {
      setActionLoadingId(null);
    }
  }

  // Trigger Schedule Run Now
  async function handleTriggerRunNow(sched: ReportScheduleItem) {
    setActionLoadingId(sched.scheduleId);
    setNotice(null);
    try {
      const res = await triggerReportScheduleNow(sched.scheduleId);
      if (res.success) {
        setNotice(`Manual run dispatched! SES Message: ${res.message || "Success"}`);
        await loadInitialData();
      } else {
        setErrorNotice((res as any).error || "Trigger failed.");
      }
    } catch (e: any) {
      setErrorNotice(e.message || "Execution error.");
    } finally {
      setActionLoadingId(null);
    }
  }

  // Delete Schedule
  function confirmDeleteSchedule(sched: ReportScheduleItem) {
    setConfirmModal({
      isOpen: true,
      title: "Delete Report Schedule",
      description: (
        <span>
          Are you sure you want to permanently delete schedule <strong>{sched.name || sched.scheduleId}</strong>? 
          Daily emails will no longer be dispatched to {sched.recipients.join(", ")}.
        </span>
      ),
      confirmText: "Delete Schedule",
      variant: "danger",
      onConfirm: async () => {
        try {
          const res = await deleteReportSchedule(sched.scheduleId);
          if (res.success) {
            setNotice("Schedule deleted successfully.");
            await loadInitialData();
          } else {
            setErrorNotice(res.error || "Failed to delete schedule.");
          }
        } catch (e: any) {
          setErrorNotice(e.message || "Error deleting schedule.");
        } finally {
          setConfirmModal(null);
        }
      },
    });
  }

  const effectiveDate = getEffectiveDateRange();

  return (
    <PageContainer
      title="Reports & Automated Schedules"
      subtitle="Generate on-demand CSV spreadsheets or configure daily automated emails delivered via Amazon SES (us-east-1)"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      error={errorNotice}
      onDismissError={() => setErrorNotice(null)}
      actions={
        <div className="flex items-center gap-2">
          <button
            onClick={() => loadInitialData()}
            disabled={loading}
            className="flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-lg border border-zinc-200 dark:border-zinc-800 bg-white dark:bg-zinc-900 hover:bg-zinc-50 dark:hover:bg-zinc-800 text-zinc-700 dark:text-zinc-200 transition"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
            Refresh
          </button>
        </div>
      }
    >
      <div className="space-y-8">
        {/* Amazon SES Production Banner */}
        <div className="p-4 sm:p-5 rounded-2xl border border-sky-200/80 dark:border-sky-950/70 bg-gradient-to-r from-sky-50/60 via-zinc-50 to-emerald-50/40 dark:from-sky-950/20 dark:via-zinc-950 dark:to-emerald-950/20 flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div className="flex items-start gap-3.5">
            <div className="w-10 h-10 rounded-xl bg-sky-500/10 text-sky-600 dark:text-sky-400 flex items-center justify-center shrink-0 border border-sky-500/20">
              <Mail className="w-5 h-5" />
            </div>
            <div>
              <div className="flex items-center gap-2">
                <h3 className="text-sm font-bold text-zinc-900 dark:text-zinc-100">
                  Amazon SES Production Dispatch Engine
                </h3>
                <span className="text-[10px] font-extrabold uppercase px-2 py-0.5 rounded-full bg-emerald-500/15 text-emerald-600 dark:text-emerald-400 border border-emerald-500/30">
                  Active (us-east-1)
                </span>
              </div>
              <p className="text-xs text-zinc-600 dark:text-zinc-400 mt-1 max-w-2xl leading-relaxed">
                Generates RFC-4180 compliant consumption and refill spreadsheets with IST day boundary alignment. Reports are delivered as attached <code className="text-emerald-600 dark:text-emerald-400 bg-zinc-100 dark:bg-zinc-800 px-1 py-0.5 rounded">.csv</code> files ready for Microsoft Excel, Apple Numbers, and Google Sheets.
              </p>
            </div>
          </div>
          <div className="flex items-center gap-2 self-start md:self-auto shrink-0">
            <div className="text-right hidden sm:block">
              <div className="text-[11px] font-semibold text-zinc-500">Cron Schedule</div>
              <div className="text-xs font-bold text-zinc-800 dark:text-zinc-200">Midnight (12:00 AM IST / 18:30 UTC)</div>
            </div>
          </div>
        </div>

        {/* Generator & Configuration Card */}
        <div className="rounded-2xl border border-zinc-200 dark:border-zinc-800 bg-white dark:bg-zinc-950 p-5 sm:p-7 shadow-sm">
          <div className="flex items-center justify-between border-b border-zinc-100 dark:border-zinc-850 pb-4 mb-6">
            <div className="flex items-center gap-2.5">
              <div className="w-8 h-8 rounded-lg bg-zinc-100 dark:bg-zinc-800 flex items-center justify-center text-zinc-700 dark:text-zinc-300">
                <FileSpreadsheet className="w-4 h-4" />
              </div>
              <div>
                <h2 className="text-base font-bold text-zinc-900 dark:text-zinc-100">Report Builder & Dispatch Console</h2>
                <p className="text-xs text-zinc-500">Select target appliance, custom date range, and recipient group</p>
              </div>
            </div>
            <span className="text-xs font-semibold px-2.5 py-1 rounded-md bg-zinc-100 dark:bg-zinc-800 text-zinc-700 dark:text-zinc-300">
              Selected Window: <strong className="text-emerald-600 dark:text-emerald-400">{effectiveDate.label}</strong>
            </span>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 lg:gap-8">
            {/* Left Column: Scope & Date Settings */}
            <div className="space-y-5">
              {/* Target Appliance Selector */}
              <div>
                <label className="block text-xs font-bold text-zinc-700 dark:text-zinc-300 uppercase tracking-wider mb-2">
                  1. Target Appliance
                </label>
                <div className="relative">
                  <select
                    value={selectedDevice}
                    onChange={(e) => setSelectedDevice(e.target.value)}
                    className="w-full text-sm font-semibold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 px-3.5 py-2.5 focus:outline-none focus:ring-2 focus:ring-emerald-500 appearance-none pr-10 shadow-sm"
                  >
                    <option value="all">⚡ All Fleet Appliances (Consolidated CSV Report)</option>
                    {devices.map((d) => (
                      <option key={d.deviceId} value={d.deviceId}>
                        {d.deviceName || d.deviceId} {d.isOnline ? "● Online" : "○ Offline"}
                      </option>
                    ))}
                  </select>
                  <Cpu className="w-4 h-4 text-zinc-400 absolute right-3.5 top-3.5 pointer-events-none" />
                </div>
              </div>

              {/* Date Selection Mode */}
              <div>
                <div className="flex items-center justify-between mb-2">
                  <label className="block text-xs font-bold text-zinc-700 dark:text-zinc-300 uppercase tracking-wider">
                    2. Date & Day Range
                  </label>
                  <div className="flex items-center gap-1 bg-zinc-100 dark:bg-zinc-800 p-0.5 rounded-lg text-xs font-semibold">
                    <button
                      type="button"
                      onClick={() => setDateMode("preset")}
                      className={`px-2.5 py-1 rounded-md transition ${dateMode === "preset" ? "bg-white dark:bg-zinc-700 text-zinc-900 dark:text-zinc-100 shadow-xs" : "text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200"}`}
                    >
                      Presets
                    </button>
                    <button
                      type="button"
                      onClick={() => setDateMode("single")}
                      className={`px-2.5 py-1 rounded-md transition ${dateMode === "single" ? "bg-white dark:bg-zinc-700 text-zinc-900 dark:text-zinc-100 shadow-xs" : "text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200"}`}
                    >
                      Single Day
                    </button>
                    <button
                      type="button"
                      onClick={() => setDateMode("range")}
                      className={`px-2.5 py-1 rounded-md transition ${dateMode === "range" ? "bg-white dark:bg-zinc-700 text-zinc-900 dark:text-zinc-100 shadow-xs" : "text-zinc-500 hover:text-zinc-800 dark:hover:text-zinc-200"}`}
                    >
                      Custom Range
                    </button>
                  </div>
                </div>

                {/* Preset Buttons */}
                {dateMode === "preset" && (
                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                    {[
                      { id: "today", label: "Today" },
                      { id: "yesterday", label: "Yesterday" },
                      { id: "last_7_days", label: "Past 7 Days" },
                      { id: "this_month", label: "This Month" },
                    ].map((p) => (
                      <button
                        key={p.id}
                        type="button"
                        onClick={() => setSelectedPreset(p.id as any)}
                        className={`text-xs font-bold py-2.5 px-3 rounded-xl border transition text-center ${selectedPreset === p.id ? "border-emerald-500 bg-emerald-500/10 text-emerald-600 dark:text-emerald-400" : "border-zinc-200 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-600 dark:text-zinc-300 hover:bg-zinc-100 dark:hover:bg-zinc-800"}`}
                      >
                        {p.label}
                      </button>
                    ))}
                  </div>
                )}

                {/* Single Date Picker */}
                {dateMode === "single" && (
                  <div>
                    <input
                      type="date"
                      value={singleDate}
                      onChange={(e) => setSingleDate(e.target.value)}
                      className="w-full text-sm font-semibold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 px-3.5 py-2.5 focus:outline-none focus:ring-2 focus:ring-emerald-500 shadow-sm"
                    />
                    <p className="text-[11px] text-zinc-500 mt-1">Queries from 00:00:00 to 23:59:59 IST of selected day.</p>
                  </div>
                )}

                {/* Custom Date Range Picker */}
                {dateMode === "range" && (
                  <div className="grid grid-cols-2 gap-3">
                    <div>
                      <span className="text-[11px] font-semibold text-zinc-500 block mb-1">Start Date (IST)</span>
                      <input
                        type="date"
                        value={startDate}
                        onChange={(e) => setStartDate(e.target.value)}
                        className="w-full text-sm font-semibold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 px-3 py-2 focus:outline-none focus:ring-2 focus:ring-emerald-500 shadow-sm"
                      />
                    </div>
                    <div>
                      <span className="text-[11px] font-semibold text-zinc-500 block mb-1">End Date (IST)</span>
                      <input
                        type="date"
                        value={endDate}
                        onChange={(e) => setEndDate(e.target.value)}
                        className="w-full text-sm font-semibold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 px-3 py-2 focus:outline-none focus:ring-2 focus:ring-emerald-500 shadow-sm"
                      />
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Right Column: Multi-recipient Email Tags & Scheduling */}
            <div className="space-y-5">
              {/* Recipients Tag Input */}
              <div>
                <div className="flex items-center justify-between mb-2">
                  <label className="block text-xs font-bold text-zinc-700 dark:text-zinc-300 uppercase tracking-wider">
                    3. Recipient Email Addresses
                  </label>
                  {selectedDevice !== "all" && (
                    <button
                      type="button"
                      onClick={handleAddOwnerEmail}
                      className="text-xs text-emerald-600 dark:text-emerald-400 font-semibold hover:underline"
                    >
                      + Add Owner Email
                    </button>
                  )}
                </div>

                {/* Chips Container */}
                <div className="min-h-[52px] p-2 rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 flex flex-wrap items-center gap-1.5 shadow-sm">
                  {recipients.map((email) => (
                    <span
                      key={email}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 text-xs font-semibold border border-zinc-200 dark:border-zinc-700 animate-in fade-in"
                    >
                      <Mail className="w-3 h-3 text-emerald-500" />
                      {email}
                      <button
                        type="button"
                        onClick={() => handleRemoveEmail(email)}
                        className="text-zinc-400 hover:text-red-500 transition ml-0.5"
                      >
                        <X className="w-3.5 h-3.5" />
                      </button>
                    </span>
                  ))}

                  <div className="flex-1 min-w-[140px] flex items-center gap-1">
                    <input
                      type="email"
                      value={emailInput}
                      onChange={(e) => setEmailInput(e.target.value)}
                      onKeyDown={(e) => {
                        if (e.key === "Enter" || e.key === ",") {
                          e.preventDefault();
                          handleAddEmail();
                        }
                      }}
                      placeholder={recipients.length === 0 ? "Add email e.g. electrogadgedc@gmail.com..." : "Add another..."}
                      className="w-full text-xs bg-transparent border-none text-zinc-900 dark:text-zinc-100 focus:outline-none px-1 py-1"
                    />
                    <button
                      type="button"
                      onClick={handleAddEmail}
                      className="px-2 py-1 text-xs font-bold text-emerald-600 dark:text-emerald-400 hover:bg-emerald-50 dark:hover:bg-emerald-950/40 rounded transition shrink-0"
                    >
                      + Add
                    </button>
                  </div>
                </div>
                <p className="text-[11px] text-zinc-500 mt-1">Press Enter or comma to add multiple recipients. All recipients receive direct email attachments.</p>
              </div>

              {/* Schedule Optional Name (for Save & Send Later) */}
              <div>
                <label className="block text-xs font-bold text-zinc-700 dark:text-zinc-300 uppercase tracking-wider mb-2">
                  Schedule Label / Name (Optional)
                </label>
                <input
                  type="text"
                  value={scheduleName}
                  onChange={(e) => setScheduleName(e.target.value)}
                  placeholder="e.g. Daily Kitchen Audit, Executive Morning Digest"
                  className="w-full text-sm font-semibold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-900 dark:text-zinc-100 px-3.5 py-2.5 focus:outline-none focus:ring-2 focus:ring-emerald-500 shadow-sm"
                />
              </div>
            </div>
          </div>

          {/* Action Buttons Bar */}
          <div className="mt-8 pt-6 border-t border-zinc-100 dark:border-zinc-850 flex flex-col sm:flex-row items-center justify-between gap-3">
            <div className="flex items-center gap-2 text-xs text-zinc-500">
              <ShieldCheck className="w-4 h-4 text-emerald-500" />
              <span>SES authenticated sender: <strong>info@thingsnxt.com</strong></span>
            </div>

            <div className="flex flex-wrap items-center gap-2.5 w-full sm:w-auto">
              {/* Direct Executive PDF Download */}
              <button
                type="button"
                onClick={handleDownloadPdfNow}
                disabled={downloadingPdf}
                className="flex-1 sm:flex-none flex items-center justify-center gap-2 px-4 py-2.5 text-xs font-bold rounded-xl border border-rose-200 dark:border-rose-900/40 bg-rose-50/50 dark:bg-rose-950/20 text-rose-700 dark:text-rose-400 hover:bg-rose-100/60 dark:hover:bg-rose-900/30 transition shadow-xs disabled:opacity-50"
              >
                <FileText className={`w-3.5 h-3.5 ${downloadingPdf ? "animate-bounce" : ""}`} />
                {downloadingPdf ? "Generating PDF..." : "Download Executive PDF"}
              </button>

              {/* Direct CSV Download */}
              <button
                type="button"
                onClick={handleDownloadNow}
                disabled={downloading}
                className="flex-1 sm:flex-none flex items-center justify-center gap-2 px-4 py-2.5 text-xs font-bold rounded-xl border border-zinc-300 dark:border-zinc-700 bg-white dark:bg-zinc-900 text-zinc-700 dark:text-zinc-200 hover:bg-zinc-50 dark:hover:bg-zinc-800 transition shadow-xs disabled:opacity-50"
              >
                <Download className={`w-3.5 h-3.5 ${downloading ? "animate-bounce" : ""}`} />
                {downloading ? "Compiling..." : "Download CSV Directly"}
              </button>

              {/* Send Report (PDF + CSV) */}
              <button
                type="button"
                onClick={handleSendNow}
                disabled={sendingNow}
                className="flex-1 sm:flex-none flex items-center justify-center gap-2 px-5 py-2.5 text-xs font-bold rounded-xl bg-zinc-900 dark:bg-white text-white dark:text-black hover:opacity-90 transition shadow-sm disabled:opacity-50"
              >
                <Send className={`w-3.5 h-3.5 ${sendingNow ? "animate-spin" : ""}`} />
                {sendingNow ? "Sending via SES..." : "Email Report (PDF + CSV)"}
              </button>

              {/* Save & Send Later (Every Day Schedule) */}
              <button
                type="button"
                onClick={handleSaveSchedule}
                disabled={savingSchedule}
                className="flex-1 sm:flex-none flex items-center justify-center gap-2 px-5 py-2.5 text-xs font-bold rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white transition shadow-sm disabled:opacity-50"
              >
                <Clock className={`w-3.5 h-3.5 ${savingSchedule ? "animate-spin" : ""}`} />
                {savingSchedule ? "Activating Schedule..." : "Save & Send Later (Every Day)"}
              </button>
            </div>
          </div>
        </div>

        {/* Active Automated Schedules Section */}
        <div className="rounded-2xl border border-zinc-200 dark:border-zinc-800 bg-white dark:bg-zinc-950 p-5 sm:p-7 shadow-sm">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 border-b border-zinc-100 dark:border-zinc-850 pb-4 mb-5">
            <div>
              <div className="flex items-center gap-2">
                <Clock className="w-5 h-5 text-emerald-500" />
                <h3 className="text-base font-bold text-zinc-900 dark:text-zinc-100">
                  Active Recurring Report Schedules
                </h3>
                <span className="text-xs font-extrabold px-2 py-0.5 rounded-full bg-zinc-100 dark:bg-zinc-800 text-zinc-600 dark:text-zinc-400">
                  {schedules.length}
                </span>
              </div>
              <p className="text-xs text-zinc-500 mt-1">
                Managed in DynamoDB table (<code className="text-zinc-600 dark:text-zinc-300">KitchenOS_ReportSchedules</code>) and triggered daily by AWS EventBridge.
              </p>
            </div>
          </div>

          {loading ? (
            <div className="py-12 text-center text-sm text-zinc-500 flex items-center justify-center gap-2">
              <RefreshCw className="w-4 h-4 animate-spin text-emerald-500" />
              Loading schedules...
            </div>
          ) : schedules.length === 0 ? (
            <div className="py-12 text-center">
              <FileSpreadsheet className="w-10 h-10 text-zinc-300 dark:text-zinc-700 mx-auto mb-3" />
              <h4 className="text-sm font-bold text-zinc-800 dark:text-zinc-200">No Automated Schedules Configured</h4>
              <p className="text-xs text-zinc-500 max-w-sm mx-auto mt-1 mb-4">
                Use the form above and click &quot;Save & Send Later (Every Day)&quot; to schedule recurring daily CSV spreadsheets.
              </p>
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-xs">
                <thead>
                  <tr className="border-b border-zinc-200 dark:border-zinc-800 text-zinc-400 uppercase text-[10px] tracking-wider">
                    <th className="py-3 px-3">Schedule Name</th>
                    <th className="py-3 px-3">Target Device</th>
                    <th className="py-3 px-3">Recipients</th>
                    <th className="py-3 px-3">Window</th>
                    <th className="py-3 px-3">Frequency</th>
                    <th className="py-3 px-3">Status</th>
                    <th className="py-3 px-3">Last Run</th>
                    <th className="py-3 px-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-100 dark:divide-zinc-850">
                  {schedules.map((sched) => {
                    const isProcessing = actionLoadingId === sched.scheduleId;
                    return (
                      <tr key={sched.scheduleId} className="hover:bg-zinc-50 dark:hover:bg-zinc-900/50 transition">
                        {/* Name */}
                        <td className="py-3.5 px-3">
                          <div className="font-bold text-zinc-900 dark:text-zinc-100">
                            {sched.name || "Daily Digest"}
                          </div>
                          <div className="text-[10px] text-zinc-400 font-mono">
                            {sched.scheduleId}
                          </div>
                        </td>

                        {/* Device */}
                        <td className="py-3.5 px-3">
                          <span className="font-semibold text-zinc-800 dark:text-zinc-200">
                            {sched.deviceId === "all" ? "⚡ Fleet-wide" : (sched.deviceName || sched.deviceId)}
                          </span>
                        </td>

                        {/* Recipients */}
                        <td className="py-3.5 px-3">
                          <div className="flex flex-wrap gap-1 max-w-xs">
                            {sched.recipients.map((r) => (
                              <span
                                key={r}
                                className="inline-block px-1.5 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 text-zinc-700 dark:text-zinc-300 font-mono text-[10px]"
                              >
                                {r}
                              </span>
                            ))}
                          </div>
                        </td>

                        {/* Range */}
                        <td className="py-3.5 px-3 capitalize text-zinc-600 dark:text-zinc-400">
                          {sched.dateRangeType.replace(/_/g, " ")}
                        </td>

                        {/* Frequency */}
                        <td className="py-3.5 px-3">
                          <span className="font-semibold text-zinc-700 dark:text-zinc-300 capitalize">
                            {sched.frequency} (10 PM IST)
                          </span>
                        </td>

                        {/* Status */}
                        <td className="py-3.5 px-3">
                          {sched.enabled ? (
                            <span className="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-600 dark:text-emerald-400 bg-emerald-50 dark:bg-emerald-950/40 px-2 py-0.5 rounded-full border border-emerald-500/20">
                              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500"></span>
                              Active
                            </span>
                          ) : (
                            <span className="inline-flex items-center gap-1 text-[11px] font-bold text-zinc-400 bg-zinc-100 dark:bg-zinc-800 px-2 py-0.5 rounded-full">
                              Paused
                            </span>
                          )}
                        </td>

                        {/* Last Run */}
                        <td className="py-3.5 px-3">
                          {sched.lastRunAt ? (
                            <div>
                              <div className="font-medium text-zinc-800 dark:text-zinc-200">
                                {new Date(sched.lastRunAt).toLocaleDateString("en-IN", { timeZone: "Asia/Kolkata" })}
                              </div>
                              <span className={`text-[10px] font-bold ${sched.lastStatus === "SUCCESS" ? "text-emerald-500" : "text-amber-500"}`}>
                                {sched.lastStatus || "Pending"}
                              </span>
                            </div>
                          ) : (
                            <span className="text-zinc-400 text-[11px]">Scheduled</span>
                          )}
                        </td>

                        {/* Actions */}
                        <td className="py-3.5 px-3 text-right">
                          <div className="flex items-center justify-end gap-1.5">
                            {/* Run Now Button */}
                            <button
                              type="button"
                              onClick={() => handleTriggerRunNow(sched)}
                              disabled={isProcessing}
                              title="Trigger immediate test execution"
                              className="p-1.5 rounded-lg border border-zinc-200 dark:border-zinc-800 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-300 transition disabled:opacity-50"
                            >
                              <Play className={`w-3.5 h-3.5 ${isProcessing ? "animate-spin" : ""}`} />
                            </button>

                            {/* Pause / Resume */}
                            <button
                              type="button"
                              onClick={() => handleToggleSchedule(sched)}
                              disabled={isProcessing}
                              title={sched.enabled ? "Pause schedule" : "Resume schedule"}
                              className="p-1.5 rounded-lg border border-zinc-200 dark:border-zinc-800 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-zinc-600 dark:text-zinc-300 transition disabled:opacity-50"
                            >
                              {sched.enabled ? <Pause className="w-3.5 h-3.5" /> : <Play className="w-3.5 h-3.5 text-emerald-500" />}
                            </button>

                            {/* Delete Button */}
                            <button
                              type="button"
                              onClick={() => confirmDeleteSchedule(sched)}
                              disabled={isProcessing}
                              title="Delete schedule"
                              className="p-1.5 rounded-lg border border-zinc-200 dark:border-zinc-800 hover:bg-red-50 dark:hover:bg-red-950/30 text-red-500 transition disabled:opacity-50"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>

      {/* Confirmation Modal */}
      {confirmModal && (
        <ConfirmModal
          isOpen={confirmModal.isOpen}
          title={confirmModal.title}
          description={confirmModal.description}
          confirmText={confirmModal.confirmText}
          variant={confirmModal.variant}
          onConfirm={confirmModal.onConfirm}
          onClose={() => setConfirmModal(null)}
        />
      )}
    </PageContainer>
  );
}
