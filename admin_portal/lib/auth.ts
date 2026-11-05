"use server";

import { 
  InitiateAuthCommand,
  AdminInitiateAuthCommand, 
  AdminListGroupsForUserCommand 
} from "@aws-sdk/client-cognito-identity-provider";
import { cognitoClient, COGNITO_CONFIG, isAwsConfigured } from "./aws";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";

const COOKIE_NAME = "kitchenos_admin_session";

export interface AdminSession {
  username: string;
  email: string;
  isAdmin: boolean;
  accessToken?: string;
  idToken?: string;
}

export async function loginAdmin(prevState: any, formData: FormData) {
  const email = formData.get("email") as string;
  const password = formData.get("password") as string;

  if (!email || !password) {
    return { error: "Please enter both email and password." };
  }

  // Live Cognito Authentication
  if (isAwsConfigured && COGNITO_CONFIG.USER_POOL_ID && COGNITO_CONFIG.CLIENT_ID) {
    try {
      let authRes;

      // Try USER_PASSWORD_AUTH (configured on KitchenUserPoolClient)
      try {
        const authCmd = new InitiateAuthCommand({
          ClientId: COGNITO_CONFIG.CLIENT_ID,
          AuthFlow: "USER_PASSWORD_AUTH",
          AuthParameters: {
            USERNAME: email,
            PASSWORD: password,
          },
        });
        authRes = await cognitoClient.send(authCmd);
      } catch (clientAuthErr: any) {
        console.warn("USER_PASSWORD_AUTH failed, trying ADMIN_USER_PASSWORD_AUTH:", clientAuthErr.message);
        const adminCmd = new AdminInitiateAuthCommand({
          UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
          ClientId: COGNITO_CONFIG.CLIENT_ID,
          AuthFlow: "ADMIN_USER_PASSWORD_AUTH",
          AuthParameters: {
            USERNAME: email,
            PASSWORD: password,
          },
        });
        authRes = await cognitoClient.send(adminCmd);
      }

      if (!authRes.AuthenticationResult?.IdToken) {
        return { error: "Authentication failed. No ID token returned from Cognito." };
      }

      // Check Cognito User Groups
      const groupCmd = new AdminListGroupsForUserCommand({
        UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
        Username: email,
      });

      const groupRes = await cognitoClient.send(groupCmd);
      const groups = (groupRes.Groups || []).map((g) => g.GroupName);

      if (!groups.includes("Admins")) {
        return { error: "Access Denied: Your account is verified, but does not belong to the 'Admins' group in Cognito." };
      }

      const session: AdminSession = {
        username: email,
        email,
        isAdmin: true,
        accessToken: authRes.AuthenticationResult.AccessToken,
        idToken: authRes.AuthenticationResult.IdToken,
      };

      const cookieStore = await cookies();
      cookieStore.set(COOKIE_NAME, JSON.stringify(session), {
        httpOnly: true,
        secure: process.env.NODE_ENV === "production",
        sameSite: "lax",
        path: "/",
        maxAge: 60 * 60 * 24, // 24 hours
      });
    } catch (err: any) {
      console.error("Cognito login error:", err);
      return { error: err.message || "Failed to authenticate with AWS Cognito." };
    }
  } else {
    // If AWS credentials are not yet saved into .env.local, prompt for setup
    return { 
      error: "AWS is not configured yet. Please configure your AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, and COGNITO_USER_POOL_ID in admin_portal/.env.local." 
    };
  }

  redirect("/overview");
}

export async function logoutAdmin() {
  const cookieStore = await cookies();
  cookieStore.delete(COOKIE_NAME);
  redirect("/login");
}

export async function getAdminSession(): Promise<AdminSession | null> {
  const cookieStore = await cookies();
  const c = cookieStore.get(COOKIE_NAME);
  if (!c?.value) return null;

  try {
    return JSON.parse(c.value) as AdminSession;
  } catch {
    return null;
  }
}

