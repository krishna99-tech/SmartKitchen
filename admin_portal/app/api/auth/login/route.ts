import { NextResponse } from "next/server";
import { 
  InitiateAuthCommand,
  AdminInitiateAuthCommand, 
  AdminListGroupsForUserCommand 
} from "@aws-sdk/client-cognito-identity-provider";
import { cognitoClient, COGNITO_CONFIG, isAwsConfigured } from "@/lib/aws";
import { cookies } from "next/headers";

const COOKIE_NAME = "kitchenos_admin_session";

export async function POST(request: Request) {
  try {
    const { email, password } = await request.json();

    if (!email || !password) {
      return NextResponse.json(
        { error: "Please enter both email and password." },
        { status: 400 }
      );
    }

    if (!isAwsConfigured || !COGNITO_CONFIG.USER_POOL_ID || !COGNITO_CONFIG.CLIENT_ID) {
      return NextResponse.json(
        { error: "AWS credentials not configured. Please check admin_portal/.env.local." },
        { status: 500 }
      );
    }

    let authRes;

    // 1. Try USER_PASSWORD_AUTH (configured on KitchenUserPoolClient)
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
      return NextResponse.json(
        { error: "Authentication failed. No ID token returned from Cognito." },
        { status: 401 }
      );
    }

    // 2. Verify user belongs to the "Admins" group
    const groupCmd = new AdminListGroupsForUserCommand({
      UserPoolId: COGNITO_CONFIG.USER_POOL_ID,
      Username: email,
    });

    const groupRes = await cognitoClient.send(groupCmd);
    const groups = (groupRes.Groups || []).map((g) => g.GroupName);

    if (!groups.includes("Admins")) {
      return NextResponse.json(
        { error: "Access Denied: Your account is verified, but does not have the 'Admins' group assigned in Cognito." },
        { status: 403 }
      );
    }

    // 3. Set HTTP-only session cookie
    const sessionData = {
      username: email,
      email,
      isAdmin: true,
      accessToken: authRes.AuthenticationResult.AccessToken,
      idToken: authRes.AuthenticationResult.IdToken,
    };

    const cookieStore = await cookies();
    cookieStore.set(COOKIE_NAME, JSON.stringify(sessionData), {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      path: "/",
      maxAge: 60 * 60 * 24, // 24 hours
    });

    return NextResponse.json({ success: true, redirect: "/" });
  } catch (err: any) {
    console.error("Cognito login API error:", err);
    return NextResponse.json(
      { error: err.message || "Cognito authentication error" },
      { status: 401 }
    );
  }
}

