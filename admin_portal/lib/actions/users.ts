"use server";

import { 
  ListUsersCommand, 
  AdminDisableUserCommand, 
  AdminEnableUserCommand,
  AdminAddUserToGroupCommand,
  AdminRemoveUserFromGroupCommand,
  AdminListGroupsForUserCommand,
  AdminDeleteUserCommand
} from "@aws-sdk/client-cognito-identity-provider";
import { cognitoClient, isAwsConfigured, COGNITO_CONFIG } from "../aws";
import { CognitoUserItem } from "../types";
import { revalidatePath } from "next/cache";

export async function getUsers(): Promise<{ users: CognitoUserItem[]; error?: string }> {
  if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID) {
    return { 
      users: [], 
      error: "Cognito User Pool not configured. Please add COGNITO_USER_POOL_ID to admin_portal/.env.local." 
    };
  }

  try {
    const res = await cognitoClient.send(new ListUsersCommand({
      UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
      Limit: 60,
    }));

    if (!res.Users) {
      return { users: [] };
    }

    const userPromises = res.Users.map(async (u) => {
      let groups: string[] = [];
      try {
        const gRes = await cognitoClient.send(new AdminListGroupsForUserCommand({
          UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
          Username: u.Username!,
        }));
        groups = (gRes.Groups || []).map(g => g.GroupName || "");
      } catch (e) {
        // Group query failed or empty
      }

      return {
        username: u.Username || "",
        name: u.Attributes?.find(a => a.Name === "name")?.Value || "",
        email: u.Attributes?.find(a => a.Name === "email")?.Value || "No Email",
        sub: u.Attributes?.find(a => a.Name === "sub")?.Value || "",
        status: u.UserStatus || "UNKNOWN",
        enabled: u.Enabled ?? true,
        createdAt: u.UserCreateDate ? u.UserCreateDate.toISOString() : undefined,
        groups,
        pairedDevicesCount: 0,
      } as CognitoUserItem;
    });

    const resolved = await Promise.all(userPromises);
    return { users: resolved };
  } catch (err: any) {
    console.error("Cognito users list error:", err);
    return { users: [], error: err.message || "Failed to list users from Cognito." };
  }
}

export type UserDirectoryMap = Record<string, { name: string; email: string; username: string }>;

export async function getUserDirectory(): Promise<UserDirectoryMap> {
  try {
    const { users } = await getUsers();
    const map: UserDirectoryMap = {};
    for (const u of users) {
      const info = {
        name: u.name || u.email?.split("@")[0] || u.username,
        email: u.email || "",
        username: u.username,
      };
      if (u.sub) map[u.sub] = info;
      if (u.username) map[u.username] = info;
    }
    return map;
  } catch (err) {
    console.error("getUserDirectory error:", err);
    return {};
  }
}

export async function toggleUserStatus(username: string, enable: boolean) {
  if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID) {
    return { success: false, error: "Cognito not configured." };
  }

  try {
    if (enable) {
      await cognitoClient.send(new AdminEnableUserCommand({
        UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
        Username: username,
      }));
    } else {
      await cognitoClient.send(new AdminDisableUserCommand({
        UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
        Username: username,
      }));
    }
    revalidatePath("/users");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function toggleUserGroup(username: string, groupName: "Admins" | "Premium", add: boolean) {
  if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID) {
    return { success: false, error: "Cognito not configured." };
  }

  try {
    if (add) {
      await cognitoClient.send(new AdminAddUserToGroupCommand({
        UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
        Username: username,
        GroupName: groupName,
      }));
    } else {
      await cognitoClient.send(new AdminRemoveUserFromGroupCommand({
        UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
        Username: username,
        GroupName: groupName,
      }));
    }
    revalidatePath("/users");
    return { success: true };
  } catch (err: any) {
    return { success: false, error: err.message };
  }
}

export async function deleteUser(username: string): Promise<{ success: boolean; error?: string }> {
  if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID) {
    return { success: false, error: "Cognito User Pool not configured." };
  }

  try {
    await cognitoClient.send(new AdminDeleteUserCommand({
      UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
      Username: username,
    }));
    revalidatePath("/users");
    return { success: true };
  } catch (err: any) {
    console.error("Failed to delete Cognito user:", err);
    return { success: false, error: err.message || "Failed to delete user." };
  }
}
