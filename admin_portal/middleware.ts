import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // 1. Public paths: Root Landing Page (/), Login (/login), error pages, static assets, and APIs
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
    // If user already has an active session and visits /login, redirect to /overview
    if (pathname === "/login") {
      const session = request.cookies.get("kitchenos_admin_session");
      if (session?.value) {
        return NextResponse.redirect(new URL("/overview", request.url));
      }
    }
    return NextResponse.next();
  }

  const session = request.cookies.get("kitchenos_admin_session");

  // 2. Protected admin console routes (/overview, /devices, /inventory, /users, /activity, /settings, /explorer):
  // If no session cookie, redirect to /login
  if (!session?.value) {
    return NextResponse.redirect(new URL("/login", request.url));
  }

  return NextResponse.next();
}

export const config = {
  matcher: [
    "/((?!api|_next/static|_next/image|favicon.ico).*)",
  ],
};
