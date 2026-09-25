import { assertEquals, assertExists } from "@std/assert";
import {
  createLocalJWKSet,
  exportJWK,
  generateKeyPair,
  type JWTPayload,
  jwtVerify,
  SignJWT,
} from "jose";
import { type AuthConfig, identify, internalToken } from "./auth.ts";

const PROJECT = "dcwash-test";

// Stands in for Google: a key pair whose public half is the only key in the
// set the gateway trusts, exactly as Google's published set is in production.
const google = await generateKeyPair("RS256", { extractable: true });
const googleJwk = {
  ...(await exportJWK(google.publicKey)),
  kid: "google-1",
  alg: "RS256",
};
const config: AuthConfig = {
  projectId: PROJECT,
  serviceKey: "dcw_service_0123456789abcdef0123456789abcdef",
  keys: createLocalJWKSet({ keys: [googleJwk] }),
};

const now = () => Math.floor(Date.now() / 1000);

/** A Firebase ID token as Google would issue it, with overrides. */
function firebaseToken(
  overrides: JWTPayload = {},
  { key = google.privateKey, kid = "google-1" } = {},
): Promise<string> {
  return new SignJWT({
    iss: `https://securetoken.google.com/${PROJECT}`,
    aud: PROJECT,
    sub: "firebase-uid-0000000000000000",
    user_id: "firebase-uid-0000000000000000",
    phone_number: "+919876543210",
    iat: now() - 60,
    exp: now() + 3000,
    auth_time: now() - 60,
    firebase: {
      identities: { phone: ["+919876543210"] },
      sign_in_provider: "phone",
    },
    ...overrides,
  })
    .setProtectedHeader({ alg: "RS256", kid, typ: "JWT" })
    .sign(key);
}

const auth = (token: string) => `Bearer ${token}`;

Deno.test("no Authorization header is anonymous", async () => {
  assertEquals(await identify(null, config), { kind: "anon" });
  assertEquals(await identify("", config), { kind: "anon" });
  assertEquals(await identify("Bearer ", config), { kind: "anon" });
});

Deno.test("the publishable key a signed-out app sends is anonymous, not an error", async () => {
  assertEquals(await identify(auth("dcw_publishable_abc123"), config), {
    kind: "anon",
  });
});

Deno.test("the service key acts as service_role", async () => {
  assertEquals(await identify(auth(config.serviceKey!), config), {
    kind: "service",
  });
});

Deno.test("a wrong service key gets what anyone gets, and no more", async () => {
  const wrong = config.serviceKey!.slice(0, -1) + "0";
  assertEquals(await identify(auth(wrong), config), { kind: "anon" });
});

Deno.test("without a configured service key nothing is service_role", async () => {
  const caller = await identify(auth(config.serviceKey!), {
    ...config,
    serviceKey: undefined,
  });
  assertEquals(caller, { kind: "anon" });
});

Deno.test("a genuine Firebase token for this project is a user, with its claims", async () => {
  const caller = await identify(auth(await firebaseToken()), config);
  assertEquals(caller.kind, "user");
  if (caller.kind !== "user") return;
  assertEquals(caller.claims.sub, "firebase-uid-0000000000000000");
  assertEquals(caller.claims.phone_number, "+919876543210");
});

Deno.test("a genuine token from another Firebase project is refused", async () => {
  // The dangerous one: signed by the very same Google keys, because Google
  // signs every project's tokens with them. Only the audience tells it apart.
  const token = await firebaseToken({
    aud: "someone-elses-app",
    iss: "https://securetoken.google.com/someone-elses-app",
  });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("the right audience with the wrong issuer is refused", async () => {
  const token = await firebaseToken({ iss: "https://accounts.google.com" });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("an expired token says so, distinctly", async () => {
  const token = await firebaseToken({
    iat: now() - 7200,
    exp: now() - 3600,
    auth_time: now() - 7200,
  });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "expired",
  });
});

Deno.test("a token signed by a key Google never published is refused", async () => {
  const forger = await generateKeyPair("RS256");
  const token = await firebaseToken({}, {
    key: forger.privateKey,
    kid: "google-1",
  });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("a token naming an unknown key id is refused", async () => {
  const forger = await generateKeyPair("RS256");
  const token = await firebaseToken({}, {
    key: forger.privateKey,
    kid: "made-up",
  });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("an HS256 token keyed with the public key is refused (algorithm confusion)", async () => {
  const token = await new SignJWT({
    iss: `https://securetoken.google.com/${PROJECT}`,
    aud: PROJECT,
    sub: "attacker",
    iat: now(),
    exp: now() + 600,
    auth_time: now(),
  })
    .setProtectedHeader({ alg: "HS256", kid: "google-1" })
    .sign(new TextEncoder().encode(JSON.stringify(googleJwk)));
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("an unsigned token is refused", async () => {
  const header = btoa(JSON.stringify({ alg: "none", typ: "JWT" })).replace(
    /=+$/,
    "",
  );
  const body = btoa(JSON.stringify({
    iss: `https://securetoken.google.com/${PROJECT}`,
    aud: PROJECT,
    sub: "attacker",
    iat: now(),
    exp: now() + 600,
    auth_time: now(),
  })).replace(/=+$/, "");
  assertEquals(await identify(auth(`${header}.${body}.`), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("a token with no subject is refused", async () => {
  const token = await firebaseToken({ sub: "" });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("an anonymous Firebase user is refused, not treated as signed in", async () => {
  const token = await firebaseToken({
    firebase: { identities: {}, sign_in_provider: "anonymous" },
  });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("a sign-in dated in the future is refused", async () => {
  const token = await firebaseToken({ auth_time: now() + 3600 });
  assertEquals(await identify(auth(token), config), {
    kind: "rejected",
    reason: "invalid",
  });
});

Deno.test("Google being unreachable is our outage, not the caller's bad token", async () => {
  const token = await firebaseToken();
  const unreachable: AuthConfig = {
    ...config,
    keys: () => Promise.reject(new TypeError("error sending request")),
  };
  assertEquals(await identify(auth(token), unreachable), {
    kind: "unavailable",
  });
});

// ---- the token PostgREST receives ------------------------------------------

const secret = crypto.getRandomValues(new Uint8Array(48));

Deno.test("anon sends no token at all", () => {
  assertEquals(internalToken({ kind: "anon" }, secret), null);
});

Deno.test("a user's token keeps every Firebase claim and gains role authenticated", async () => {
  const caller = await identify(auth(await firebaseToken()), config);
  const minted = await internalToken(caller, secret);
  assertExists(minted);
  const { payload, protectedHeader } = await jwtVerify(minted, secret);
  assertEquals(protectedHeader.alg, "HS256");
  assertEquals(payload.role, "authenticated");
  assertEquals(payload.sub, "firebase-uid-0000000000000000");
  assertEquals(payload.phone_number, "+919876543210");
  if (caller.kind === "user") assertEquals(payload.exp, caller.claims.exp);
});

Deno.test("a Firebase custom claim cannot make a person service_role", async () => {
  const caller = await identify(
    auth(await firebaseToken({ role: "service_role" })),
    config,
  );
  assertEquals(caller.kind, "user");
  const { payload } = await jwtVerify(
    (await internalToken(caller, secret))!,
    secret,
  );
  assertEquals(payload.role, "authenticated");
});

Deno.test("the service token is service_role and short-lived", async () => {
  const { payload } = await jwtVerify(
    (await internalToken({ kind: "service" }, secret))!,
    secret,
  );
  assertEquals(payload.role, "service_role");
  assertEquals(payload.exp! - payload.iat!, 60);
});
