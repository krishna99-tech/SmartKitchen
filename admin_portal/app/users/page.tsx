"use client";

import { useState, useEffect } from "react";
import { Header } from "@/components/Header";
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
  Mail, 
  KeyRound,
  CheckCircle,
  AlertTriangle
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
    setTimeout(() => setNotice(null), 3000);
  }

  async function handleToggleGroup(username: string, group: "Admins" | "Premium", hasGroup: boolean) {
    setBusyUser(username);
    await toggleUserGroup(username, group, !hasGroup);
    await loadUsers();
    setBusyUser(null);
    setNotice(`${!hasGroup ? "Added" : "Removed"} ${group} group for ${username}`);
    setTimeout(() => setNotice(null), 3000);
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
    <div className="flex-1 flex flex-col">
      <Header
        title="AWS Cognito User Administration"
        subtitle="Manage user authentication, permissions, and group memberships (KitchenOS_Users Pool)"
      />

      <main className="p-8 space-y-6 flex-1">
        {notice && (
          <div className="p-4 rounded-xl bg-emerald-500/10 border border-emerald-500/20 text-emerald-400 text-xs flex items-center gap-2">
            <CheckCircle className="w-4 h-4" />
            <span>{notice}</span>
          </div>
        )}

        {/* Search */}
        <div className="relative w-full sm:w-96">
          <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search users by email, username, group..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-10 pr-4 py-2.5 rounded-xl bg-zinc-900 border border-zinc-800 text-xs text-white placeholder:text-zinc-500 focus:outline-none focus:border-emerald-500 transition"
          />
        </div>

        {/* User Table */}
        <div className="rounded-2xl bg-zinc-900/40 border border-zinc-800 overflow-hidden">
          <table className="w-full text-left text-xs">
            <thead className="bg-zinc-950/80 border-b border-zinc-800 text-zinc-400 font-medium">
              <tr>
                <th className="py-3.5 px-6">User / Email</th>
                <th className="py-3.5 px-6">Cognito Sub</th>
                <th className="py-3.5 px-6">Status</th>
                <th className="py-3.5 px-6">Groups</th>
                <th className="py-3.5 px-6">Registered On</th>
                <th className="py-3.5 px-6 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-800/80">
              {filteredUsers.map((u) => {
                const isAdmin = u.groups.includes("Admins");
                const isPremium = u.groups.includes("Premium");
                const isBusy = busyUser === u.username;

                return (
                  <tr key={u.username} className="hover:bg-zinc-900/60 transition">
                    <td className="py-4 px-6">
                      <div className="font-bold text-white text-sm flex items-center gap-2">
                        {u.username}
                        {!u.enabled && (
                          <span className="text-[10px] text-rose-400 font-normal px-1.5 py-0.5 rounded bg-rose-500/10 border border-rose-500/20">
                            Suspended
                          </span>
                        )}
                      </div>
                      <div className="text-[11px] text-zinc-400 font-mono flex items-center gap-1 mt-0.5">
                        <Mail className="w-3 h-3 text-zinc-500" />
                        {u.email}
                      </div>
                    </td>
                    <td className="py-4 px-6 font-mono text-zinc-400 text-[11px] truncate max-w-[160px]">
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
                          <span className="text-zinc-500 text-[11px]">Standard User</span>
                        )}
                      </div>
                    </td>
                    <td className="py-4 px-6 font-mono text-zinc-400 text-[11px]">
                      {formatDate(u.createdAt)}
                    </td>
                    <td className="py-4 px-6 text-right">
                      <div className="flex items-center justify-end gap-2">
                        {/* Toggle Admin */}
                        <button
                          onClick={() => handleToggleGroup(u.username, "Admins", isAdmin)}
                          disabled={isBusy}
                          className={`p-2 rounded-lg border text-xs transition ${
                            isAdmin
                              ? "bg-rose-500/10 border-rose-500/20 text-rose-400 hover:bg-rose-500/20"
                              : "bg-zinc-800 border-zinc-700 text-zinc-300 hover:bg-zinc-700"
                          }`}
                          title={isAdmin ? "Revoke Admin Rights" : "Grant Admin Rights"}
                        >
                          <ShieldCheck className="w-3.5 h-3.5" />
                        </button>

                        {/* Toggle Premium */}
                        <button
                          onClick={() => handleToggleGroup(u.username, "Premium", isPremium)}
                          disabled={isBusy}
                          className={`p-2 rounded-lg border text-xs transition ${
                            isPremium
                              ? "bg-amber-500/10 border-amber-500/20 text-amber-400 hover:bg-amber-500/20"
                              : "bg-zinc-800 border-zinc-700 text-zinc-300 hover:bg-zinc-700"
                          }`}
                          title={isPremium ? "Revoke Premium Subscription" : "Grant Premium Subscription"}
                        >
                          <Crown className="w-3.5 h-3.5" />
                        </button>

                        {/* Toggle Enable/Disable */}
                        <button
                          onClick={() => handleToggleStatus(u.username, u.enabled)}
                          disabled={isBusy}
                          className={`p-2 rounded-lg border text-xs transition ${
                            u.enabled
                              ? "bg-zinc-800 border-zinc-700 text-zinc-400 hover:text-rose-400 hover:bg-zinc-700"
                              : "bg-emerald-500/10 border-emerald-500/20 text-emerald-400 hover:bg-emerald-500/20"
                          }`}
                          title={u.enabled ? "Suspend Account" : "Activate Account"}
                        >
                          {u.enabled ? <UserX className="w-3.5 h-3.5" /> : <UserCheck className="w-3.5 h-3.5" />}
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </main>
    </div>
  );
}

