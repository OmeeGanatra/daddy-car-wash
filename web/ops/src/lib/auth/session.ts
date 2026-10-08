import { createHmac } from "node:crypto";
import { cookies } from "next/headers";

/**
 * Who is signed into the console, and how the database is told.
 *
 * Production is Google Workspace SSO through Firebase: no admin password
 * exists to leak, and access is revoked by disabling the Google account.
 * Locally there is no Firebase project, so the console mints the same shaped
 * token against Supabase's well-known local development secret — exactly what
 * LocalDevAuthService does for the apps, and for the same reason. Without a
 * token every query returns nothing and every page renders an empty state,
 * which tells you nothing about whether the page works. See DECISIONS.md D043.
 */

// The one cookie name Firebase Hosting passes through to Cloud Run; it strips
// every other, which would sign every admin out on every request (D160).
const COOKIE = "__session";

/** Supabase's documented local secret. Used by no deployed environment. */
const LOCAL_JWT_SECRET =
  "super-secret-jwt-token-with-at-least-32-characters-long";

export type OpsSession = {
  /** The `sub` claim, which is the profile's firebase_uid. */
  uid: string;
  token: string;
};

function base64Url(value: Buffer | string): string {
  return Buffer.from(value)
    .toString("base64")
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");
}

/**
 * Builds an HS256 token shaped like the Firebase one Postgres will receive, so
 * `app.current_user_id()` resolves identically in both.
 */
export function mintDevToken(uid: string): string {
  // `??` is wrong here and cost an afternoon: an env var set but left blank is
  // an empty string, not undefined, so the fallback never fired and every
  // token was signed with "". Postgres then rejected them with "no suitable
  // key", which reads like a configuration problem somewhere else entirely.
  const secret = process.env.SUPABASE_JWT_SECRET || LOCAL_JWT_SECRET;

  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const payload = base64Url(
    JSON.stringify({
      sub: uid,
      role: "authenticated",
      iat: now,
      exp: now + 60 * 60 * 8,
    }),
  );
  const signature = base64Url(
    createHmac("sha256", secret).update(`${header}.${payload}`).digest(),
  );
  return `${header}.${payload}.${signature}`;
}

/** Whether dev sign-in is permitted. Never in production. */
export function devSignInAllowed(): boolean {
  return process.env.NEXT_PUBLIC_DCW_FLAVOR === "dev";
}

export async function readSession(): Promise<OpsSession | null> {
  const token = (await cookies()).get(COOKIE)?.value;
  if (!token) return null;

  const [, payload] = token.split(".");
  if (!payload) return null;

  try {
    const claims = JSON.parse(
      Buffer.from(payload, "base64url").toString("utf8"),
    ) as { sub?: string; exp?: number };
    // An expired token is no session. Left unchecked, every page would render
    // its empty state and look like a permissions bug.
    if (!claims.sub) return null;
    if (claims.exp && claims.exp * 1000 < Date.now()) return null;
    return { uid: claims.sub, token };
  } catch {
    return null;
  }
}

export async function writeSession(
  token: string,
  maxAgeSeconds = 60 * 60 * 8,
): Promise<void> {
  (await cookies()).set(COOKIE, token, {
    httpOnly: true,
    sameSite: "lax",
    // Not readable by script, and not sent on cross-site requests. The console
    // is an internal tool with real power over money; the cookie defaults are
    // not good enough for it.
    secure: process.env.NODE_ENV === "production",
    path: "/",
    // A Firebase token lasts an hour; the cookie lasts as long as it does, so
    // an expired session is a missing cookie and the middleware sends the
    // browser to sign in, instead of every page rendering empty.
    maxAge: maxAgeSeconds,
  });
}

export async function clearSession(): Promise<void> {
  (await cookies()).delete(COOKIE);
}
