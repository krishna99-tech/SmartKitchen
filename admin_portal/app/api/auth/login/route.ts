import { NextResponse } from "next/server";
import { 
  InitiateAuthCommand,
  AdminInitiateAuthCommand, 
  AdminListGroupsForUserCommand,
  AdminGetUserCommand,
  AdminAddUserToGroupCommand
} from "@aws-sdk/client-cognito-identity-provider";
import { cognitoClient, COGNITO_CONFIG, isAwsConfigured } from "@/lib/aws";
import { cookies } from "next/headers";

const COOKIE_NAME = "kitchenos_admin_session";

async function verifyTurnstileToken(token: string, clientIp?: string): Promise<{ success: boolean; error?: string }> {
  const secretKey = process.env.TURNSTILE_SECRET_KEY?.trim();
  // If secret key is not configured in local environment, allow pass-through
  if (!secretKey) {
    return { success: true };
  }

  try {
    const formData = new URLSearchParams();
    formData.append("secret", secretKey);
    formData.append("response", token);
    if (clientIp) {
      formData.append("remoteip", clientIp);
    }

    const res = await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify", {
      method: "POST",
      body: formData,
    });

    const data = await res.json();
    if (!data.success) {
      return { 
        success: false, 
        error: "Bot challenge verification failed. Please refresh and try again." 
      };
    }

    return { success: true };
  } catch (err: any) {
    console.error("Cloudflare Turnstile verification error:", err);
    return { success: false, error: "Security challenge verification timed out." };
  }
}

function parseJwtClaims(token: string): Record<string, any> {
  try {
    const parts = token.split(".");
    if (parts.length !== 3) return {};
    const base64Url = parts[1];
    const base64 = base64Url.replace(/-/g, "+").replace(/_/g, "/");
    const jsonPayload = Buffer.from(base64, "base64").toString("utf-8");
    return JSON.parse(jsonPayload);
  } catch {
    return {};
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = (body.email || "").trim();
    const password = (body.password || "").trim();
    const turnstileToken = (body.turnstileToken || "").trim();

    if (!email || !password) {
      return NextResponse.json(
        { error: "Please enter both your email address and password." },
        { status: 400 }
      );
    }

    // Verify Cloudflare Turnstile token if secret key is configured
    if (process.env.TURNSTILE_SECRET_KEY?.trim()) {
      if (!turnstileToken) {
        return NextResponse.json(
          { error: "Please complete the security verification challenge before signing in." },
          { status: 400 }
        );
      }
      const clientIp = request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || undefined;
      const turnstileCheck = await verifyTurnstileToken(turnstileToken, clientIp);
      if (!turnstileCheck.success) {
        return NextResponse.json(
          { error: turnstileCheck.error || "Security verification failed. Please try again." },
          { status: 403 }
        );
      }
    }

    if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID || !COGNITO_CONFIG.CLIENT_ID) {
      return NextResponse.json(
        { error: "AWS credentials not configured. Please check admin_portal/.env.local." },
        { status: 500 }
      );
    }

    let authRes;

    // 1. Authenticate with Cognito (USER_PASSWORD_AUTH configured on Client)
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
      // If client auth fails with NotAuthorizedException, return incorrect password message immediately
      if (clientAuthErr.name === "NotAuthorizedException") {
        return NextResponse.json(
          { error: "Incorrect email or password. Please verify your credentials." },
          { status: 401 }
        );
      }
      if (clientAuthErr.name === "UserNotFoundException") {
        return NextResponse.json(
          { error: "No Cognito user found with this email address." },
          { status: 404 }
        );
      }
      if (clientAuthErr.name === "UserNotConfirmedException") {
        return NextResponse.json(
          { error: "This user account is not yet confirmed. Please verify your email via the Flutter app." },
          { status: 403 }
        );
      }

      console.warn("USER_PASSWORD_AUTH failed, attempting ADMIN_USER_PASSWORD_AUTH fallback:", clientAuthErr.message);
      try {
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
      } catch (adminErr: any) {
        return NextResponse.json(
          { error: adminErr.message || "Cognito authentication failed." },
          { status: 401 }
        );
      }
    }

    const idToken = authRes?.AuthenticationResult?.IdToken;
    const accessToken = authRes?.AuthenticationResult?.AccessToken;

    if (!idToken) {
      return NextResponse.json(
        { error: "Authentication succeeded but no ID token was returned by Cognito." },
        { status: 401 }
      );
    }

    // 2. Extract groups from IdToken claims
    const claims = parseJwtClaims(idToken);
    let groups: string[] = claims["cognito:groups"] || [];

    // Fallback: If groups are not in token, query Cognito using the user's internal UUID
    if (groups.length === 0) {
      try {
        const cognitoUsername = claims["cognito:username"] || claims["sub"];
        if (cognitoUsername) {
          const groupCmd = new AdminListGroupsForUserCommand({
            UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
            Username: cognitoUsername,
          });
          const groupRes = await cognitoClient.send(groupCmd);
          groups = (groupRes.Groups || []).map((g) => g.GroupName || "");
        }
      } catch (gErr) {
        console.warn("Could not query groups by UUID:", gErr);
      }
    }

    // Verify Admins membership
    const isAdmin = groups.includes("Admins");
    if (!isAdmin) {
      return NextResponse.json(
        { 
          error: `Access Denied: Your account (${email}) is not assigned to the 'Admins' group in Cognito. Contact system owner to grant access.` 
        },
        { status: 403 }
      );
    }

    // 3. Set secure HTTP-only session cookie
    const sessionData = {
      username: claims["cognito:username"] || email,
      email: claims["email"] || email,
      sub: claims["sub"],
      isAdmin: true,
      accessToken,
      idToken,
    };

    const cookieStore = await cookies();
    cookieStore.set(COOKIE_NAME, JSON.stringify(sessionData), {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      path: "/",
      maxAge: 60 * 60 * 24, // 24 hours
    });

    return NextResponse.json({ success: true, redirect: "/overview" });
  } catch (err: any) {
    console.error("Unhandled login API error:", err);
    return NextResponse.json(
      { error: err.message || "An unexpected error occurred during login." },
      { status: 500 }
    );
  }
}
