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
  Edit3, 
  Check, 
  X, 
  AlertTriangle, 
  Filter,
  Scale
} from "lucide-react";

export default function InventoryPage() {
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [filterStatus, setFilterStatus] = useState<string>("ALL");
  const [editingItem, setEditingItem] = useState<InventoryItem | null>(null);
  const [editForm, setEditForm] = useState({
    materialName: "",
    targetWeight: 1000,
    minThreshold: 200,
    category: "",
  });
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    loadInventory();
  }, []);

  async function loadInventory() {
    setLoading(true);
    const res = await getInventory();
    setItems(res.items);
    setLoading(false);
  }

  function startEdit(item: InventoryItem) {
    setEditingItem(item);
    setEditForm({
      materialName: item.materialName,
      targetWeight: item.targetWeight || 1000,
      minThreshold: item.minThreshold,
      category: item.category || "General",
    });
  }

  async function handleSaveEdit() {
    if (!editingItem) return;
    setSaving(true);
    await updateContainerDetails(editingItem.deviceId, editingItem.sensorIndex, {
      materialName: editForm.materialName,
      targetWeight: Number(editForm.targetWeight),
      minThreshold: Number(editForm.minThreshold),
      category: editForm.category,
    });
    await loadInventory();
    setSaving(false);
    setEditingItem(null);
  }

  const filteredItems = items.filter((item) => {
    const matchesSearch =
      item.materialName.toLowerCase().includes(search.toLowerCase()) ||
      item.deviceId.toLowerCase().includes(search.toLowerCase()) ||
      (item.category || "").toLowerCase().includes(search.toLowerCase());

    const matchesStatus =
      filterStatus === "ALL" || item.status === filterStatus;

    return matchesSearch && matchesStatus;
  });

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Smart Inventory & Pantry Management"
        subtitle="Manage food items across the 6-scale load cell matrix (KitchenOS_Inventory table)"
      />

      <main className="p-8 space-y-6 flex-1">
        {/* Search & Filter Bar */}
        <div className="flex flex-col sm:flex-row gap-4 justify-between items-center">
          <div className="relative w-full sm:w-96">
            <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search by food name, device ID, category..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500 transition"
            />
          </div>

          <div className="flex items-center gap-2 w-full sm:w-auto">
            <Filter className="w-4 h-4 text-zinc-400" />
            <select
              value={filterStatus}
              onChange={(e) => setFilterStatus(e.target.value)}
              className="px-3 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 focus:outline-none focus:border-emerald-500 transition"
            >
              <option value="ALL">All Statuses</option>
              <option value="NORMAL">Normal</option>
              <option value="LOW_STOCK">Low Stock</option>
              <option value="EMPTY">Empty</option>
            </select>
          </div>
        </div>

        {/* Inventory Data Table */}
        <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 overflow-hidden">
          <table className="w-full text-left text-xs">
            <thead className="bg-zinc-950/80 border-b border-zinc-800 text-zinc-400 font-medium">
              <tr>
                <th className="py-3.5 px-6">Slot #</th>
                <th className="py-3.5 px-6">Material / Item</th>
                <th className="py-3.5 px-6">Device ID</th>
                <th className="py-3.5 px-6">Current Weight</th>
                <th className="py-3.5 px-6">Target / Min</th>
                <th className="py-3.5 px-6">Status</th>
                <th className="py-3.5 px-6">Last Updated</th>
                <th className="py-3.5 px-6 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-800/80">
              {filteredItems.map((item) => {
                const target = item.targetWeight || 1000;
                const percentage = Math.min(100, Math.round((item.currentWeight / target) * 100));

                return (
                  <tr
                    key={`${item.deviceId}-${item.sensorIndex}`}
                    className="hover:bg-zinc-900/60 transition group"
                  >
                    <td className="py-4 px-6 font-mono text-zinc-400 font-semibold">
                      Scale #{item.sensorIndex + 1}
                    </td>
                    <td className="py-4 px-6">
                      <div className="font-bold text-white text-sm">{item.materialName}</div>
                      <div className="text-[11px] text-zinc-500 font-medium mt-0.5">
                        {item.category || "General"}
                      </div>
                    </td>
                    <td className="py-4 px-6 font-mono text-zinc-400 text-[11px]">
                      {item.deviceId}
                    </td>
                    <td className="py-4 px-6">
                      <div className="font-bold text-emerald-400 font-mono text-sm">
                        {formatGrams(item.currentWeight)}
                      </div>
                      <div className="w-24 bg-zinc-800 h-1.5 rounded-full overflow-hidden mt-1.5">
                        <div
                          className={`h-full rounded-full ${
                            item.status === "NORMAL" ? "bg-emerald-400" : "bg-amber-400"
                          }`}
                          style={{ width: `${percentage}%` }}
                        />
                      </div>
                    </td>
                    <td className="py-4 px-6 font-mono text-zinc-300">
                      <div>Target: {formatGrams(target)}</div>
                      <div className="text-zinc-500 text-[11px]">Min: {formatGrams(item.minThreshold)}</div>
                    </td>
                    <td className="py-4 px-6">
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
                    <td className="py-4 px-6 text-zinc-400 text-[11px] font-mono">
                      {formatDate(item.lastUpdated)}
                    </td>
                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => startEdit(item)}
                        className="px-3 py-1.5 rounded-lg bg-zinc-800 hover:bg-zinc-700 text-zinc-200 text-xs font-medium flex items-center gap-1.5 ml-auto transition"
                      >
                        <Edit3 className="w-3.5 h-3.5 text-emerald-400" />
                        Edit Item
                      </button>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>

        {/* Edit Container Modal */}
        {editingItem && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 backdrop-blur-sm p-4">
            <div className="w-full max-w-md rounded-2xl bg-zinc-950 border border-zinc-800 p-6 space-y-5 shadow-2xl">
              <div className="flex items-center justify-between pb-3 border-b border-zinc-800">
                <div>
                  <h3 className="text-sm font-bold text-white">
                    Edit Smart Container (Scale #{editingItem.sensorIndex + 1})
                  </h3>
                  <p className="text-xs text-zinc-400 font-mono mt-0.5">{editingItem.deviceId}</p>
                </div>
                <button
                  onClick={() => setEditingItem(null)}
                  className="p-1 rounded text-zinc-400 hover:text-white"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>

              <div className="space-y-4 text-xs">
                <div>
                  <label className="block text-zinc-400 mb-1 font-medium">Food Item Name</label>
                  <input
                    type="text"
                    value={editForm.materialName}
                    onChange={(e) => setEditForm({ ...editForm, materialName: e.target.value })}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-900 border border-zinc-800 text-white focus:outline-none focus:border-emerald-500"
                  />
                </div>

                <div>
                  <label className="block text-zinc-400 mb-1 font-medium">Category</label>
                  <input
                    type="text"
                    value={editForm.category}
                    onChange={(e) => setEditForm({ ...editForm, category: e.target.value })}
                    className="w-full px-3 py-2 rounded-xl bg-zinc-900 border border-zinc-800 text-white focus:outline-none focus:border-emerald-500"
                  />
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-zinc-400 mb-1 font-medium">Target Capacity (g)</label>
                    <input
                      type="number"
                      value={editForm.targetWeight}
                      onChange={(e) => setEditForm({ ...editForm, targetWeight: Number(e.target.value) })}
                      className="w-full px-3 py-2 rounded-xl bg-zinc-900 border border-zinc-800 text-white focus:outline-none focus:border-emerald-500 font-mono"
                    />
                  </div>

                  <div>
                    <label className="block text-zinc-400 mb-1 font-medium">Low Stock Alarm (g)</label>
                    <input
                      type="number"
                      value={editForm.minThreshold}
                      onChange={(e) => setEditForm({ ...editForm, minThreshold: Number(e.target.value) })}
                      className="w-full px-3 py-2 rounded-xl bg-zinc-900 border border-zinc-800 text-white focus:outline-none focus:border-emerald-500 font-mono"
                    />
                  </div>
                </div>
              </div>

              <div className="pt-4 border-t border-zinc-800 flex items-center justify-end gap-3">
                <button
                  onClick={() => setEditingItem(null)}
                  className="px-4 py-2 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-zinc-300 hover:bg-zinc-800"
                >
                  Cancel
                </button>
                <button
                  onClick={handleSaveEdit}
                  disabled={saving}
                  className="px-4 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-xs font-semibold text-white transition disabled:opacity-50"
                >
                  {saving ? "Saving..." : "Save to DynamoDB"}
                </button>
              </div>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}

