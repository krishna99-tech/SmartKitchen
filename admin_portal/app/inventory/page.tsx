"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { getInventory, updateContainerDetails } from "@/lib/actions/inventory";
import { InventoryItem } from "@/lib/types";
import { formatGrams, formatDate } from "@/lib/utils";
import { 
  Boxes, 
  Search, 
  Check, 
  Filter, 
  Scale, 
  RefreshCw, 
  AlertCircle,
  Save
} from "lucide-react";

export default function InventoryPage() {
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState("");
  const [filterStatus, setFilterStatus] = useState<string>("ALL");
  const [selectedItem, setSelectedItem] = useState<InventoryItem | null>(null);
  const [editForm, setEditForm] = useState({
    materialName: "",
    targetWeight: 1000,
    minThreshold: 200,
    category: "",
  });
  const [saving, setSaving] = useState(false);
  const [saveNotice, setSaveNotice] = useState<string | null>(null);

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
        selectContainer(res.items[0]);
      }
    }
    setLoading(false);
  }

  function selectContainer(item: InventoryItem) {
    setSelectedItem(item);
    setEditForm({
      materialName: item.materialName,
      targetWeight: item.targetWeight || 1000,
      minThreshold: item.minThreshold,
      category: item.category || "General",
    });
  }

  async function handleSave() {
    if (!selectedItem) return;
    setSaving(true);
    await updateContainerDetails(selectedItem.deviceId, selectedItem.sensorIndex, {
      materialName: editForm.materialName,
      targetWeight: Number(editForm.targetWeight),
      minThreshold: Number(editForm.minThreshold),
      category: editForm.category,
    });
    await loadInventory();
    setSaving(false);
    setSaveNotice("Container details updated in DynamoDB.");
    setTimeout(() => setSaveNotice(null), 3000);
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

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Smart Container Pantry Management"
        subtitle="Manage food items across the 6-scale load cell array (KitchenOS_Inventory table)"
      />

      <main className="p-8 space-y-6 flex-1">
        {saveNotice && (
          <div className="p-4 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-700 dark:text-emerald-400 text-xs flex items-center gap-2">
            <Check className="w-4 h-4" />
            <span>{saveNotice}</span>
          </div>
        )}

        {error && (
          <div className="p-4 rounded-xl bg-amber-500/10 border border-amber-500/20 text-amber-700 dark:text-amber-400 text-xs flex items-center gap-2">
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{error}</span>
          </div>
        )}

        {/* Master-Detail Split Layout */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* Left Master Section (7 Cols): Search, Filters & Item Table */}
          <div className="lg:col-span-7 space-y-4">
            <div className="flex flex-col sm:flex-row gap-3 justify-between items-center">
              <div className="relative w-full sm:w-80">
                <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="text"
                  placeholder="Filter containers..."
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500 transition shadow-sm"
                />
              </div>

              <select
                value={filterStatus}
                onChange={(e) => setFilterStatus(e.target.value)}
                className="w-full sm:w-auto px-3 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-700 dark:text-zinc-300 focus:outline-none focus:border-emerald-500 transition shadow-sm"
              >
                <option value="ALL">All Statuses</option>
                <option value="NORMAL">Normal</option>
                <option value="LOW_STOCK">Low Stock</option>
                <option value="EMPTY">Empty</option>
              </select>
            </div>

            <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
              <table className="w-full text-left text-xs">
                <thead className="bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 text-zinc-500 dark:text-zinc-400 font-medium">
                  <tr>
                    <th className="py-3 px-5">Slot</th>
                    <th className="py-3 px-5">Food Item</th>
                    <th className="py-3 px-5">Weight</th>
                    <th className="py-3 px-5">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                  {loading ? (
                    <tr>
                      <td colSpan={4} className="py-8 text-center text-zinc-500">
                        <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-emerald-500" />
                        Scanning KitchenOS_Inventory...
                      </td>
                    </tr>
                  ) : filteredItems.length === 0 ? (
                    <tr>
                      <td colSpan={4} className="py-8 text-center text-zinc-500">
                        No smart containers found in DynamoDB.
                      </td>
                    </tr>
                  ) : (
                    filteredItems.map((item) => {
                      const isSelected =
                        selectedItem?.deviceId === item.deviceId &&
                        selectedItem?.sensorIndex === item.sensorIndex;

                      return (
                        <tr
                          key={`${item.deviceId}-${item.sensorIndex}`}
                          onClick={() => selectContainer(item)}
                          className={`cursor-pointer transition ${
                            isSelected
                              ? "bg-emerald-50 dark:bg-emerald-950/20"
                              : "hover:bg-zinc-50 dark:hover:bg-zinc-900/60"
                          }`}
                        >
                          <td className="py-3.5 px-5 font-mono text-zinc-500 font-bold">
                            #{item.sensorIndex + 1}
                          </td>
                          <td className="py-3.5 px-5">
                            <div className="font-bold text-zinc-900 dark:text-white">{item.materialName}</div>
                            <div className="text-[11px] text-zinc-400 font-mono">{item.deviceId}</div>
                          </td>
                          <td className="py-3.5 px-5 font-mono font-bold text-emerald-600 dark:text-emerald-400">
                            {formatGrams(item.currentWeight)}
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
          </div>

          {/* Right Detail Section (5 Cols): Sticky Container Editor */}
          <div className="lg:col-span-5 sticky top-24">
            {selectedItem ? (
              <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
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
                      className="h-full bg-emerald-500 rounded-full transition-all"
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
                      className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white focus:outline-none focus:border-emerald-500"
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
                      className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white focus:outline-none focus:border-emerald-500"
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
                        className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white font-mono focus:outline-none focus:border-emerald-500"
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
                        className="w-full px-3 py-2.5 rounded-xl bg-zinc-50 dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-zinc-900 dark:text-white font-mono focus:outline-none focus:border-emerald-500"
                      />
                    </div>
                  </div>
                </div>

                <div className="pt-4 border-t border-zinc-100 dark:border-zinc-800 flex items-center justify-between text-xs text-zinc-500 font-mono">
                  <span>Last Updated: {formatDate(selectedItem.lastUpdated)}</span>
                  <button
                    onClick={handleSave}
                    disabled={saving}
                    className="px-4 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-semibold flex items-center gap-2 transition shadow-sm disabled:opacity-50"
                  >
                    <Save className="w-3.5 h-3.5" />
                    {saving ? "Saving..." : "Save to DynamoDB"}
                  </button>
                </div>
              </div>
            ) : (
              <div className="p-12 rounded-2xl border border-zinc-200 dark:border-zinc-800 flex items-center justify-center text-zinc-500 text-sm bg-white dark:bg-zinc-900/20">
                Select a container from the left panel to inspect and configure
              </div>
            )}
          </div>
        </div>
      </main>
    </div>
  );
}
