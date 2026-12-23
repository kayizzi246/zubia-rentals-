import { NextResponse, type NextRequest } from "next/server";

/*
  Two jobs, because Next allows exactly one proxy file.

  1. /admin - send signed-out visitors to the login page.
  2. /api/v1 - CORS, so the Flutter app can call the API from a browser.

  This is a fast first filter ONLY. It checks that a session cookie is
  present, not that it is valid, because middleware runs on every request and
  should not hit the database. The real check is requireAdmin() in
  lib/auth.ts, which every admin page and Server Action calls.

  That split matters more than it used to: without Supabase's Row Level
  Security, requireAdmin() is the only thing protecting the data.
*/

/* ---------------------------------------------------------------- *
 * CORS for /api/v1                                                   *
 * ---------------------------------------------------------------- */

/*
  Why this is needed at all: `flutter run -d web-server` serves the app
  from http://127.0.0.1:8080 while the API is on :3000. A different port
  is a different origin, so without these headers the browser blocks every
  response - and reports it as a network failure, which looks exactly like
  the server being down.

  Native builds (Android, iOS) never hit this: CORS is a browser rule.

  Two different answers, and the difference is credentials.

  This used to return nothing at all in production, on the reasoning
  that a stranger's website must never call this API using a visitor's
  session. The reasoning was right; the conclusion was too broad, and
  it broke the thing the API exists for. FlutterFlow's Test Mode runs
  the app in a browser, so every request to the deployed API is
  cross-origin, and a browser reports a blocked response as a network
  failure - which surfaced in the app as "Can't reach Zubia. Check
  your connection." on a server that was answering perfectly.

  It also hid itself well: /api/v1/meta appeared to work, because
  Vercel serves prerendered responses with its own
  Access-Control-Allow-Origin: *. Only the live, uncached endpoints
  were blocked, so the app half-worked.

  What makes opening this up safe is that the wildcard and credentials
  are mutually exclusive, by the standard. A browser refuses to send
  cookies to a response marked "*", and refuses the response entirely
  if it carries both. So:

    - Any origin gets "*", with NO Allow-Credentials. Cookies are never
      attached, which matters because getApiUser() falls back to the
      session cookie when there is no Bearer token - under a wildcard
      that fallback simply cannot be reached from another site.
      Anything authenticated therefore needs the Bearer token the app
      holds, which a stranger's page does not have.

    - localhost keeps the old echoed origin WITH credentials, so
      cookie-based work against a dev server still behaves. Dev only.

  Nothing here is a substitute for the checks in the route handlers.
  CORS protects a visitor's browser from another site; it has never
  protected an endpoint from curl, and these endpoints are public
  reads plus rate-limited writes either way.
*/
const LOCAL_ORIGIN = /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

function allowedOrigin(request: NextRequest): string | null {
  const origin = request.headers.get("origin");

  // A request with no Origin is not a browser request, and needs none
  // of this: a native Android or iOS build never sends one.
  if (!origin) return null;

  // Dev only, and the only case that gets credentials.
  if (process.env.NODE_ENV !== "production" && LOCAL_ORIGIN.test(origin)) {
    return origin;
  }

  return "*";
}

function applyCors(headers: Headers, origin: string) {
  headers.set("Access-Control-Allow-Origin", origin);
  // Without Vary, a cache can hand one origin's response to another.
  headers.set("Vary", "Origin");
  headers.set("Access-Control-Allow-Methods", "GET,POST,DELETE,OPTIONS");
  headers.set("Access-Control-Allow-Headers", "Content-Type,Authorization");

  /*
    Credentials only for the echoed local origin, never with "*".

    This is the load-bearing line. A browser rejects a response that
    carries both, and - more to the point - will not attach cookies to
    a wildcard request at all. That is what stops another site reaching
    the session-cookie fallback in getApiUser().
  */
  if (origin !== "*") {
    headers.set("Access-Control-Allow-Credentials", "true");
  }
}

function corsProxy(request: NextRequest) {
  const origin = allowedOrigin(request);
  if (!origin) return NextResponse.next();

  /*
    The preflight. A plain GET never preflights, but sending Authorization
    or Content-Type: application/json does - so signing in and sending an
    enquiry both depend on this branch.
  */
  if (request.method === "OPTIONS") {
    const headers = new Headers({ "Access-Control-Max-Age": "86400" });
    applyCors(headers, origin);
    return new NextResponse(null, { status: 204, headers });
  }

  const response = NextResponse.next();
  applyCors(response.headers, origin);
  return response;
}

/* ---------------------------------------------------------------- *
 * Admin auth                                                        *
 * ---------------------------------------------------------------- */

const SESSION_COOKIE = "zubia_session";

export async function proxy(request: NextRequest) {
  const path = request.nextUrl.pathname;

  if (path.startsWith("/api/v1")) return corsProxy(request);

  // Pages someone must be able to reach while signed out.
  const isPublicAdminPage =
    path === "/admin/login" ||
    path === "/admin/setup" ||
    path === "/admin/accept-invite";
  if (isPublicAdminPage) return NextResponse.next();

  const hasSession = Boolean(request.cookies.get(SESSION_COOKIE)?.value);
  if (!hasSession) {
    const login = request.nextUrl.clone();
    login.pathname = "/admin/login";
    login.search = "";
    return NextResponse.redirect(login);
  }

  return NextResponse.next();
}

export const config = {
  // The public API and the admin area. Never the website's own pages:
  // they are same-origin and need neither branch.
  matcher: ["/admin/:path*", "/api/v1/:path*"],
};
