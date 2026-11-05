"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { JsonModal } from "@/components/JsonModal";
import { scanDynamoTable, saveDynamoItem, deleteDynamoItem } from "@/lib/actions/explorer";
import { TABLE_NAMES } from "@/lib/aws";
import { 
  Database, 
  Search, 
  Plus, 
  Trash2, 
  Eye, 
  RefreshCw, 
  AlertCircle,
  FileJson,
  CheckCircle2
} from "lucide-react";

const TABLES = [
  { id: TABLE_NAMES.DEVICES, name: "KitchenOS_Devices (Fleet)" },
  { id: TABLE_NAMES.INVENTORY, name: "KitchenOS_Inventory (6 Scales)" },
  { id: TABLE_NAMES.ACTIVITY, name: "KitchenOS_Activity (PIR & Weights)" },
  { id: TABLE_NAMES.USER_SETTINGS, name: "KitchenOS_UserSettings (Preferences)" },
  { id: TABLE_NAMES.FCM_TOKENS, name: "KitchenOS_FcmTokens (Push Tokens)" },
];

export default function DynamoExplorerPage() {
  const [selectedTable, setSelectedTable] = useState<string>(TABLES[0].id);
  const [items, setItems] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [activeModalItem, setActiveModalItem] = useState<any | null>(null);
  const [isNewItemModal, setIsNewItemModal] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [search, setSearch] = useState("");

  useEffect(() => {
    loadTable(selectedTable);
  }, [selectedTable]);

  async function loadTable(table: string) {
    setLoading(true);
    const res = await scanDynamoTable(table, 50);
    setItems(res.items);
    setLoading(false);
  }

  async function handleSave(updatedJson: string) {
    const res = await saveDynamoItem(selectedTable, updatedJson);
    if (res.success) {
      setNotice("DynamoDB item updated successfully.");
      await loadTable(selectedTable);
    } else {
      alert("Error saving item: " + res.error);
    }
    setTimeout(() => setNotice(null), 3000);
  }

  async function handleDelete(item: any) {
    if (!confirm("Are you sure you want to permanently delete this item from DynamoDB?")) return;

    // Determine primary key based on table
    let key: any = {};
    if (selectedTable.includes("Devices")) {
      key = { deviceId: item.deviceId };
    } else if (selectedTable.includes("Inventory")) {
      key = { deviceId: item.deviceId, sensorIndex: item.sensorIndex };
    } else if (selectedTable.includes("Activity")) {
      key = { deviceId: item.deviceId, timestamp: item.timestamp };
    } else if (selectedTable.includes("UserSettings") || selectedTable.includes("FcmTokens")) {
      key = { userId: item.userId };
    } else {
      key = item;
    }

    const res = await deleteDynamoItem(selectedTable, JSON.stringify(key));
    if (res.success) {
      setNotice("Item deleted from DynamoDB.");
      await loadTable(selectedTable);
    }
    setTimeout(() => setNotice(null), 3000);
  }

  const filteredItems = items.filter((item) =>
    JSON.stringify(item).toLowerCase().includes(search.toLowerCase())
  );

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Direct DynamoDB Data Explorer"
        subtitle="Execute live scans, inspect item attributes, and perform direct JSON CRUD operations"
      />

      <main className="p-8 space-y-6 flex-1">
        {notice && (
          <div className="p-4 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs flex items-center gap-2">
            <CheckCircle2 className="w-4 h-4" />
            <span>{notice}</span>
          </div>
        )}

        {/* Table Selector & Top Bar */}
        <div className="flex flex-col sm:flex-row gap-4 justify-between items-center">
          <div className="flex items-center gap-3 w-full sm:w-auto">
            <Database className="w-4 h-4 text-emerald-400" />
            <select
              value={selectedTable}
              onChange={(e) => setSelectedTable(e.target.value)}
              className="px-4 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-white font-medium focus:outline-none focus:border-emerald-500 transition"
            >
              {TABLES.map((t) => (
                <option key={t.id} value={t.id}>
                  {t.name}
                </option>
              ))}
            </select>

            <button
              onClick={() => loadTable(selectedTable)}
              disabled={loading}
              className="p-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-zinc-300 hover:text-white transition disabled:opacity-50"
              title="Refresh Scan"
            >
              <RefreshCw className={`w-4 h-4 ${loading ? "animate-spin text-emerald-400" : ""}`} />
            </button>
          </div>

          <div className="flex items-center gap-3 w-full sm:w-auto">
            <div className="relative flex-1 sm:w-64">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search raw attributes..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="w-full pl-9 pr-3 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500"
              />
            </div>

            <button
              onClick={() => {
                setActiveModalItem({
                  deviceId: "KitchenOS-NEW",
                  createdAt: new Date().toISOString(),
                });
                setIsNewItemModal(true);
              }}
              className="px-3.5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-xs font-semibold text-white flex items-center gap-1.5 transition shrink-0"
            >
              <Plus className="w-4 h-4" />
              New Item
            </button>
          </div>
        </div>

        {/* Raw Grid Table */}
        <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 overflow-hidden">
          <div className="p-4 bg-zinc-950/80 border-b border-zinc-800 flex items-center justify-between text-xs text-zinc-400">
            <span className="font-mono">
              Table: <span className="text-zinc-200">{selectedTable}</span>
            </span>
            <span className="font-mono">
              Scanned: <span className="text-emerald-400">{filteredItems.length}</span> items
            </span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs font-mono">
              <thead className="bg-zinc-950 border-b border-zinc-800 text-zinc-400">
                <tr>
                  <th className="py-3 px-6">Row #</th>
                  <th className="py-3 px-6">Primary Key / Summary</th>
                  <th className="py-3 px-6">Attributes Preview</th>
                  <th className="py-3 px-6 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-800/80">
                {filteredItems.map((item, idx) => {
                  const pk = item.deviceId || item.userId || item.id || `Item-${idx}`;
                  const sk = item.sensorIndex !== undefined ? ` • Slot #${item.sensorIndex + 1}` : "";

                  return (
                    <tr key={idx} className="hover:bg-zinc-900/60 transition">
                      <td className="py-3.5 px-6 text-zinc-500">{idx + 1}</td>
                      <td className="py-3.5 px-6 font-bold text-white">
                        {pk}
                        <span className="text-zinc-500 font-normal">{sk}</span>
                      </td>
                      <td className="py-3.5 px-6 text-zinc-400 truncate max-w-md">
                        {JSON.stringify(item)}
                      </td>
                      <td className="py-3.5 px-6 text-right">
                        <div className="flex items-center justify-end gap-2">
                          <button
                            onClick={() => {
                              setActiveModalItem(item);
                              setIsNewItemModal(false);
                            }}
                            className="p-1.5 rounded-lg bg-zinc-800 hover:bg-zinc-700 text-zinc-300 transition"
                            title="Inspect & Edit JSON"
                          >
                            <FileJson className="w-4 h-4 text-emerald-400" />
                          </button>
                          <button
                            onClick={() => handleDelete(item)}
                            className="p-1.5 rounded-lg bg-zinc-800 hover:bg-rose-500/20 text-zinc-400 hover:text-rose-400 transition"
                            title="Delete Item"
                          >
                            <Trash2 className="w-4 h-4" />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>

        {/* JSON Inspector & Editor Modal */}
        {activeModalItem && (
          <JsonModal
            isOpen={Boolean(activeModalItem)}
            onClose={() => setActiveModalItem(null)}
            title={isNewItemModal ? `New Item in ${selectedTable}` : `Edit DynamoDB Item`}
            data={activeModalItem}
            onSave={handleSave}
          />
        )}
      </main>
    </div>
  );
}

