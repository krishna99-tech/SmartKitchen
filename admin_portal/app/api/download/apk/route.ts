import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

const REPO_OWNER = process.env.GITHUB_REPO_OWNER || "krishna99-tech";
const REPO_NAME = process.env.GITHUB_REPO_NAME || "SmartKitchen";

export async function GET() {
  const token =
    process.env.GH_TOKEN ||
    process.env.GH_PAT ||
    process.env.RELEASE_TOKEN ||
    process.env.GITHUB_ACCESS_TOKEN ||
    process.env.GITHUB_TOKEN;

  if (!token) {
    return NextResponse.json(
      {
        error: "Release access token is not configured in server environment.",
        hint: "Add GH_TOKEN or GH_PAT (Personal Access Token with 'repo' scope) to your environment variables.",
      },
      { status: 500 }
    );
  }

  try {
    // 1. Fetch latest release from GitHub API
    const releaseRes = await fetch(
      `https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases/latest`,
      {
        headers: {
          Authorization: `Bearer ${token}`,
          Accept: "application/vnd.github+json",
          "User-Agent": "KitchenOS-AdminPortal",
        },
        cache: "no-store",
      }
    );

    if (!releaseRes.ok) {
      const errText = await releaseRes.text();
      return NextResponse.json(
        {
          error: `GitHub API error (${releaseRes.status}): ${errText}`,
        },
        { status: releaseRes.status }
      );
    }

    const release = await releaseRes.json();
    const apkAsset = (release.assets || []).find(
      (a: any) =>
        a.name.toLowerCase().endsWith(".apk") ||
        a.content_type === "application/vnd.android.package-archive"
    );

    if (!apkAsset) {
      return NextResponse.json(
        {
          error: `No .apk asset found in latest GitHub release (${release.tag_name || "unknown"}).`,
        },
        { status: 404 }
      );
    }

    // 2. Request the asset download URL with application/octet-stream
    // GitHub API will issue a 302 redirect to a secure, signed Amazon S3 download link
    const assetRes = await fetch(apkAsset.url, {
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: "application/octet-stream",
        "User-Agent": "KitchenOS-AdminPortal",
      },
      redirect: "manual",
      cache: "no-store",
    });

    const redirectUrl = assetRes.headers.get("location");

    if (redirectUrl) {
      // Redirect the client's browser directly to GitHub's high-speed CDN / S3 download link
      return NextResponse.redirect(redirectUrl, { status: 302 });
    }

    // If fetch followed the redirect automatically
    if (assetRes.url && assetRes.url !== apkAsset.url) {
      return NextResponse.redirect(assetRes.url, { status: 302 });
    }

    // Fallback: Stream directly if redirect was not provided in headers
    if (assetRes.ok && assetRes.body) {
      return new Response(assetRes.body, {
        headers: {
          "Content-Type": "application/vnd.android.package-archive",
          "Content-Disposition": `attachment; filename="${apkAsset.name || "KitchenOS.apk"}"`,
          "Content-Length": apkAsset.size ? String(apkAsset.size) : "",
        },
      });
    }

    return NextResponse.json(
      { error: "Failed to resolve download redirect from GitHub API." },
      { status: 502 }
    );
  } catch (err: any) {
    console.error("APK download proxy error:", err);
    return NextResponse.json(
      { error: err.message || "Internal server error streaming APK." },
      { status: 500 }
    );
  }
}

