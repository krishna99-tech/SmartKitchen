"use client";

import { useState, useEffect } from "react";
import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { getUsers, toggleUserStatus, toggleUserGroup } from "@/lib/actions/users";
import { CognitoUserItem } from "@/lib/types";
import { formatDate } from "@/lib/utils";
import { 
  Users, 
  Search, 
  ShieldCheck, 
  Crown, 
  UserX, 
  UserCheck, 
  RefreshCw 
} from "lucide-react";

export default function UsersPage() {
  const [users, setUsers] = useState<CognitoUserItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [busyUser, setBusyUser] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  useEffect(() => {
    loadUsers();
  }, []);

  async function loadUsers() {
    setLoading(true);
    const res = await getUsers();
    setUsers(res.users);
    setLoading(false);
  }

  async function handleToggleStatus(username: string, currentEnabled: boolean) {
    setBusyUser(username);
    await toggleUserStatus(username, !currentEnabled);
    await loadUsers();
    setBusyUser(null);
    setNotice(`Updated account status for ${username}`);
    setTimeout(() => setNotice(null), 3500);
  }

  async function handleToggleGroup(username: string, group: "Admins" | "Premium", hasGroup: boolean) {
    setBusyUser(username);
    await toggleUserGroup(username, group, !hasGroup);
    await loadUsers();
    setBusyUser(null);
    setNotice(`${!hasGroup ? "Added" : "Removed"} ${group} group for ${username}`);
    setTimeout(() => setNotice(null), 3500);
  }

  const filteredUsers = users.filter((u) => {
    const q = search.toLowerCase();
    return (
      u.username.toLowerCase().includes(q) ||
      (u.email || "").toLowerCase().includes(q) ||
      u.groups.some((g) => g.toLowerCase().includes(q))
    );
  });

  return (
    <PageContainer
      title="AWS Cognito User Administration"
      subtitle="Manage user authentication, permissions, and group memberships (KitchenOS_Users Pool)"
      notice={notice}
      onDismissNotice={() => setNotice(null)}
      actions={
        <button
          onClick={loadUsers}
          disabled={loading}
          className="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-zinc-900 text-white dark:bg-white dark:text-black text-xs font-semibold hover:opacity-90 transition cursor-pointer"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
          <span>Refresh Users</span>
        </button>
      }
    >
      <div className="space-y-4">
        {/* Search */}
        <div className="relative w-full sm:w-96">
          <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search users by email, username, group..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-white dark:bg-zinc-900 border border-zinc-200 dark:border-zinc-800 text-xs text-zinc-900 dark:text-white placeholder:text-zinc-500 focus:outline-none focus:border-zinc-900 dark:focus:border-white transition shadow-sm"
          />
        </div>

        {/* User Table */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs min-w-[700px]">
              <thead className="bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 text-zinc-500 dark:text-zinc-400 font-medium">
                <tr>
                  <th className="py-3.5 px-6">User / Email</th>
                  <th className="py-3.5 px-6">Cognito Sub</th>
                  <th className="py-3.5 px-6">Status</th>
                  <th className="py-3.5 px-6">Groups</th>
                  <th className="py-3.5 px-6">Registered On</th>
                  <th className="py-3.5 px-6 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800/80">
                {loading ? (
                  <tr>
                    <td colSpan={6} className="py-12 text-center text-zinc-500">
                      <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-zinc-700 dark:text-zinc-300" />
                      Loading Cognito User Pool...
                    </td>
                  </tr>
                ) : filteredUsers.length === 0 ? (
                  <tr>
                    <td colSpan={6} className="py-12 text-center text-zinc-500">
                      <Users className="w-6 h-6 mx-auto mb-2 text-zinc-400" />
                      No registered Cognito users found.
                    </td>
                  </tr>
                ) : (
                  filteredUsers.map((u) => {
                    const isAdmin = u.groups.includes("Admins");
                    const isPremium = u.groups.includes("Premium");
                    const isBusy = busyUser === u.username;

                    return (
                      <tr key={u.username} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50 transition">
                        <td className="py-4 px-6">
                          <div className="font-bold text-zinc-900 dark:text-white text-sm flex items-center gap-2">
                            {u.email || u.username}
                            {!u.enabled && (
                              <span className="text-[10px] text-rose-500 font-normal px-1.5 py-0.5 rounded bg-rose-500/10 border border-rose-500/20">
                                Suspended
                              </span>
                            )}
                          </div>
                          <div className="text-[11px] text-zinc-500 font-mono flex items-center gap-1 mt-0.5">
                            <span>ID:</span>
                            {u.username}
                          </div>
                        </td>
                        <td className="py-4 px-6 font-mono text-zinc-500 dark:text-zinc-400 text-[11px] truncate max-w-[160px]">
                          {u.sub}
                        </td>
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
                              <span className="text-zinc-400 text-[11px]">Standard</span>
                            )}
                          </div>
                        </td>
                        <td className="py-4 px-6 font-mono text-zinc-500 dark:text-zinc-400 text-[11px]">
                          {formatDate(u.createdAt)}
                        </td>
                        <td className="py-4 px-6 text-right">
                          <div className="flex items-center justify-end gap-2">
                            {/* Toggle Admin */}
                            <button
                              onClick={() => handleToggleGroup(u.username, "Admins", isAdmin)}
                              disabled={isBusy}
                              className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                                isAdmin
                                  ? "bg-rose-500/10 border-rose-500/20 text-rose-600 dark:text-rose-400 hover:bg-rose-500/20"
                                  : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:bg-zinc-200"
                              }`}
                              title={isAdmin ? "Revoke Admin Rights" : "Grant Admin Rights"}
                            >
                              <ShieldCheck className="w-3.5 h-3.5" />
                            </button>

                            {/* Toggle Premium */}
                            <button
                              onClick={() => handleToggleGroup(u.username, "Premium", isPremium)}
                              disabled={isBusy}
                              className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                                isPremium
                                  ? "bg-amber-500/10 border-amber-500/20 text-amber-600 dark:text-amber-400 hover:bg-amber-500/20"
                                  : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:bg-zinc-200"
                              }`}
                              title={isPremium ? "Revoke Premium" : "Grant Premium"}
                            >
                              <Crown className="w-3.5 h-3.5" />
                            </button>

                            {/* Toggle Enable/Disable */}
                            <button
                              onClick={() => handleToggleStatus(u.username, u.enabled)}
                              disabled={isBusy}
                              className={`p-2 rounded-lg border text-xs transition cursor-pointer ${
                                !u.enabled
                                  ? "bg-zinc-900 text-white dark:bg-white dark:text-black border-transparent"
                                  : "bg-zinc-100 dark:bg-zinc-800 border-zinc-200 dark:border-zinc-700 text-zinc-600 dark:text-zinc-300 hover:text-rose-600"
                              }`}
                              title={u.enabled ? "Suspend Account" : "Re-activate Account"}
                            >
                              {u.enabled ? <UserX className="w-3.5 h-3.5" /> : <UserCheck className="w-3.5 h-3.5" />}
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
        </div>
      </div>
    </PageContainer>
  );
}
