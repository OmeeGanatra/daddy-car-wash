import { createClient } from "jsr:@supabase/supabase-js@2";
import { json, log, requireEnv } from "./http.ts";

/**
 * Rate limiting, backed by Postgres.
 *
 * Not an in-process counter: Deno isolates do not share memory, so a counter
 * here limits one instance while the platform runs twenty of them, and resets
 * on every cold start. A limit that can be cleared by waiting for a deploy is
 * not a limit.
 */

export interface RateLimitRule {
  /** Which endpoint. Keeps one function's budget out of another's. */
  bucket: string;
  /** Requests allowed per subject per window. */
  perUser: number;
  perIp: number;
  windowSeconds?: number;
}

export interface RateLimitVerdict {
  allowed: boolean;
  retryAfterSeconds: number;
  /** Which key ran out, for the log. Never told to the caller. */
  exhausted?: "user" | "ip";
}

/**
 * The caller's IP, as the platform reports it.
 *
 * x-forwarded-for is a list and the client-supplied end of it is forgeable;
 * the leftmost entry is the one the edge saw, which is the only one worth
 * keying on.
 */
export function callerIp(req: Request): string {
  const forwarded = req.headers.get("x-forwarded-for");
  if (forwarded) return forwarded.split(",")[0].trim();
  return req.headers.get("cf-connecting-ip") ?? "unknown";
}

/**
 * The `sub` claim, without verifying the signature.
 *
 * Deliberately unverified: this is only a bucketing key, and Postgres verifies
 * the token properly on every query the request goes on to make. A forged
 * `sub` buys a separate rate-limit bucket and nothing else — and the IP limit
 * still applies, which is why both exist.
 */
export function callerSubject(req: Request): string {
  const header = req.headers.get("Authorization");
  if (!header?.startsWith("Bearer ")) return "anonymous";
  try {
    const payload = header.slice(7).split(".")[1];
    if (!payload) return "anonymous";
    const claims = JSON.parse(atob(payload.replace(/-/g, "+").replace(/_/g, "/")));
    return typeof claims.sub === "string" ? claims.sub : "anonymous";
  } catch {
    return "anonymous";
  }
}

export async function checkRateLimit(
  req: Request,
  rule: RateLimitRule,
): Promise<RateLimitVerdict> {
  const supabase = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
  );
  const window = `${rule.windowSeconds ?? 60} seconds`;

  const check = async (subject: string, limit: number) => {
    const { data, error } = await supabase.rpc("check_rate_limit", {
      p_bucket: rule.bucket,
      p_subject: subject,
      p_limit: limit,
      p_window: window,
    });
    if (error) {
      // Fail open, loudly. A rate limiter that cannot reach its store would
      // otherwise take the whole endpoint down with it, and an outage is a
      // worse outcome than a burst.
      log("error", "rate_limit_unavailable", { message: error.message });
      return { allowed: true, retry_after_seconds: 0 };
    }
    return data as { allowed: boolean; retry_after_seconds: number };
  };

  // Both keys are always recorded, even when the first one already refused —
  // otherwise an attacker who exhausts their user budget gets a free pass on
  // the IP budget for the rest of the window.
  const [user, ip] = await Promise.all([
    check(`user:${callerSubject(req)}`, rule.perUser),
    check(`ip:${callerIp(req)}`, rule.perIp),
  ]);

  if (user.allowed && ip.allowed) {
    return { allowed: true, retryAfterSeconds: 0 };
  }
  return {
    allowed: false,
    retryAfterSeconds: Math.max(
      user.allowed ? 0 : user.retry_after_seconds,
      ip.allowed ? 0 : ip.retry_after_seconds,
    ),
    exhausted: user.allowed ? "ip" : "user",
  };
}

/** The 429 a refused caller gets. */
export function tooManyRequests(verdict: RateLimitVerdict): Response {
  const response = json(
    {
      error: {
        code: "rate_limited",
        message: "Too many requests. Try again shortly.",
      },
    },
    429,
  );
  // Which limit was hit is deliberately not said. It tells an attacker
  // whether to rotate accounts or addresses.
  response.headers.set("Retry-After", String(verdict.retryAfterSeconds));
  return response;
}
