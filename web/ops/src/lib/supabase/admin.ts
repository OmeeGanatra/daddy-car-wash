import { createClient } from "@supabase/supabase-js";

/// A Supabase client holding the service_role key.
///
/// This key bypasses RLS entirely. It exists only for mutations the ops
/// console is genuinely entitled to make, and it must never reach the browser
/// — which is why this module reads a non-NEXT_PUBLIC variable and throws at
/// import time if something tries to load it client-side.
///
/// service_role still cannot UPDATE or DELETE the append-only tables: that is
/// enforced by GRANT, not by RLS. See DECISIONS.md and the grants migration.
export function createAdminClient() {
  if (typeof window !== "undefined") {
    throw new Error(
      "createAdminClient was imported into client code. The service_role key " +
        "must never reach a browser bundle.",
    );
  }

  const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!key) {
    throw new Error("SUPABASE_SERVICE_ROLE_KEY is not set.");
  }

  return createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
