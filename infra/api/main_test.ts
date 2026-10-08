import { assertEquals, assertExists } from "@std/assert";
import {
  createLocalJWKSet,
  exportJWK,
  generateKeyPair,
  jwtVerify,
  SignJWT,
} from "jose";
import { createHandler, type HandlerOptions } from "./main.ts";

const PROJECT = "dcwash-test";
const google = await generateKeyPair("RS256", { extractable: true });
const jwk = { ...(await exportJWK(google.publicKey)), kid: "k1", alg: "RS256" };
const secret = crypto.getRandomValues(new Uint8Array(48));

/** What the stand-in PostgREST saw, echoed back as its response body. */
interface Seen {
  method: string;
  path: string;
  search: string;
  headers: Record<string, string>;
  body: string;
}

// A stand-in PostgREST that reports exactly what reached it.
const upstream = Deno.serve({
  port: 0,
  hostname: "127.0.0.1",
  onListen: () => {},
}, async (req) => {
  const url = new URL(req.url);
  const seen: Seen = {
    method: req.method,
    path: url.pathname,
    search: url.search,
    headers: Object.fromEntries(req.headers),
    body: await req.text(),
  };
  return new Response(JSON.stringify(seen), {
    status: 200,
    headers: { "content-type": "application/json", "content-range": "0-0/*" },
  });
});

const options: HandlerOptions = {
  auth: {
    projectId: PROJECT,
    serviceKey: "dcw_service_test_key_0123456789",
    keys: createLocalJWKSet({ keys: [jwk] }),
  },
  upstream: `http://127.0.0.1:${upstream.addr.port}`,
  secret,
  ready: () => Promise.resolve(true),
};
const handle = createHandler(options);

const now = () => Math.floor(Date.now() / 1000);
const firebaseToken = (aud = PROJECT) =>
  new SignJWT({
    iss: `https://securetoken.google.com/${aud}`,
    aud,
    sub: "uid-123",
    phone_number: "+919876543210",
    iat: now() - 10,
    exp: now() + 3000,
    auth_time: now() - 10,
    firebase: { sign_in_provider: "phone" },
  })
    .setProtectedHeader({ alg: "RS256", kid: "k1" })
    .sign(google.privateKey);

async function call(path: string, init: RequestInit = {}) {
  const response = await handle(
    new Request(`https://api.example${path}`, init),
  );
  const text = await response.text();
  const echoed = response.status === 200 &&
    response.headers.get("content-type")?.includes("application/json");
  return { response, seen: echoed ? JSON.parse(text) as Seen : null, text };
}

Deno.test("serves PostgREST under /rest/v1, with the prefix removed and the query kept", async () => {
  const { seen } = await call(
    "/rest/v1/services?select=id,name&order=sort_order.asc",
  );
  assertEquals(seen?.path, "/services");
  assertEquals(seen?.search, "?select=id,name&order=sort_order.asc");
});

Deno.test("a signed-out request reaches PostgREST with no token, so it runs as anon", async () => {
  const { seen } = await call("/rest/v1/zones", {
    headers: {
      apikey: "dcw_publishable_x",
      authorization: "Bearer dcw_publishable_x",
    },
  });
  assertEquals(seen?.headers["authorization"], undefined);
  assertEquals(
    seen?.headers["apikey"],
    undefined,
    "Supabase's apikey header is not passed on",
  );
});

Deno.test("a signed-in request reaches PostgREST as our token, never the Firebase one", async () => {
  const firebase = await firebaseToken();
  const { seen } = await call("/rest/v1/profiles?select=*", {
    headers: { authorization: `Bearer ${firebase}` },
  });
  const forwarded = seen?.headers["authorization"]?.replace(/^Bearer /, "");
  assertExists(forwarded);
  assertEquals(forwarded === firebase, false);
  const { payload } = await jwtVerify(forwarded, secret);
  assertEquals(payload.role, "authenticated");
  assertEquals(payload.sub, "uid-123");
});

Deno.test("a token from another Firebase project stops here with PostgREST's 401", async () => {
  const { response, text } = await call("/rest/v1/bookings", {
    headers: {
      authorization: `Bearer ${await firebaseToken("another-project")}`,
    },
  });
  assertEquals(response.status, 401);
  assertEquals(JSON.parse(text).code, "PGRST301");
  assertEquals(
    response.headers.get("www-authenticate"),
    `Bearer error="invalid_token"`,
  );
});

Deno.test("a write carries its body, method and Prefer header through", async () => {
  const firebase = await firebaseToken();
  const { seen } = await call("/rest/v1/rpc/create_my_profile", {
    method: "POST",
    headers: {
      authorization: `Bearer ${firebase}`,
      "content-type": "application/json",
      prefer: "return=representation",
    },
    body: JSON.stringify({ p_full_name: "Asha Menon", p_role: "customer" }),
  });
  assertEquals(seen?.method, "POST");
  assertEquals(seen?.path, "/rpc/create_my_profile");
  assertEquals(seen?.headers["prefer"], "return=representation");
  assertEquals(JSON.parse(seen!.body), {
    p_full_name: "Asha Menon",
    p_role: "customer",
  });
});

Deno.test("PostgREST's response headers come back, like the row count in Content-Range", async () => {
  const { response } = await call("/rest/v1/zones");
  assertEquals(response.headers.get("content-range"), "0-0/*");
});

Deno.test("the service key becomes a service_role token", async () => {
  const { seen } = await call("/rest/v1/notifications", {
    headers: { authorization: "Bearer dcw_service_test_key_0123456789" },
  });
  const { payload } = await jwtVerify(
    seen!.headers["authorization"].replace(/^Bearer /, ""),
    secret,
  );
  assertEquals(payload.role, "service_role");
});

Deno.test("paths Supabase served and Firebase now does get a 404 that says so", async () => {
  for (
    const path of [
      "/auth/v1/token",
      "/storage/v1/object/x",
      "/realtime/v1/websocket",
      "/",
    ]
  ) {
    const { response, text } = await call(path);
    assertEquals(response.status, 404, path);
    assertEquals(JSON.parse(text).code, "DCW404");
  }
});

Deno.test("a lookalike prefix is not the API", async () => {
  const { response } = await call("/rest/v10/zones");
  assertEquals(response.status, 404);
});

Deno.test("/health reflects whether PostgREST is ready", async () => {
  assertEquals((await call("/health")).response.status, 200);
  const starting = createHandler({
    ...options,
    ready: () => Promise.resolve(false),
  });
  const response = await starting(new Request("https://api.example/health"));
  await response.body?.cancel();
  assertEquals(response.status, 503);
});

Deno.test("PostgREST down is a 502, not a hang", async () => {
  const down = createHandler({ ...options, upstream: "http://127.0.0.1:1" });
  const response = await down(new Request("https://api.example/rest/v1/zones"));
  assertEquals(response.status, 502);
  await response.body?.cancel();
});

// ---- deleting an account -------------------------------------------------------

function withAccounts(fail = false) {
  const removed: string[] = [];
  const handle = createHandler({
    ...options,
    accounts: {
      remove(uid) {
        removed.push(uid);
        return fail
          ? Promise.reject(new Error("Identity Toolkit 503"))
          : Promise.resolve();
      },
    },
  });
  return { handle, removed };
}

const rpc = async (name: string, signedIn = true) =>
  new Request(`https://api.example/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: signedIn
      ? { authorization: `Bearer ${await firebaseToken()}` }
      : {},
    body: "{}",
  });

Deno.test("deleting your account deletes your Firebase sign-in too", async () => {
  const { handle, removed } = withAccounts();
  const response = await handle(await rpc("delete_my_account"));
  await response.body?.cancel();
  assertEquals(response.status, 200);
  assertEquals(removed, ["uid-123"]);
});

Deno.test("no other call, and nobody signed out, deletes a sign-in", async () => {
  const { handle, removed } = withAccounts();
  for (
    const request of [
      await rpc("create_booking"),
      await rpc("delete_my_account", false),
    ]
  ) {
    const response = await handle(request);
    await response.body?.cancel();
  }
  assertEquals(removed, []);
});

Deno.test("Firebase failing to delete the sign-in does not undo the answer", async () => {
  const { handle, removed } = withAccounts(true);
  const response = await handle(await rpc("delete_my_account"));
  await response.body?.cancel();
  assertEquals(response.status, 200);
  assertEquals(removed, ["uid-123"]);
});

// Closes the stand-in server once every test above has run.
Deno.test({
  name: "(shut down the stand-in PostgREST)",
  fn: () => upstream.shutdown(),
  sanitizeResources: false,
  sanitizeOps: false,
});
