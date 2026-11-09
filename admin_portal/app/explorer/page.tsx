"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { JsonModal } from "@/components/JsonModal";
import { Pagination } from "@/components/Pagination";
import { scanDynamoTable, saveDynamoItem, deleteDynamoItem } from "@/lib/actions/explorer";
import { getUserDirectory, UserDirectoryMap } from "@/lib/actions/users";
import { TABLE_NAMES } from "@/lib/aws";
import { 
  Database, 
  Search, 
  Plus, 
  Trash2, 
  Eye, 
  RefreshCw, 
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
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);
  const [userDirectory, setUserDirectory] = useState<UserDirectoryMap>({});

  useEffect(() => {
    getUserDirectory().then((map) => {
      if (map) setUserDirectory(map);
    }).catch(() => {});
  }, []);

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

    let key: any = {};
    if (selectedTable.includes("Devices")) {
      key = { deviceId: item.deviceId };
    } else if (selectedTable.includes("Inventory")) {
      key = { deviceId: item.deviceId, material: item.material || item.materialName };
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

  const paginatedItems = filteredItems.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  );

  return (
    <PageContainer
      title="Direct DynamoDB Data Explorer"
      subtitle="Execute live scans, inspect item attributes, and perform direct JSON CRUD operations"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      actions={
        <button
          onClick={() => {
            setActiveModalItem({
              deviceId: "KitchenOS-NEW",
              createdAt: new Date().toISOString(),
            });
            setIsNewItemModal(true);
          }}
          className="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
        >
          <Plus className="w-3.5 h-3.5" />
          <span>New Item</span>
        </button>
      }
    >
      <div className="space-y-4">
        {/* Table Selector & Top Bar */}
        <div className="flex flex-col sm:flex-row gap-4 justify-between items-center">
          <div className="flex items-center gap-3 w-full sm:w-auto">
            <Database className="w-4 h-4 text-zinc-500" />
            <select
              value={selectedTable}
              onChange={(e) => {
                setSelectedTable(e.target.value);
                setCurrentPage(1);
              }}
              className="px-3.5 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white font-medium focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm cursor-pointer"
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
              className="p-2.5 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 border border-zinc-200 dark:border-zinc-800 text-zinc-700 dark:text-zinc-300 transition disabled:opacity-50 cursor-pointer"
              title="Refresh Scan"
            >
              <RefreshCw className={`w-4 h-4 ${loading ? "animate-spin text-zinc-900 dark:text-white" : ""}`} />
            </button>
          </div>

          <div className="flex items-center gap-3 w-full sm:w-auto">
            <div className="relative flex-1 sm:w-64">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search raw attributes..."
                value={search}
                onChange={(e) => {
                  setSearch(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full pl-9 pr-3 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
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
              className="sm:hidden px-3 py-2.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold flex items-center gap-1.5 transition shrink-0"
            >
              <Plus className="w-4 h-4" />
              New
            </button>
          </div>
        </div>

        {/* Raw Grid Table */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
          <div className="p-4 bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between text-xs text-zinc-500">
            <span className="font-mono">
              Scanned: <strong className="text-zinc-800 dark:text-zinc-200">{filteredItems.length}</strong> items
            </span>
            <span className="text-[11px] font-mono">Limit: 50 items/page</span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs font-mono min-w-[700px]">
              <thead className="bg-zinc-50/50 dark:bg-zinc-950/40 border-b border-zinc-200 dark:border-zinc-800 text-zinc-500">
                <tr>
                  <th className="py-3 px-6">Primary Key / Identity</th>
                  <th className="py-3 px-6">Raw Item Preview</th>
                  <th className="py-3 px-6 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                {loading ? (
                  <tr>
                    <td colSpan={3} className="py-12 text-center text-zinc-500 font-sans">
                      <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-zinc-700 dark:text-zinc-300" />
                      Executing DynamoDB ScanCommand on {selectedTable}...
                    </td>
                  </tr>
                ) : filteredItems.length === 0 ? (
                  <tr>
                    <td colSpan={3} className="py-12 text-center text-zinc-500 font-sans">
                      <FileJson className="w-6 h-6 mx-auto mb-2 text-zinc-400" />
                      No items found in {selectedTable}.
                    </td>
                  </tr>
                ) : (
                  paginatedItems.map((item, idx) => {
                    const primaryKey = item.deviceId || item.userId || item.id || `Item #${idx + 1}`;
                    const itemUserId = item.ownerId || item.userId;
                    const resolvedUser = itemUserId ? userDirectory[String(itemUserId)] : null;

                    return (
                      <tr key={idx} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50 transition">
                        <td className="py-3.5 px-6 font-bold text-zinc-900 dark:text-white max-w-[240px]">
                          <div className="truncate font-mono">{primaryKey}</div>
                          {resolvedUser && (
                            <div className="text-[11px] text-emerald-500 font-sans font-medium flex items-center gap-1 mt-0.5 truncate">
                              <span>👤</span>
                              <span className="truncate">{resolvedUser.name}</span>
                              <span className="text-zinc-500 text-[10px] font-mono">({resolvedUser.email})</span>
                            </div>
                          )}
                        </td>
                        <td className="py-3.5 px-6 text-zinc-500 dark:text-zinc-400 truncate max-w-[450px]">
                          {JSON.stringify(item)}
                        </td>
                        <td className="py-3.5 px-6 text-right">
                          <div className="flex items-center justify-end gap-2">
                            <button
                              onClick={() => {
                                setActiveModalItem(item);
                                setIsNewItemModal(false);
                              }}
                              className="p-1.5 rounded-lg bg-zinc-100 dark:bg-zinc-800 hover:bg-zinc-200 dark:hover:bg-zinc-700 text-zinc-700 dark:text-zinc-300 transition cursor-pointer"
                              title="Inspect & Edit JSON"
                            >
                              <Eye className="w-3.5 h-3.5" />
                            </button>
                            <button
                              onClick={() => handleDelete(item)}
                              className="p-1.5 rounded-lg text-rose-500 hover:bg-rose-500/10 transition cursor-pointer"
                              title="Delete Item"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </div>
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
            pageSizeOptions={[5, 10, 25, 50]}
            onPageSizeChange={(newSize) => {
              setPageSize(newSize);
              setCurrentPage(1);
            }}
          />
        </div>
      </div>

      {/* JSON Edit Modal */}
      {activeModalItem && (
        <JsonModal
          isOpen={Boolean(activeModalItem)}
          data={activeModalItem}
          title={`${isNewItemModal ? "Create Item in" : "Inspect Item:"} ${selectedTable}`}
          onSave={handleSave}
          onClose={() => setActiveModalItem(null)}
          userMap={userDirectory}
        />
      )}
    </PageContainer>
  );
}
