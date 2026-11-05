"use server";

import { 
  ListUsersCommand, 
  AdminDisableUserCommand, 
  AdminEnableUserCommand,
  AdminAddUserToGroupCommand,
  AdminRemoveUserFromGroupCommand,
  AdminListGroupsForUserCommand
} from "@aws-sdk/client-cognito-identity-provider";
import { cognitoClient, isAwsConfigured, COGNITO_CONFIG } from "../aws";
import { MOCK_USERS } from "../mock-data";
import { CognitoUserItem } from "../types";
import { revalidatePath } from "next/cache";

let inMemoryUsers = [...MOCK_USERS];

export async function getUsers(): Promise<{ users: CognitoUserItem[]; isMock: boolean }> {
  if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID) {
    return { users: inMemoryUsers, isMock: true };
  }

  try {
    const res = await cognitoClient.send(new ListUsersCommand({
      UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
      Limit: 50,
    }));

    if (!res.Users || res.Users.length === 0) {
      return { users: inMemoryUsers, isMock: true };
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
        // ignore group fetch error
      }

      return {
        username: u.Username || "",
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
    return { users: resolved, isMock: false };
  } catch (err) {
    console.warn("Cognito fetch failed, using mock users:", err);
    return { users: inMemoryUsers, isMock: true };
  }
}

export async function toggleUserStatus(username: string, enable: boolean) {
  if (isAwsConfigured && COGNITO_CONFIG.USER_POOL_ID) {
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

  inMemoryUsers = inMemoryUsers.map(u => u.username === username ? { ...u, enabled: enable } : u);
  revalidatePath("/users");
  return { success: true };
}

export async function toggleUserGroup(username: string, groupName: "Admins" | "Premium", add: boolean) {
  if (isAwsConfigured && COGNITO_CONFIG.USER_POOL_ID) {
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

  inMemoryUsers = inMemoryUsers.map(u => {
    if (u.username === username) {
      const has = u.groups.includes(groupName);
      if (add && !has) return { ...u, groups: [...u.groups, groupName] };
      if (!add && has) return { ...u, groups: u.groups.filter(g => g !== groupName) };
    }
    return u;
  });
  revalidatePath("/users");
  return { success: true };
}

