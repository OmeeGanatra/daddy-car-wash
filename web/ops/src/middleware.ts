import { NextResponse, type NextRequest } from "next/server";

/**
 * Keeps unauthenticated requests out of the console.
 *
 * A redirect here rather than a check inside each page: a page that guards
 * itself is a page somebody adds later without the guard, and the thing behind
 * these routes is every customer's address and every rupee that moved.
 *
 * The cookie's presence is all this checks. Its signature is checked by
 * Postgres on every query, which is the check that actually matters — a forged
 * cookie gets a console shell with no data in it.
 */
export function middleware(request: NextRequest) {
  const hasSession = request.cookies.has("dcw_ops_session");
  const isLogin = request.nextUrl.pathname === "/login";

  if (!hasSession && !isLogin) {
    const url = request.nextUrl.clone();
    url.pathname = "/login";
    return NextResponse.redirect(url);
  }
  if (hasSession && isLogin) {
    const url = request.nextUrl.clone();
    url.pathname = "/";
    return NextResponse.redirect(url);
  }
  return NextResponse.next();
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|.*\\.svg).*)"],
};
