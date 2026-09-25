/**
 * Who is calling, decided once per request, before anything reaches Postgres.
 *
 * PostgREST resolves row-level security from a JWT it can verify itself, and a
 * Firebase ID token is not that: it is signed by Google with keys that rotate
 * every few days, it carries no `role` claim, and PostgREST has no way to
 * check who issued it — which matters, because Google signs every Firebase
 * project's tokens with the same keys. So the token is verified here, fully,
 * and PostgREST is handed one of our own instead: the same claims plus `role`,
 * signed with a secret that exists only inside this process and the PostgREST
 * it started. This is D003's fallback — verify the Firebase token, mint one
 * Postgres trusts — done per request rather than as an exchange endpoint, so
 * the apps send their Firebase token exactly as they always have.
 */

import {
  createRemoteJWKSet,
  errors,
  type JWTPayload,
  jwtVerify,
  type JWTVerifyGetKey,
  SignJWT,
} from "jose";

/** What a request is allowed to be, once identified. */
export type Caller =
  | { kind: "anon" }
  | { kind: "service" }
  | { kind: "user"; claims: JWTPayload }
  | { kind: "rejected"; reason: "expired" | "invalid" }
  | { kind: "unavailable" };

export interface AuthConfig {
  /** The Firebase project whose tokens are accepted, and no other's. */
  projectId: string;
  /**
   * The opaque key the backend's own workers present to act as service_role.
   * Unset means nothing can.
   */
  serviceKey?: string;
  /** Google's signing keys. A parameter so tests can sign their own. */
  keys: JWTVerifyGetKey;
}

/**
 * Google's published keys for Firebase ID tokens, cached and refreshed.
 *
 * A token naming a key that is not in the cached set triggers a refetch, which
 * is how a rotation is picked up without a restart; the cooldown stops a
 * stream of forged key ids from turning into a stream of requests to Google.
 */
export function firebaseSigningKeys(): JWTVerifyGetKey {
  return createRemoteJWKSet(
    new URL(
      "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
    ),
    {
      cacheMaxAge: 10 * 60_000,
      cooldownDuration: 30_000,
      timeoutDuration: 5_000,
    },
  );
}

/** Seconds of clock difference forgiven between Google and this instance. */
const CLOCK_TOLERANCE_S = 10;

export async function identify(
  authorization: string | null,
  config: AuthConfig,
): Promise<Caller> {
  const token = bearer(authorization);
  if (!token) return { kind: "anon" };

  if (config.serviceKey && constantTimeEqual(token, config.serviceKey)) {
    return { kind: "service" };
  }

  // Not a JWT at all: the publishable key a signed-out app sends, or any other
  // opaque string. Being anonymous takes no proof, so this is anon rather than
  // an error. A wrong service key lands here too, and gets exactly what anyone
  // gets without signing in.
  if (token.split(".").length !== 3) return { kind: "anon" };

  let payload: JWTPayload;
  try {
    ({ payload } = await jwtVerify(token, config.keys, {
      // The issuer and audience are what stop a token from somebody else's
      // Firebase project: its signature is just as valid as ours.
      issuer: `https://securetoken.google.com/${config.projectId}`,
      audience: config.projectId,
      algorithms: ["RS256"],
      clockTolerance: CLOCK_TOLERANCE_S,
      requiredClaims: ["sub", "iat", "exp", "auth_time"],
    }));
  } catch (error) {
    if (error instanceof errors.JWTExpired) {
      return { kind: "rejected", reason: "expired" };
    }
    // Google unreachable is our failure, not the caller's. Answering 401 would
    // tell a signed-in phone its session is bad, and it would sign itself out.
    if (
      error instanceof errors.JWKSTimeout || error instanceof TypeError
    ) {
      return { kind: "unavailable" };
    }
    return { kind: "rejected", reason: "invalid" };
  }

  const now = Date.now() / 1000;
  const subject = payload.sub;
  if (
    typeof subject !== "string" || subject.length === 0 || subject.length > 128
  ) {
    return { kind: "rejected", reason: "invalid" };
  }
  if (
    typeof payload.auth_time !== "number" ||
    payload.auth_time > now + CLOCK_TOLERANCE_S
  ) {
    return { kind: "rejected", reason: "invalid" };
  }
  // Anonymous Firebase sign-in is off in the console, and refused here as
  // well: an anonymous user is nobody, and must not arrive as authenticated.
  const firebase = payload.firebase as
    | { sign_in_provider?: unknown }
    | undefined;
  if (firebase?.sign_in_provider === "anonymous") {
    return { kind: "rejected", reason: "invalid" };
  }

  return { kind: "user", claims: payload };
}

/**
 * The token PostgREST receives in place of the caller's, or null for anon.
 *
 * A user's claims pass through untouched — `auth.jwt()` in Postgres reads
 * exactly what Firebase issued, as it did behind Supabase — except `role`,
 * which is always set here. Whatever a Firebase custom claim says, a person
 * is `authenticated`; what they may do beyond that is `profiles.role`, which
 * lives in the database. The Firebase expiry is kept, so this token dies when
 * the one it replaced does.
 */
export function internalToken(
  caller: Caller,
  secret: Uint8Array,
): Promise<string> | null {
  switch (caller.kind) {
    case "user":
      return new SignJWT({ ...caller.claims, role: "authenticated" })
        .setProtectedHeader({ alg: "HS256", typ: "JWT" })
        .sign(secret);
    case "service":
      return new SignJWT({ role: "service_role" })
        .setProtectedHeader({ alg: "HS256", typ: "JWT" })
        .setIssuedAt()
        .setExpirationTime("60s")
        .sign(secret);
    default:
      return null;
  }
}

function bearer(header: string | null): string | null {
  if (!header) return null;
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  const token = match?.[1]?.trim();
  return token ? token : null;
}

/** Equal-length comparison that takes the same time wherever they differ. */
export function constantTimeEqual(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a);
  const right = new TextEncoder().encode(b);
  if (left.length !== right.length) return false;
  let difference = 0;
  for (let i = 0; i < left.length; i++) difference |= left[i] ^ right[i];
  return difference === 0;
}
