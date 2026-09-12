/** Shared HTTP plumbing for Edge Functions. */

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, idempotency-key",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

/** A JSON response with CORS applied. */
export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/**
 * An error response carrying a stable code.
 *
 * The message is for a developer reading logs. Anything a user reads is
 * resolved from the code at the UI edge, so a failure can be shown in Hindi.
 */
export function fail(code: string, message: string, status = 400): Response {
  return json({ error: { code, message } }, status);
}

/**
 * Structured log line.
 *
 * JSON so it is queryable, and always carrying the booking id, because the
 * question being asked of these logs is almost always "what happened to this
 * one booking".
 */
export function log(
  level: "info" | "warn" | "error",
  event: string,
  fields: Record<string, unknown> = {},
): void {
  console.log(JSON.stringify({ level, event, ts: new Date().toISOString(), ...fields }));
}

/** Reads a required environment variable, failing loudly if absent. */
export function requireEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value) {
    throw new Error(
      `${name} is not set. Edge Function secrets are configured with ` +
        `\`supabase secrets set ${name}=…\`.`,
    );
  }
  return value;
}
