import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

const COOKIE_NAME = "kitchenos_admin_session";

// Protected console routes that require an authenticated admin session
const PROTECTED_PREFIXES = [
  "/overview",
  "/devices",
  "/workflow",
  "/qr",
  "/inventory",
  "/users",
  "/activity",
  "/explorer",
  "/settings",
];

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;
  const sessionCookie = request.cookies.get(COOKIE_NAME)?.value;

  let isValidSession = false;
  if (sessionCookie) {
    try {
      const parsed = JSON.parse(sessionCookie);
      if (parsed && (parsed.isAdmin === true || parsed.idToken)) {
        isValidSession = true;
      }
    } catch {
      isValidSession = false;
    }
  }

  // 1. Check if the requested route is a protected admin console route
  const isProtected = PROTECTED_PREFIXES.some(
    (prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`)
  );

  if (isProtected && !isValidSession) {
    // Redirect directly at the HTTP layer with ZERO client flicker or layout flash
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("redirect", pathname);
    return NextResponse.redirect(loginUrl);
  }

  // 2. If the user is already authenticated and visits /login, send them straight to /overview
  if (pathname === "/login" && isValidSession) {
    return NextResponse.redirect(new URL("/overview", request.url));
  }

  return NextResponse.next();
}

export const config = {
  matcher: [
    /*
     * Match all request paths except:
     * - api routes
     * - _next/static (static chunks)
     * - _next/image (image optimization files)
     * - favicon.ico, images, and public static assets
     */
    "/((?!api|_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)",
  ],
};

