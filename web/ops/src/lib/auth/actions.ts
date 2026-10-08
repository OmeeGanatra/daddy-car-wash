"use server";

import { createClient as createSupabaseClient } from "@supabase/supabase-js";
import { clearSession, writeSession } from "@/lib/auth/session";

type Outcome = { ok: true } | { ok: false; message: string };

/** The claims the console checks before keeping a token at all. */
function claimsOf(token: string): { sub?: string; exp?: number; aud?: string } {
  try {
    return JSON.parse(Buffer.from(token.split(".")[1] ?? "", "base64url").toString());
  } catch {
    return {};
  }
}

/**
 * Starts a console session from a Firebase ID token.
 *
 * The API verifies the token's signature on every request, so the cookie is
 * worthless to anyone who forges it. What is checked here is that the token is
 * this project's and current, and that its profile is an admin's — so a
 * customer who signs in is turned away at the door instead of shown a console
 * of empty pages (D158).
 */
export async function startSession(token: string): Promise<Outcome> {
  const claims = claimsOf(token);
  const now = Math.floor(Date.now() / 1000);
  if (
    claims.aud !== process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID ||
    !claims.sub ||
    !claims.exp ||
    claims.exp <= now
  ) {
    return { ok: false, message: "That sign-in could not be used. Try again." };
  }

  const db = createSupabaseClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
    {
      accessToken: async () => token,
      auth: { persistSession: false, autoRefreshToken: false },
    },
  );
  // By the token's own subject: an admin may read every profile, so "the first
  // one I can see" is somebody else's as often as not.
  const { data, error } = await db
    .from("profiles")
    .select("role")
    .eq("firebase_uid", claims.sub)
    .limit(1);
  if (error) {
    return { ok: false, message: "The server could not be reached. Try again." };
  }
  if (data?.[0]?.role !== "admin") {
    return { ok: false, message: "This account is not an admin." };
  }

  await writeSession(token, claims.exp - now);
  return { ok: true };
}

/** Swaps in the fresh token Firebase issues every hour while a tab is open. */
export async function refreshSession(token: string): Promise<void> {
  const claims = claimsOf(token);
  const now = Math.floor(Date.now() / 1000);
  if (claims.aud !== process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID || !claims.exp || claims.exp <= now) {
    return;
  }
  await writeSession(token, claims.exp - now);
}

export async function endSession(): Promise<void> {
  await clearSession();
}
