import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

export function middleware(request: NextRequest) {
  try {
    const { pathname } = request.nextUrl;

    // 1. Whitelist all public paths, static assets, and API routes
    if (
      pathname === "/" ||
      pathname.startsWith("/login") ||
      pathname.startsWith("/400") ||
      pathname.startsWith("/401") ||
      pathname.startsWith("/403") ||
      pathname.startsWith("/409") ||
      pathname.startsWith("/500") ||
      pathname.startsWith("/_next") ||
      pathname.startsWith("/api") ||
      pathname.includes(".")
    ) {
      // If user already has an active session and visits /login, redirect safely to /overview
      if (pathname === "/login") {
        const session = request.cookies.get("kitchenos_admin_session");
        if (session?.value) {
          const overviewUrl = request.nextUrl.clone();
          overviewUrl.pathname = "/overview";
          return NextResponse.redirect(overviewUrl);
        }
      }
      return NextResponse.next();
    }

    // 2. Protected console routes (/overview, /devices, /inventory, /users, /activity, /settings, /explorer)
    const session = request.cookies.get("kitchenos_admin_session");

    // If no session cookie, redirect safely to /login
    if (!session?.value) {
      const loginUrl = request.nextUrl.clone();
      loginUrl.pathname = "/login";
      return NextResponse.redirect(loginUrl);
    }

    return NextResponse.next();
  } catch (error) {
    // Fail-safe: Never crash with 500 MIDDLEWARE_INVOCATION_FAILED on Edge runtime
    console.error("Edge Middleware runtime caught error, falling through safely:", error);
    return NextResponse.next();
  }
}

export const config = {
  matcher: [
    /*
     * Match all request paths except for the ones starting with:
     * - _next/static (static files)
     * - _next/image (image optimization files)
     * - favicon.ico (favicon file)
     */
    "/((?!_next/static|_next/image|favicon.ico).*)",
  ],
};
