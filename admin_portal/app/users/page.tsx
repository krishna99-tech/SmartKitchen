"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { Pagination } from "@/components/Pagination";
import { getUsers, toggleUserStatus, toggleUserGroup, deleteUser } from "@/lib/actions/users";
import { getDevices } from "@/lib/actions/devices";
import { CognitoUserItem, DeviceItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { ConfirmModal, ConfirmModalDetailItem } from "@/components/ConfirmModal";
import { 
  Users, 
  Search, 
  ShieldCheck, 
  Crown, 
  UserX, 
  UserCheck, 
  RefreshCw, 
  Cpu, 
  Scale, 
  Filter, 
  Plus, 
  X,
  ExternalLink,
  Trash2
} from "lucide-react";
import Link from "next/link";

const viewTabs = [
  { id: "all", label: "View all" },
  { id: "active", label: "Active" },
  { id: "admins", label: "Admins" },
  { id: "suspended", label: "Suspended" },
];

export default function UsersPage() {
  const [users, setUsers] = useState<CognitoUserItem[]>([]);
  const [devices, setDevices] = useState<DeviceItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [selectedTab, setSelectedTab] = useState<string>("all");
  const [busyUser, setBusyUser] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [errorNotice, setErrorNotice] = useState<string | null>(null);

  // Custom Confirmation Card Modal State
  const [confirmModal, setConfirmModal] = useState<{
    isOpen: boolean;
    title: string;
    description: React.ReactNode;
    confirmText: string;
    variant: "danger" | "warning" | "info";
    details: ConfirmModalDetailItem[];
    onConfirm: () => Promise<void>;
  } | null>(null);
  const [actionProcessing, setActionProcessing] = useState(false);

  // Pagination state
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(8);

  useEffect(() => {
    loadData();
  }, []);

  async function loadData() {
    setLoading(true);
    try {
      const [userRes, devRes] = await Promise.all([
        getUsers(),
        getDevices(),
      ]);
      setUsers(userRes.users || []);
      setDevices(devRes.devices || []);
    } catch (e) {
      console.error("Failed to load users and fleet:", e);
    } finally {
      setLoading(false);
    }
  }

  // Map devices to user sub or username
  const userDevicesMap: Record<string, DeviceItem[]> = {};
  devices.forEach((d) => {
    if (d.userId) {
      userDevicesMap[d.userId] = userDevicesMap[d.userId] || [];
      userDevicesMap[d.userId].push(d);
    }
  });

  // Action Confirmation Handlers
  function requestDeleteUser(user: CognitoUserItem, pairedDevices: DeviceItem[]) {
    setConfirmModal({
      isOpen: true,
      title: "Delete Cognito User",
      description: (
        <span>
          Are you sure you want to permanently delete user <strong className="text-zinc-900 dark:text-white">{user.email || user.username}</strong> from AWS Cognito? All access credentials, tokens, and profile attributes will be erased. This action is irreversible.
        </span>
      ),
      confirmText: "Delete User Permanently",
      variant: "danger",
      details: [
        { label: "Account Email", value: user.email || user.username },
        { label: "Cognito Sub UUID", value: user.sub },
        { 
          label: "Paired Fleet Impact", 
          value: pairedDevices.length > 0 
            ? `⚠️ ${pairedDevices.length} Hardware Device(s) (${pairedDevices.map(d => d.deviceId).join(", ")}) will lose owner`
            : "No active devices paired (Safe to delete)",
          warning: pairedDevices.length > 0
        },
      ],
      onConfirm: async () => {
        setActionProcessing(true);
        try {
          const res = await deleteUser(user.username);
          if (res.success) {
            setNotice(`User ${user.email || user.username} was permanently deleted from AWS Cognito.`);
            setConfirmModal(null);
            await loadData();
          } else {
            setErrorNotice(res.error || "Failed to delete user.");
          }
        } catch (err: any) {
          setErrorNotice(err.message || "An unexpected error occurred.");
        } finally {
          setActionProcessing(false);
        }
      },
    });
  }

  function requestToggleStatus(user: CognitoUserItem) {
    const willEnable = !user.enabled;
    setConfirmModal({
      isOpen: true,
      title: willEnable ? "Re-activate User Account" : "Suspend User Account",
      description: willEnable ? (
        <span>
          Re-activating <strong className="text-zinc-900 dark:text-white">{user.email || user.username}</strong> will restore their sign-in access to the mobile app and connected smart dispensers.
        </span>
      ) : (
        <span>
          Suspending <strong className="text-zinc-900 dark:text-white">{user.email || user.username}</strong> will immediately disable sign-in access. The account remains in the pool and can be reactivated anytime.
        </span>
      ),
      confirmText: willEnable ? "Activate Account" : "Suspend Account",
      variant: willEnable ? "info" : "warning",
      details: [
        { label: "Account Identity", value: user.email || user.username },
        { label: "Current Status", value: user.enabled ? "Active" : "Suspended" },
        { label: "Sub UUID", value: user.sub },
      ],
      onConfirm: async () => {
        setActionProcessing(true);
        try {
          const res = await toggleUserStatus(user.username, willEnable);
          if (res.success) {
            setNotice(`Account ${user.email || user.username} is now ${willEnable ? "Active" : "Suspended"}.`);
            setConfirmModal(null);
            await loadData();
          } else {
            setErrorNotice(res.error || "Failed to update user status.");
          }
        } catch (err: any) {
          setErrorNotice(err.message || "An unexpected error occurred.");
        } finally {
          setActionProcessing(false);
        }
      },
    });
  }

  function requestToggleAdmin(user: CognitoUserItem, isAdmin: boolean) {
    setConfirmModal({
      isOpen: true,
      title: isAdmin ? "Revoke Administrator Role" : "Grant Administrator Role",
      description: isAdmin ? (
        <span>
          Revoking admin rights for <strong className="text-zinc-900 dark:text-white">{user.email || user.username}</strong> will immediately remove their access to this Admin Portal.
        </span>
      ) : (
        <span>
          Granting administrator privileges to <strong className="text-zinc-900 dark:text-white">{user.email || user.username}</strong> will give them full access to all IoT devices, calibration, inventory, and users.
        </span>
      ),
      confirmText: isAdmin ? "Revoke Admin Rights" : "Grant Admin Access",
      variant: isAdmin ? "warning" : "info",
      details: [
        { label: "User", value: user.email || user.username },
        { label: "Target Group", value: "Admins" },
        { label: "Action", value: isAdmin ? "Remove from Admins" : "Add to Admins" },
      ],
      onConfirm: async () => {
        setActionProcessing(true);
        try {
          const res = await toggleUserGroup(user.username, "Admins", !isAdmin);
          if (res.success) {
            setNotice(`${isAdmin ? "Revoked Admin rights from" : "Granted Admin rights to"} ${user.email || user.username}.`);
            setConfirmModal(null);
            await loadData();
          } else {
            setErrorNotice(res.error || "Failed to update admin role.");
          }
        } catch (err: any) {
          setErrorNotice(err.message || "An unexpected error occurred.");
        } finally {
          setActionProcessing(false);
        }
      },
    });
  }

  async function handleToggleGroup(username: string, group: "Admins" | "Premium", hasGroup: boolean) {
    setBusyUser(username);
    await toggleUserGroup(username, group, !hasGroup);
    await loadData();
    setBusyUser(null);
    setNotice(`${!hasGroup ? "Added" : "Removed"} ${group} group for ${username}`);
    setTimeout(() => setNotice(null), 3500);
  }

  // Filter based on search and tab selection
  const filteredUsers = users.filter((u) => {
    const q = search.toLowerCase();
    const matchesSearch =
      u.username.toLowerCase().includes(q) ||
      (u.email || "").toLowerCase().includes(q) ||
      u.sub.toLowerCase().includes(q) ||
      u.groups.some((g) => g.toLowerCase().includes(q));

    if (!matchesSearch) return false;

    if (selectedTab === "active") return u.enabled;
    if (selectedTab === "admins") return u.groups.includes("Admins");
    if (selectedTab === "suspended") return !u.enabled;
    return true;
  });

  const paginatedUsers = filteredUsers.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  );

  return (
    <PageContainer
      title="AWS Cognito User Administration"
      subtitle="Manage user authentication, permissions, and hardware device ownership (KitchenOS_Users Pool)"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      error={errorNotice}
      onDismissError={() => setErrorNotice(null)}
      actions={
        <div className="flex items-center gap-2">
          <button
            onClick={loadData}
            disabled={loading}
            className="flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-700 dark:text-zinc-200 border border-zinc-200 dark:border-zinc-800 text-xs font-semibold transition cursor-pointer"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
            <span className="hidden sm:inline">Refresh Directory</span>
          </button>
        </div>
      }
    >
      {/* Untitled UI Style TableCard */}
      <div className="rounded-2xl bg-white dark:bg-zinc-900/60 border border-zinc-200 dark:border-zinc-800 shadow-sm overflow-hidden flex flex-col">
        {/* TableCard Header */}
        <div className="p-5 sm:p-6 border-b border-zinc-200 dark:border-zinc-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <div className="flex items-center gap-2.5">
              <h2 className="text-base sm:text-lg font-bold text-zinc-900 dark:text-white tracking-tight">
                Cognito User Directory
              </h2>
              <span className="px-2 py-0.5 rounded-full text-[11px] font-semibold font-mono bg-zinc-100 dark:bg-zinc-800 text-zinc-800 dark:text-zinc-200 border border-zinc-300 dark:border-zinc-700">
                {users.length} registered
              </span>
            </div>
            <p className="text-xs text-zinc-500 dark:text-zinc-400 mt-1">
              Direct telemetry mapping from AWS Cognito User Pool with live DynamoDB hardware device bindings.
            </p>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <span className="text-xs text-zinc-500 font-mono">
              Pool ID: <code className="text-zinc-800 dark:text-zinc-300">ap-south-1_N9ctWk5kP</code>
            </span>
          </div>
        </div>

        {/* Tab List & Search / Filters Toolbar */}
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 px-5 py-3 border-b border-zinc-200 dark:border-zinc-800 bg-zinc-50/50 dark:bg-zinc-950/40">
          {/* Minimal Button Tabs */}
          <div className="flex items-center gap-1 overflow-x-auto pb-1 md:pb-0">
            {viewTabs.map((tab) => {
              const isSelected = selectedTab === tab.id;
              return (
                <button
                  key={tab.id}
                  onClick={() => {
                    setSelectedTab(tab.id);
                    setCurrentPage(1);
                  }}
                  className={`px-3 py-1.5 rounded-lg text-xs font-semibold transition cursor-pointer shrink-0 ${
                    isSelected
                      ? "bg-zinc-900 text-white dark:bg-white dark:text-black shadow-xs"
                      : "text-zinc-600 dark:text-zinc-400 hover:text-zinc-900 dark:hover:text-white hover:bg-zinc-200/60 dark:hover:bg-zinc-800/60"
                  }`}
                >
                  {tab.label}
                </button>
              );
            })}
          </div>

          {/* Search Input with Shortcut Badge */}
          <div className="flex items-center gap-2.5 w-full md:w-auto">
            <div className="relative flex-1 md:w-72">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search by email, ID, sub, role..."
                value={search}
                onChange={(e) => {
                  setSearch(e.target.value);
                  setCurrentPage(1);
                }}
                className="w-full pl-9 pr-12 py-1.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-xs"
              />
              <span className="hidden sm:inline-block absolute right-2.5 top-1/2 -translate-y-1/2 text-[10px] font-mono text-zinc-400 px-1.5 py-0.5 rounded bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700">
                ⌘K
              </span>
            </div>

            {search && (
              <button
                onClick={() => setSearch("")}
                className="p-1.5 rounded-lg text-zinc-400 hover:text-zinc-900 dark:hover:text-white hover:bg-zinc-200 dark:hover:bg-zinc-800 transition text-xs cursor-pointer"
                title="Clear Search"
              >
                <X className="w-4 h-4" />
              </button>
            )}
          </div>
        </div>

        {/* User Table with Device Ownership */}
        <div className="overflow-x-auto">
          {loading ? (
            <div className="p-16 text-center text-xs text-zinc-500 space-y-2">
              <RefreshCw className="w-6 h-6 animate-spin mx-auto text-zinc-700 dark:text-zinc-300" />
              <p>Querying AWS Cognito Identity Provider & Hardware bindings...</p>
            </div>
          ) : filteredUsers.length === 0 ? (
            /* Untitled UI Empty State */
            <div className="flex flex-col items-center justify-center px-8 py-16 text-center space-y-3">
              <div className="w-12 h-12 rounded-2xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-500 shadow-xs">
                <Users className="w-6 h-6" />
              </div>
              <div className="space-y-1 max-w-sm">
                <h3 className="text-sm font-bold text-zinc-900 dark:text-white">No users found</h3>
                <p className="text-xs text-zinc-500">
                  {search
                    ? `Your search "${search}" did not match any Cognito users.`
                    : "No users exist under this filter category."}
                </p>
              </div>
              <div className="pt-2 flex items-center gap-2">
                {search && (
                  <button
                    onClick={() => setSearch("")}
                    className="px-3.5 py-1.5 rounded-xl border border-zinc-200 dark:border-zinc-800 hover:bg-zinc-100 dark:hover:bg-zinc-800 text-xs font-semibold text-zinc-700 dark:text-zinc-300 transition cursor-pointer"
                  >
                    Clear search
                  </button>
                )}
                <button
                  onClick={() => setSelectedTab("all")}
                  className="px-3.5 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold transition cursor-pointer"
                >
                  View all users
                </button>
              </div>
            </div>
          ) : (
            <table className="w-full text-left text-xs min-w-[850px]">
              <thead className="bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 text-zinc-500 dark:text-zinc-400 font-medium">
                <tr>
                  <th className="py-3.5 px-6">User / Identity</th>
                  <th className="py-3.5 px-6">Paired Hardware Fleet</th>
                  <th className="py-3.5 px-6">Status</th>
                  <th className="py-3.5 px-6">Roles</th>
                  <th className="py-3.5 px-6">Registered On</th>
                  <th className="py-3.5 px-6 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                {paginatedUsers.map((u) => {
                  const isAdmin = u.groups.includes("Admins");
                  const isPremium = u.groups.includes("Premium");
                  const isBusy = busyUser === u.username;

                  // Find devices paired to this user (via sub or username)
                  const pairedDevices = userDevicesMap[u.sub] || userDevicesMap[u.username] || [];

                  return (
                    <tr
                      key={u.username}
                      className="hover:bg-zinc-50/80 dark:hover:bg-zinc-800/40 transition"
                    >
                      {/* Identity */}
                      <td className="py-4 px-6">
                        <div className="font-bold text-zinc-900 dark:text-white text-sm flex items-center gap-2">
                          {u.email || u.username}
                          {!u.enabled && (
                            <span className="text-[10px] text-rose-500 font-semibold px-1.5 py-0.5 rounded bg-rose-500/10 border border-rose-500/20">
                              Suspended
                            </span>
                          )}
                        </div>
                        <div className="text-[11px] text-zinc-500 font-mono flex items-center gap-1.5 mt-0.5">
                          <span>Sub:</span>
                          <span className="text-zinc-700 dark:text-zinc-300 truncate max-w-[170px]" title={u.sub}>
                            {u.sub}
                          </span>
                        </div>
                      </td>

                      {/* Paired / Configured Devices (Addressing User Request) */}
                      <td className="py-4 px-6">
                        {pairedDevices.length === 0 ? (
                          <span className="text-zinc-400 text-xs italic">No devices paired</span>
                        ) : (
                          <div className="space-y-1.5">
                            {pairedDevices.map((dev) => (
                              <div
                                key={dev.deviceId}
                                className="inline-flex items-center gap-2 px-2.5 py-1 rounded-lg bg-zinc-100 dark:bg-zinc-800/90 border border-zinc-200 dark:border-zinc-700 text-[11px] font-mono mr-1.5"
                              >
                                <span
                                  className={`w-1.5 h-1.5 rounded-full ${
                                    dev.status === "ONLINE"
                                      ? "bg-emerald-500 animate-pulse"
                                      : "bg-zinc-400"
                                  }`}
                                />
                                <Link
                                  href="/devices"
                                  className="font-bold text-zinc-900 dark:text-white hover:underline flex items-center gap-1"
                                  title={`Inspect ${dev.deviceId}`}
                                >
                                  {dev.deviceId}
                                  <ExternalLink className="w-2.5 h-2.5 opacity-60" />
                                </Link>
                                <span className="text-zinc-500 text-[10px] border-l border-zinc-300 dark:border-zinc-600 pl-1.5">
                                  {dev.scaleCount} Scales
                                </span>
                              </div>
                            ))}
                          </div>
                        )}
                      </td>

                      {/* Account Status */}
                      <td className="py-4 px-6">
                        <Badge
                          variant={
                            u.status === "CONFIRMED"
                              ? "success"
                              : u.status === "FORCE_CHANGE_PASSWORD"
                              ? "warning"
                              : "neutral"
                          }
                        >
                          {u.status}
                        </Badge>
                      </td>

                      {/* Roles / Groups */}
                      <td className="py-4 px-6">
                        <div className="flex items-center gap-1.5 flex-wrap">
                          {isAdmin && (
                            <Badge variant="danger" className="flex items-center gap-1">
                              <ShieldCheck className="w-3 h-3" />
                              Admin
                            </Badge>
                          )}
                          {isPremium && (
                            <Badge variant="warning" className="flex items-center gap-1">
                              <Crown className="w-3 h-3" />
                              Premium
                            </Badge>
                          )}
                          {!isAdmin && !isPremium && (
                            <span className="text-zinc-400 text-[11px] font-medium">Standard</span>
                          )}
                        </div>
                      </td>

                      {/* Creation Date */}
                      <td className="py-4 px-6 font-mono text-zinc-500 dark:text-zinc-400 text-[11px]">
                        {formatDate(u.createdAt)}
                      </td>

                      {/* Actions with Custom Confirmation Card */}
                      <td className="py-4 px-6 text-right">
                        <div className="flex items-center justify-end gap-1.5">
                          {/* Toggle Admin Role */}
                          <button
                            onClick={() => requestToggleAdmin(u, isAdmin)}
                            disabled={isBusy || actionProcessing}
                            className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                              isAdmin
                                ? "bg-rose-500/10 border-rose-500/20 text-rose-600 dark:text-rose-400 hover:bg-rose-500/20"
                                : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                            }`}
                            title={isAdmin ? "Revoke Admin Rights" : "Grant Admin Rights"}
                          >
                            <ShieldCheck className="w-3.5 h-3.5" />
                          </button>

                          {/* Toggle Premium Subscription */}
                          <button
                            onClick={() => handleToggleGroup(u.username, "Premium", isPremium)}
                            disabled={isBusy || actionProcessing}
                            className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                              isPremium
                                ? "bg-amber-500/10 border-amber-500/20 text-amber-600 dark:text-amber-400 hover:bg-amber-500/20"
                                : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:bg-zinc-200 dark:hover:bg-zinc-700"
                            }`}
                            title={isPremium ? "Revoke Premium Subscription" : "Grant Premium Subscription"}
                          >
                            <Crown className="w-3.5 h-3.5" />
                          </button>

                          {/* Suspend / Re-activate */}
                          <button
                            onClick={() => requestToggleStatus(u)}
                            disabled={isBusy || actionProcessing}
                            className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                              !u.enabled
                                ? "bg-zinc-900 text-white dark:bg-white dark:text-black border-transparent hover:opacity-90"
                                : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:text-amber-600 hover:border-amber-500/30"
                            }`}
                            title={u.enabled ? "Suspend Account" : "Re-activate Account"}
                          >
                            {u.enabled ? <UserX className="w-3.5 h-3.5" /> : <UserCheck className="w-3.5 h-3.5" />}
                          </button>

                          {/* Delete Cognito User (Opens Custom Confirmation Card) */}
                          <button
                            onClick={() => requestDeleteUser(u, pairedDevices)}
                            disabled={isBusy || actionProcessing}
                            className="p-2 rounded-lg border border-transparent hover:border-rose-500/30 bg-zinc-100 dark:bg-zinc-800 hover:bg-rose-500/10 text-zinc-400 hover:text-rose-600 dark:hover:text-rose-400 text-xs transition cursor-pointer"
                            title="Delete User Permanently"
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
          )}
        </div>

        {/* Minimal Pagination at Bottom */}
        <Pagination
          currentPage={currentPage}
          totalItems={filteredUsers.length}
          pageSize={pageSize}
          onPageChange={setCurrentPage}
          pageSizeOptions={[5, 8, 15, 30]}
          onPageSizeChange={(newSize) => {
            setPageSize(newSize);
            setCurrentPage(1);
          }}
        />
      </div>

      {/* Custom Confirmation Card Modal for Delete and Administrative Actions */}
      {confirmModal && (
        <ConfirmModal
          isOpen={confirmModal.isOpen}
          onClose={() => {
            if (!actionProcessing) setConfirmModal(null);
          }}
          onConfirm={confirmModal.onConfirm}
          title={confirmModal.title}
          description={confirmModal.description}
          confirmText={confirmModal.confirmText}
          variant={confirmModal.variant}
          details={confirmModal.details}
          isLoading={actionProcessing}
        />
      )}
    </PageContainer>
  );
}
