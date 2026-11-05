import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // Public paths
  if (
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
    return NextResponse.next();
  }

  const session = request.cookies.get("kitchenos_admin_session");

  // If no session cookie, redirect to /login
  if (!session?.value) {
    // Only enforce redirect if AWS is configured or user explicitly visited protected route
    // Allow users to see the login page
    return NextResponse.redirect(new URL("/login", request.url));
  }

  return NextResponse.next();
}

export const config = {
  matcher: [
    "/((?!api|_next/static|_next/image|favicon.ico|login).*)",
  ],
};
