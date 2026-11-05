"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { getInventory, updateContainerDetails } from "@/lib/actions/inventory";
import { sendDeviceCommand } from "@/lib/actions/devices";
import { InventoryItem } from "@/lib/types";
import { formatDate, formatGrams } from "@/lib/utils";
import { 
  Boxes, 
  Search, 
  Save, 
  Scale, 
  RefreshCw, 
  RotateCcw,
  Calendar,
  Clock,
  TrendingUp,
  BarChart3,
  SlidersHorizontal,
  Info
} from "lucide-react";

export default function InventoryPage() {
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedItem, setSelectedItem] = useState<InventoryItem | null>(null);
  const [search, setSearch] = useState("");
  const [filterStatus, setFilterStatus] = useState<string>("ALL");
  const [saving, setSaving] = useState(false);
  const [saveNotice, setSaveNotice] = useState<string | null>(null);

  // Inspector Sub-Tabs: Details vs Consumption Analytics
  const [inspectorTab, setInspectorTab] = useState<"details" | "consumption">("details");
  const [consumptionScope, setConsumptionScope] = useState<"day" | "week" | "calendar">("week");
  const [selectedDate, setSelectedDate] = useState<string>(() => new Date().toISOString().slice(0, 10));

  // Pagination state
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(8);

  // Edit form state
  const [editForm, setEditForm] = useState({
    materialName: "",
    targetWeight: 1000,
    minThreshold: 150,
    category: "",
  });

  useEffect(() => {
    loadInventory();
  }, []);

  async function loadInventory() {
    setLoading(true);
    const res = await getInventory();
    if (res.error) {
      setError(res.error);
    } else {
      setError(null);
      setItems(res.items);
      if (res.items.length > 0 && !selectedItem) {
        selectItem(res.items[0]);
      } else if (selectedItem) {
        const updated = res.items.find(
          (i) => i.deviceId === selectedItem.deviceId && i.materialName === selectedItem.materialName
        );
        if (updated) setSelectedItem(updated);
      }
    }
    setLoading(false);
  }

  function selectItem(item: InventoryItem) {
    setSelectedItem(item);
    setEditForm({
      materialName: item.materialName,
      targetWeight: item.targetWeight || 1000,
      minThreshold: item.minThreshold || 150,
      category: item.category || "Pantry Spices",
    });
  }

  async function handleSave() {
    if (!selectedItem) return;
    setSaving(true);
    const res = await updateContainerDetails(
      selectedItem.deviceId,
      selectedItem.materialName || selectedItem.sensorIndex,
      editForm
    );
    setSaving(false);

    if (res.success) {
      setSaveNotice(`Saved changes for ${editForm.materialName}`);
      await loadInventory();
      setTimeout(() => setSaveNotice(null), 3500);
    } else {
      setError(`Failed to save: ${res.error}`);
    }
  }

  async function handleTareSlot() {
    if (!selectedItem) return;
    setSaving(true);
    const res = await sendDeviceCommand(selectedItem.deviceId, "tare", selectedItem.sensorIndex);
    setSaving(false);
    if (res.success) {
      setSaveNotice(`Sent zero tare command to slot #${selectedItem.sensorIndex + 1}`);
      setTimeout(() => setSaveNotice(null), 3500);
    } else {
      setError(res.error || "Failed to trigger tare");
    }
  }

  const filteredItems = items.filter((item) => {
    const q = search.toLowerCase();
    const matchesSearch =
      item.materialName.toLowerCase().includes(q) ||
      item.deviceId.toLowerCase().includes(q) ||
      (item.category || "").toLowerCase().includes(q);

    const matchesStatus = filterStatus === "ALL" || item.status === filterStatus;
    return matchesSearch && matchesStatus;
  });

  const paginatedItems = filteredItems.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  );

  return (
    <PageContainer
      title="Smart Container Pantry Management"
      subtitle="Manage food items across the load cell array with real-time Day, Week, and Calendar consumption analytics (KitchenOS_Inventory table)"
      notice={saveNotice}
      onDismissNotice={() => setSaveNotice(null)}
      error={error}
      onDismissError={() => setError(null)}
      actions={
        <button
          onClick={loadInventory}
          disabled={loading}
          className="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
          <span>Refresh Inventory</span>
        </button>
      }
    >
      {/* Master-Detail Split Layout */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 sm:gap-8 items-start">
        {/* Left Master Section (7 Cols): Search, Filters & Item Table */}
        <div className="lg:col-span-7 space-y-4">
          <div className="flex flex-col sm:flex-row gap-3 justify-between items-center">
            <div className="relative w-full sm:w-80">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Filter containers by name, ID, category..."
                value={search}
                onChange={(e) => {
                  setSearch(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
              />
            </div>

            <select
              value={filterStatus}
              onChange={(e) => {
                setFilterStatus(e.target.value);
                setCurrentPage(1);
              }}
              className="w-full sm:w-auto px-3 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-700 dark:text-zinc-300 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm cursor-pointer"
            >
              <option value="ALL">All Statuses</option>
              <option value="NORMAL">Normal</option>
              <option value="LOW_STOCK">Low Stock</option>
              <option value="EMPTY">Empty</option>
            </select>
          </div>

          <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
            <div className="overflow-x-auto">
              <table className="w-full text-left text-xs min-w-[500px]">
                <thead className="bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 text-zinc-500 dark:text-zinc-400 font-medium">
                  <tr>
                    <th className="py-3 px-5">Slot</th>
                    <th className="py-3 px-5">Food Item</th>
                    <th className="py-3 px-5">Weight</th>
                    <th className="py-3 px-5">This Week</th>
                    <th className="py-3 px-5">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                  {loading ? (
                    <tr>
                      <td colSpan={5} className="py-12 text-center text-zinc-500">
                        <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-zinc-700 dark:text-zinc-300" />
                        Scanning KitchenOS_Inventory...
                      </td>
                    </tr>
                  ) : filteredItems.length === 0 ? (
                    <tr>
                      <td colSpan={5} className="py-12 text-center text-zinc-500">
                        <Boxes className="w-6 h-6 mx-auto mb-2 text-zinc-400" />
                        No inventory containers match the search filters.
                      </td>
                    </tr>
                  ) : (
                    paginatedItems.map((item) => {
                      const isSelected =
                        selectedItem?.deviceId === item.deviceId &&
                        selectedItem?.materialName === item.materialName;

                      return (
                        <tr
                          key={`${item.deviceId}-${item.sensorIndex}-${item.materialName}`}
                          onClick={() => selectItem(item)}
                          className={`hover:bg-zinc-50 dark:hover:bg-zinc-800/50 transition cursor-pointer ${
                            isSelected ? "bg-zinc-100/80 dark:bg-zinc-800/70 font-semibold" : ""
                          }`}
                        >
                          <td className="py-3.5 px-5 font-mono text-zinc-500">
                            #{item.sensorIndex + 1}
                          </td>
                          <td className="py-3.5 px-5">
                            <div className="font-bold text-zinc-900 dark:text-white">
                              {item.materialName}
                            </div>
                            <div className="text-[11px] text-zinc-500 font-mono">
                              {item.deviceId}
                            </div>
                          </td>
                          <td className="py-3.5 px-5 font-mono">
                            <span className="font-bold text-zinc-900 dark:text-white">
                              {formatGrams(item.currentWeight)}
                            </span>
                            <span className="text-zinc-400 text-[11px]">
                              {" "}
                              / {formatGrams(item.targetWeight || 1000)}
                            </span>
                          </td>
                          <td className="py-3.5 px-5 font-mono text-xs">
                            <span className="text-zinc-800 dark:text-zinc-200 font-semibold">
                              {item.consumedThisWeek ? `${item.consumedThisWeek}g` : "0g"}
                            </span>
                            {item.weeklyLimit ? (
                              <span className="text-zinc-400 text-[11px]"> / {item.weeklyLimit}g</span>
                            ) : null}
                          </td>
                          <td className="py-3.5 px-5">
                            <Badge
                              variant={
                                item.status === "NORMAL"
                                  ? "success"
                                  : item.status === "LOW_STOCK"
                                  ? "warning"
                                  : "danger"
                              }
                            >
                              {item.status}
                            </Badge>
                          </td>
                        </tr>
                      );
                    })
                  )}
                </tbody>
              </table>
            </div>

            <Pagination
              currentPage={currentPage}
              totalItems={filteredItems.length}
              pageSize={pageSize}
              onPageChange={setCurrentPage}
              pageSizeOptions={[5, 8, 15, 30]}
              onPageSizeChange={(newSize) => {
                setPageSize(newSize);
                setCurrentPage(1);
              }}
            />
          </div>
        </div>

        {/* Right Detail Section (5 Cols): Inspector & Consumption Analytics */}
        <div className="lg:col-span-5 lg:sticky lg:top-24 space-y-4">
          {selectedItem ? (
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
              {/* Header */}
              <div className="flex items-center justify-between pb-3 border-b border-zinc-100 dark:border-zinc-800">
                <div>
                  <h3 className="text-base font-bold text-zinc-900 dark:text-white">
                    Slot #{selectedItem.sensorIndex + 1}: {selectedItem.materialName}
                  </h3>
                  <p className="text-xs text-zinc-500 font-mono mt-0.5">{selectedItem.deviceId}</p>
                </div>
                <Badge
                  variant={
                    selectedItem.status === "NORMAL"
                      ? "success"
                      : selectedItem.status === "LOW_STOCK"
                      ? "warning"
                      : "danger"
                  }
                >
                  {selectedItem.status}
                </Badge>
              </div>

              {/* Sub-Tabs: Configuration vs Consumption Analytics */}
              <div className="flex rounded-xl bg-zinc-100 dark:bg-zinc-800 p-1 text-xs font-semibold">
                <button
                  onClick={() => setInspectorTab("details")}
                  className={`flex-1 py-1.5 rounded-lg flex items-center justify-center gap-1.5 transition cursor-pointer ${
                    inspectorTab === "details"
                      ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-white shadow-xs"
                      : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
                  }`}
                >
                  <SlidersHorizontal className="w-3.5 h-3.5" />
                  <span>Configure & Weight</span>
                </button>
                <button
                  onClick={() => setInspectorTab("consumption")}
                  className={`flex-1 py-1.5 rounded-lg flex items-center justify-center gap-1.5 transition cursor-pointer ${
                    inspectorTab === "consumption"
                      ? "bg-white dark:bg-zinc-900 text-zinc-900 dark:text-white shadow-xs"
                      : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white"
                  }`}
                >
                  <BarChart3 className="w-3.5 h-3.5" />
                  <span>Consumption Analytics</span>
                </button>
              </div>

              {inspectorTab === "details" ? (
                /* TAB 1: DETAILS & CONFIGURATION */
                <>
                  {/* Capacity Bar */}
                  <div className="space-y-2">
                    <div className="flex justify-between text-xs font-mono">
                      <span className="text-zinc-500">Live Weight: {formatGrams(selectedItem.currentWeight)}</span>
                      <span className="font-bold text-zinc-800 dark:text-zinc-200">
                        {Math.min(100, Math.round((selectedItem.currentWeight / (selectedItem.targetWeight || 1000)) * 100))}% Capacity
                      </span>
                    </div>
                    <div className="w-full bg-zinc-100 dark:bg-zinc-800 h-2 rounded-full overflow-hidden">
                      <div
                        className={`h-full rounded-full transition-all ${
                          selectedItem.status === "LOW_STOCK" || selectedItem.status === "EMPTY"
                            ? "bg-amber-500"
                            : "bg-zinc-900 dark:bg-white"
                        }`}
                        style={{
                          width: `${Math.min(100, Math.round((selectedItem.currentWeight / (selectedItem.targetWeight || 1000)) * 100))}%`,
                        }}
                      />
                    </div>
                  </div>

                  {/* Editable Fields */}
                  <div className="space-y-4 text-xs pt-2">
                    <div>
                      <label className="block text-zinc-600 dark:text-zinc-400 mb-1 font-semibold">
                        Food Material Name
                      </label>
                      <input
                        type="text"
                        value={editForm.materialName}
                        onChange={(e) => setEditForm({ ...editForm, materialName: e.target.value })}
                        className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                      />
                    </div>

                    <div>
                      <label className="block text-zinc-600 dark:text-zinc-400 mb-1 font-semibold">
                        Category
                      </label>
                      <input
                        type="text"
                        value={editForm.category}
                        onChange={(e) => setEditForm({ ...editForm, category: e.target.value })}
                        className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                      />
                    </div>

                    <div className="grid grid-cols-2 gap-3">
                      <div>
                        <label className="block text-zinc-600 dark:text-zinc-400 mb-1 font-semibold">
                          Target Capacity (g)
                        </label>
                        <input
                          type="number"
                          value={editForm.targetWeight}
                          onChange={(e) => setEditForm({ ...editForm, targetWeight: Number(e.target.value) })}
                          className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white font-mono focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                        />
                      </div>

                      <div>
                        <label className="block text-zinc-600 dark:text-zinc-400 mb-1 font-semibold">
                          Low Stock Alarm (g)
                        </label>
                        <input
                          type="number"
                          value={editForm.minThreshold}
                          onChange={(e) => setEditForm({ ...editForm, minThreshold: Number(e.target.value) })}
                          className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white font-mono focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                        />
                      </div>
                    </div>
                  </div>

                  {/* Actions */}
                  <div className="pt-4 border-t border-zinc-100 dark:border-zinc-800 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs">
                    <button
                      onClick={handleTareSlot}
                      disabled={saving}
                      className="w-full sm:w-auto px-3.5 py-2 rounded-xl bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-800 dark:text-zinc-200 font-semibold flex items-center justify-center gap-2 transition disabled:opacity-50 cursor-pointer"
                    >
                      <RotateCcw className="w-3.5 h-3.5" />
                      Tare Scale
                    </button>

                    <button
                      onClick={handleSave}
                      disabled={saving}
                      className="w-full sm:w-auto px-4 py-2 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black font-semibold flex items-center justify-center gap-2 transition shadow-sm hover:opacity-90 disabled:opacity-50 cursor-pointer"
                    >
                      <Save className="w-3.5 h-3.5" />
                      {saving ? "Saving..." : "Save Changes"}
                    </button>
                  </div>
                </>
              ) : (
                /* TAB 2: CONSUMPTION ANALYTICS (Day, Week, Calendar-wise with No Data Fallback) */
                <div className="space-y-4">
                  {/* Scope Selector: Day / Week / Calendar */}
                  <div className="flex items-center gap-1.5 border-b border-zinc-100 dark:border-zinc-800 pb-2">
                    <button
                      onClick={() => setConsumptionScope("day")}
                      className={`px-3 py-1 rounded-lg text-xs font-semibold transition cursor-pointer ${
                        consumptionScope === "day"
                          ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                          : "text-zinc-500 hover:text-zinc-900 dark:hover:text-white"
                      }`}
                    >
                      Day View
                    </button>
                    <button
                      onClick={() => setConsumptionScope("week")}
                      className={`px-3 py-1 rounded-lg text-xs font-semibold transition cursor-pointer ${
                        consumptionScope === "week"
                          ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                          : "text-zinc-500 hover:text-zinc-900 dark:hover:text-white"
                      }`}
                    >
                      Weekly Budget
                    </button>
                    <button
                      onClick={() => setConsumptionScope("calendar")}
                      className={`px-3 py-1 rounded-lg text-xs font-semibold transition cursor-pointer flex items-center gap-1 ${
                        consumptionScope === "calendar"
                          ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                          : "text-zinc-500 hover:text-zinc-900 dark:hover:text-white"
                      }`}
                    >
                      <Calendar className="w-3 h-3" />
                      Calendar
                    </button>
                  </div>

                  {/* 1. DAY VIEW */}
                  {consumptionScope === "day" && (
                    <div className="space-y-3">
                      <div className="grid grid-cols-2 gap-3 text-xs">
                        <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-1">
                          <p className="text-zinc-500 font-medium">Consumed Today</p>
                          <p className="text-lg font-bold font-mono text-zinc-900 dark:text-white">
                            {selectedItem.consumedToday ? `${selectedItem.consumedToday}g` : "0g"}
                          </p>
                          <p className="text-[10px] text-zinc-400 font-mono">Live telemetry tracker</p>
                        </div>

                        <div className="p-3.5 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-1">
                          <p className="text-zinc-500 font-medium">Yesterday</p>
                          <p className="text-lg font-bold font-mono text-zinc-900 dark:text-white">
                            {selectedItem.consumedYesterday ? `${selectedItem.consumedYesterday}g` : "0g"}
                          </p>
                          <p className="text-[10px] text-zinc-400 font-mono">Archived daily total</p>
                        </div>
                      </div>

                      {selectedItem.lastConsumedAmount !== undefined && (
                        <div className="p-3 rounded-xl bg-zinc-100/70 dark:bg-zinc-800/60 border border-zinc-200 dark:border-zinc-700 text-xs flex items-center justify-between">
                          <div className="flex items-center gap-2">
                            <Clock className="w-3.5 h-3.5 text-zinc-500" />
                            <span>Last Dispense:</span>
                          </div>
                          <span className="font-mono font-bold text-zinc-900 dark:text-white">
                            {selectedItem.lastConsumedAmount}g
                          </span>
                        </div>
                      )}
                    </div>
                  )}

                  {/* 2. WEEK VIEW */}
                  {consumptionScope === "week" && (
                    <div className="space-y-4">
                      {/* Weekly Summary Card */}
                      <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
                        <div className="flex justify-between items-center text-xs">
                          <span className="text-zinc-500 font-medium">Consumed this week</span>
                          <span className="font-mono font-bold text-zinc-900 dark:text-white">
                            {selectedItem.consumedThisWeek ?? 0}g / {selectedItem.weeklyLimit ?? 200}g
                          </span>
                        </div>

                        <div className="w-full bg-zinc-200 dark:bg-zinc-800 h-2 rounded-full overflow-hidden">
                          <div
                            className={`h-full rounded-full transition-all ${
                              (selectedItem.consumedThisWeek || 0) > (selectedItem.weeklyLimit || 200)
                                ? "bg-rose-500"
                                : "bg-zinc-900 dark:bg-white"
                            }`}
                            style={{
                              width: `${Math.min(100, Math.round(((selectedItem.consumedThisWeek || 0) / (selectedItem.weeklyLimit || 200)) * 100))}%`,
                            }}
                          />
                        </div>

                        <div className="flex justify-between text-[11px] font-mono text-zinc-500 pt-0.5">
                          <span>
                            {(selectedItem.consumedThisWeek || 0) > (selectedItem.weeklyLimit || 200) ? (
                              <strong className="text-rose-500">Weekly limit exceeded</strong>
                            ) : (
                              `${Math.round(((selectedItem.consumedThisWeek || 0) / (selectedItem.weeklyLimit || 200)) * 100)}% of limit`
                            )}
                          </span>
                          <span>Limit: {selectedItem.weeklyLimit ?? 200}g</span>
                        </div>
                      </div>

                      {/* Real 7-Day History from dailyHistory */}
                      <div>
                        <h5 className="text-xs font-bold text-zinc-900 dark:text-white mb-2">
                          Daily History Logs ({Object.keys(selectedItem.dailyHistory || {}).length} Days Recorded)
                        </h5>

                        {!selectedItem.dailyHistory || Object.keys(selectedItem.dailyHistory).length === 0 ? (
                          <div className="p-6 text-center text-xs text-zinc-500 bg-zinc-50 dark:bg-zinc-950 rounded-xl border border-dashed border-zinc-200 dark:border-zinc-800">
                            No weekly history recorded in DynamoDB for this container.
                          </div>
                        ) : (
                          <div className="space-y-1.5 max-h-48 overflow-y-auto pr-1">
                            {Object.entries(selectedItem.dailyHistory)
                              .sort(([a], [b]) => b.localeCompare(a))
                              .map(([dateKey, amount]) => (
                                <div
                                  key={dateKey}
                                  className="px-3 py-2 rounded-lg bg-zinc-50 dark:bg-zinc-950 border border-zinc-200/80 dark:border-zinc-800 text-xs font-mono flex items-center justify-between"
                                >
                                  <span className="text-zinc-600 dark:text-zinc-400 font-semibold">{dateKey}</span>
                                  <span className="font-bold text-zinc-900 dark:text-white">
                                    {amount}g
                                  </span>
                                </div>
                              ))}
                          </div>
                        )}
                      </div>
                    </div>
                  )}

                  {/* 3. CALENDAR PICKER VIEW */}
                  {consumptionScope === "calendar" && (
                    <div className="space-y-3">
                      <div>
                        <label className="block text-zinc-600 dark:text-zinc-400 text-xs mb-1 font-semibold">
                          Select Date to Query Consumption
                        </label>
                        <input
                          type="date"
                          value={selectedDate}
                          onChange={(e) => setSelectedDate(e.target.value)}
                          className="w-full px-3 py-2 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white font-mono focus:outline-none focus:border-zinc-900 dark:focus:border-white transition"
                        />
                      </div>

                      {/* Query Result or Explicit "No Data Available" Empty State */}
                      {selectedItem.dailyHistory && selectedItem.dailyHistory[selectedDate] !== undefined ? (
                        <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
                          <div className="flex items-center justify-between">
                            <span className="text-xs text-zinc-500 font-mono">{selectedDate}</span>
                            <Badge variant="success">Data Recorded</Badge>
                          </div>
                          <div className="pt-1">
                            <p className="text-2xl font-bold font-mono text-zinc-900 dark:text-white">
                              {selectedItem.dailyHistory[selectedDate]}g
                            </p>
                            <p className="text-xs text-zinc-500 mt-1">
                              Total dispensed from {selectedItem.materialName} on this day.
                            </p>
                          </div>
                        </div>
                      ) : (
                        /* Exact requested "No data available" empty state */
                        <div className="p-8 text-center text-xs text-zinc-500 space-y-1.5 bg-zinc-50 dark:bg-zinc-950 rounded-xl border border-dashed border-zinc-200 dark:border-zinc-800">
                          <Calendar className="w-6 h-6 mx-auto text-zinc-400 mb-1" />
                          <p className="font-semibold text-zinc-700 dark:text-zinc-300">
                            No consumption data available
                          </p>
                          <p className="text-[11px] text-zinc-400">
                            No dispenser or weight delta events were recorded on {selectedDate}.
                          </p>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              )}
            </div>
          ) : (
            <div className="p-12 rounded-2xl border border-zinc-200 dark:border-zinc-800 flex items-center justify-center text-zinc-500 text-sm bg-white dark:bg-zinc-900/20">
              Select a container from the left panel to inspect and configure
            </div>
          )}
        </div>
      </div>
    </PageContainer>
  );
}
