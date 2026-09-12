import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";

/// A Supabase client bound to the signed-in admin's session.
///
/// Runs under RLS, so it can only reach what that admin is allowed to reach.
/// Use this for everything that is not a deliberate privileged mutation.
export async function createClient() {
  const cookieStore = await cookies();

  return createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll();
        },
        setAll(toSet) {
          try {
            for (const { name, value, options } of toSet) {
              cookieStore.set(name, value, options);
            }
          } catch {
            // Called from a Server Component, where cookies are read-only.
            // Middleware refreshes the session instead, so this is safe to
            // swallow rather than surface.
          }
        },
      },
    },
  );
}
