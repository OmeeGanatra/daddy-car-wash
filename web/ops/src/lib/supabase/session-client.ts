import { createClient as createSupabaseClient } from "@supabase/supabase-js";
import { readSession } from "@/lib/auth/session";

/**
 * A Supabase client carrying the signed-in admin's token.
 *
 * Runs under RLS as that admin, which is the point: a console bug cannot read
 * more than the person using it is allowed to. Privileged mutations go through
 * lib/supabase/admin.ts instead, deliberately and one call at a time.
 */
export async function createSessionClient() {
  const session = await readSession();

  return createSupabaseClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
    {
      // accessToken, not a raw Authorization header. The header is overwritten
      // by the client's own auth on every request, so setting it produces a
      // client that silently queries as anon — which reads as "this admin can
      // see nothing" rather than as a bug.
      accessToken: async () => session?.token ?? "",
      auth: { persistSession: false, autoRefreshToken: false },
      global: {
        // Next's App Router caches fetch by default, and a cached query in an
        // operations console is a wrong answer served confidently — including
        // caching one admin's result and handing it to another.
        fetch: (input, init) => fetch(input, { ...init, cache: "no-store" }),
      },
    },
  );
}

/** The same client, plus the session, for pages that need both. */
export async function requireSession() {
  const session = await readSession();
  if (!session) return null;
  return { session, supabase: await createSessionClient() };
}
