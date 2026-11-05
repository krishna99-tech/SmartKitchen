"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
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
  RotateCcw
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

  return (
    <PageContainer
      title="Smart Container Pantry Management"
      subtitle="Manage food items across the 6-scale load cell array (KitchenOS_Inventory table)"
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
                onChange={(e) => setSearch(e.target.value)}
                className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
              />
            </div>

            <select
              value={filterStatus}
              onChange={(e) => setFilterStatus(e.target.value)}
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
                    <th className="py-3 px-5">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                  {loading ? (
                    <tr>
                      <td colSpan={4} className="py-12 text-center text-zinc-500">
                        <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-zinc-700 dark:text-zinc-300" />
                        Scanning KitchenOS_Inventory...
                      </td>
                    </tr>
                  ) : filteredItems.length === 0 ? (
                    <tr>
                      <td colSpan={4} className="py-12 text-center text-zinc-500">
                        <Boxes className="w-6 h-6 mx-auto mb-2 text-zinc-400" />
                        No inventory containers match the search filters.
                      </td>
                    </tr>
                  ) : (
                    filteredItems.map((item) => {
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
        </div>

        {/* Right Detail Section (5 Cols): Inspector & Editor */}
        <div className="lg:col-span-5 lg:sticky lg:top-24">
          {selectedItem ? (
            <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-5 shadow-sm">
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
