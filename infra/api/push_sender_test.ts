import { assert, assertEquals, assertStrictEquals } from "@std/assert";
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { createHandler } from "./main.ts";
import type { Notification, Template } from "./push.ts";
import {
  type Device,
  drain,
  drainer,
  type DrainResult,
  type Fcm,
  type FcmResult,
  postgrestQueue,
  type PushQueue,
  type Settlement,
} from "./push_sender.ts";

const template = (key: string): Template => ({
  key,
  title_en: "{{washer_name}} is on the way",
  body_en: "About {{eta_minutes}} minutes away.",
  title_hi: "{{washer_name}} रास्ते में हैं",
  body_hi: "लगभग {{eta_minutes}} मिनट दूर।",
  deep_link: "/bookings/{{booking_id}}/track",
  priority: "high",
  category: "booking",
});

const notification = (
  id: string,
  user: string,
  key = "washer_en_route",
): Notification => ({
  id,
  user_id: user,
  booking_id: "b-1",
  template_key: key,
  payload: { washer_name: "Ravi", eta_minutes: 12, booking_id: "b-1" },
});

/**
 * A queue that remembers how everything was settled. Like the database's
 * claim, it hands each notification out once; `commit` queues another, as a
 * write landing mid-drain would.
 */
function fakeQueue(
  queued: Notification[],
  devices: Record<string, Device[]>,
  templates: Template[] = [template("washer_en_route")],
) {
  const pool = [...queued];
  const settled: Record<string, { status: Settlement; error: string | null }> =
    {};
  const retired: string[] = [];
  let reads = 0;
  let claims = 0;
  const queue: PushQueue = {
    claim: (limit) => {
      claims++;
      return Promise.resolve(pool.splice(0, limit));
    },
    templates: () => {
      reads++;
      return Promise.resolve(new Map(templates.map((t) => [t.key, t])));
    },
    devices: (ids) => {
      reads++;
      return Promise.resolve(
        new Map(ids.filter((id) => devices[id]).map((id) => [id, devices[id]])),
      );
    },
    settle: (id, status, error) => {
      settled[id] = { status, error };
      return Promise.resolve();
    },
    retire: (tokens) => {
      retired.push(...tokens);
      return Promise.resolve();
    },
  };
  return {
    queue,
    settled,
    retired,
    reads: () => reads,
    claims: () => claims,
    commit: (n: Notification) => pool.push(n),
  };
}

/** FCM that holds every send until released, and says when the first began. */
function heldFcm() {
  let release: () => void = () => {};
  const gate = new Promise<void>((resolve) => (release = resolve));
  let began: () => void = () => {};
  const sending = new Promise<void>((resolve) => (began = resolve));
  let sends = 0;
  const fcm: Fcm = {
    async send() {
      began();
      await gate;
      sends++;
      return { ok: true };
    },
  };
  return { fcm, release, sending, sends: () => sends };
}

/** FCM that answers per token, and records what it was sent. */
function fakeFcm(answers: Record<string, FcmResult> = {}) {
  const sent: Record<string, unknown>[] = [];
  const fcm: Fcm = {
    send(message) {
      sent.push(message);
      return Promise.resolve(answers[message.token as string] ?? { ok: true });
    },
  };
  return { fcm, sent };
}

Deno.test("an empty queue costs one read and sends nothing", async () => {
  const q = fakeQueue([], {});
  const f = fakeFcm();
  assertEquals(await drain(q.queue, f.fcm), {
    sent: 0,
    delivered: 0,
    failed: 0,
    dead_tokens: 0,
  });
  assertEquals(q.reads(), 0);
  assertEquals(f.sent.length, 0);
});

Deno.test("every device of the person is told, each in its own language", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone-en", locale: "en" }, {
      token: "tablet-hi",
      locale: "hi",
    }],
  });
  const f = fakeFcm();
  const result = await drain(q.queue, f.fcm);
  assertEquals(result.sent, 1);
  assertEquals(q.settled["n-1"], { status: "sent", error: null });
  const titles = f.sent.map((m) => (m.notification as { title: string }).title);
  assertEquals(titles, ["Ravi is on the way", "Ravi रास्ते में हैं"]);
});

Deno.test("nobody to tell is delivered, not failed, so it never alerts", async () => {
  const q = fakeQueue([notification("n-1", "u-without-devices")], {});
  const f = fakeFcm();
  const result = await drain(q.queue, f.fcm);
  assertEquals(result.delivered, 1);
  assertEquals(q.settled["n-1"].status, "delivered");
  assertEquals(f.sent.length, 0);
});

Deno.test("a template that vanished fails the row instead of leaving it queued", async () => {
  const q = fakeQueue([notification("n-1", "u-1", "retired_template")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = fakeFcm();
  await drain(q.queue, f.fcm);
  assertEquals(q.settled["n-1"], {
    status: "failed",
    error: "unknown template",
  });
  assertEquals(f.sent.length, 0);
});

Deno.test("only FCM's dead-token answers retire a token; an outage does not", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [
      { token: "uninstalled", locale: "en" },
      { token: "flaky", locale: "en" },
    ],
  });
  const f = fakeFcm({
    uninstalled: { ok: false, status: 404, code: "UNREGISTERED" },
    flaky: { ok: false, status: 503, code: "UNAVAILABLE" },
  });
  const result = await drain(q.queue, f.fcm);
  assertEquals(result.failed, 1);
  assertEquals(result.dead_tokens, 1);
  assertEquals(q.retired, ["uninstalled"]);
  assertEquals(q.settled["n-1"], {
    status: "failed",
    error: "503 UNAVAILABLE",
  });
});

Deno.test("reaching one device is enough to call it sent", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "old", locale: "en" }, { token: "current", locale: "en" }],
  });
  const f = fakeFcm({ old: { ok: false, status: 404, code: "UNREGISTERED" } });
  await drain(q.queue, f.fcm);
  assertEquals(q.settled["n-1"].status, "sent");
  assertEquals(q.retired, ["old"]);
});

// ---- one pass at a time ------------------------------------------------------

Deno.test("asking mid-pass gets one more pass after it, shared by all who asked", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = heldFcm();
  const send = drainer(q.queue, f.fcm);
  const first = send();
  await f.sending; // the first pass has claimed n-1 and is sending it
  q.commit(notification("n-2", "u-1")); // a write committing after that claim
  const second = send();
  const third = send();
  f.release();
  const [a, b, c] = await Promise.all([first, second, third]);
  assertEquals((a as DrainResult).sent, 1);
  assertEquals((b as DrainResult).sent, 1, "what the first pass could not see");
  assertStrictEquals(b, c, "the second and third share one pass");
  assertEquals(q.claims(), 2);
  assertEquals(f.sends(), 2);
  assertEquals(q.settled["n-2"].status, "sent");
});

Deno.test("a pass that fails is logged and reported, never thrown", async () => {
  const broken: PushQueue = {
    ...fakeQueue([], {}).queue,
    claim: () => Promise.reject(new Error("PostgREST 503 on /rpc/claim")),
  };
  const outcome = await drainer(broken, fakeFcm().fcm)();
  assertEquals("error" in outcome, true);
});

// ---- the queue as PostgREST sees it ------------------------------------------

Deno.test("the queue talks to PostgREST as service_role, and quotes FCM tokens", async () => {
  const seen: {
    method: string;
    path: string;
    auth: string | null;
    body: string;
  }[] = [];
  const server = Deno.serve({
    port: 0,
    hostname: "127.0.0.1",
    onListen: () => {},
  }, async (req) => {
    const url = new URL(req.url);
    seen.push({
      method: req.method,
      path: decodeURIComponent(url.pathname + url.search),
      auth: req.headers.get("authorization"),
      body: await req.text(),
    });
    if (url.pathname === "/device_tokens" && req.method === "GET") {
      return Response.json([
        { user_id: "u-1", token: "a:1", locale: "hi" },
        { user_id: "u-1", token: "b:2", locale: null },
      ]);
    }
    return Response.json([]);
  });
  try {
    const queue = postgrestQueue(
      `http://127.0.0.1:${server.addr.port}`,
      () => Promise.resolve("service-token"),
    );
    await queue.claim(200);
    const devices = await queue.devices(["u-1"]);
    await queue.settle("n-1", "sent", null);
    await queue.retire(["a:1", "b:2"]);

    assertEquals(seen.every((s) => s.auth === "Bearer service-token"), true);
    // Claimed, not read: a read would hand two drains the same rows.
    assertEquals(seen[0].method, "POST");
    assertEquals(seen[0].path, "/rpc/claim_push_batch");
    assertEquals(JSON.parse(seen[0].body), { p_limit: 200 });
    assertEquals(devices.get("u-1"), [
      { token: "a:1", locale: "hi" },
      { token: "b:2", locale: "en" },
    ]);
    assertEquals(seen[2].method, "PATCH");
    assertEquals(seen[2].path, "/notifications?id=eq.n-1");
    assertEquals(JSON.parse(seen[2].body).status, "sent");
    assertEquals(seen[3].path, '/device_tokens?token=in.("a:1","b:2")');
    assertEquals(JSON.parse(seen[3].body), { is_valid: false });
  } finally {
    await server.shutdown();
  }
});

// ---- the scheduler's knock ------------------------------------------------------

function knockHandler(queue: PushQueue, fcm: Fcm) {
  return createHandler({
    auth: { projectId: "p", keys: createLocalJWKSet({ keys: [] }) },
    upstream: "http://127.0.0.1:1",
    secret: new Uint8Array(32),
    ready: () => Promise.resolve(true),
    push: { secret: "scheduler-secret-0123456789", queue, fcm },
  });
}

const knock = (secret?: string) =>
  new Request("https://api.example/internal/push", {
    method: "POST",
    headers: secret ? { "x-scheduler-secret": secret } : {},
  });

Deno.test("the knock is refused without the scheduler's secret, and nothing is sent", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = fakeFcm();
  const handle = knockHandler(q.queue, f.fcm);
  for (const secret of [undefined, "wrong", "scheduler-secret-012345678"]) {
    const response = await handle(knock(secret));
    await response.body?.cancel();
    assertEquals(response.status, 401, String(secret));
  }
  assertEquals(f.sent.length, 0);
});

Deno.test("with the secret, the knock drains the queue and says what it did", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const handle = knockHandler(q.queue, fakeFcm().fcm);
  const response = await handle(knock("scheduler-secret-0123456789"));
  assertEquals(response.status, 200);
  assertEquals((await response.json()).sent, 1);
});

Deno.test("a knock during a drain is served by the pass after it, and nothing goes out twice", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = heldFcm();
  const handle = knockHandler(q.queue, f.fcm);
  const first = handle(knock("scheduler-secret-0123456789"));
  await f.sending;
  const second = handle(knock("scheduler-secret-0123456789"));
  f.release();
  const [a, b] = await Promise.all([first, second]);
  assertEquals([a.status, b.status], [200, 200]);
  assertEquals((await a.json()).sent, 1);
  assertEquals((await b.json()).sent, 0);
  assertEquals(f.sends(), 1);
});

Deno.test("without a sender configured, there is no knock to answer", async () => {
  const handle = createHandler({
    auth: { projectId: "p", keys: createLocalJWKSet({ keys: [] }) },
    upstream: "http://127.0.0.1:1",
    secret: new Uint8Array(32),
    ready: () => Promise.resolve(true),
  });
  const response = await handle(knock("anything"));
  await response.body?.cancel();
  assertEquals(response.status, 404);
});

// ---- a write's own push ------------------------------------------------------

const PROJECT = "dcwash-test";
const google = await generateKeyPair("RS256", { extractable: true });
const jwk = { ...(await exportJWK(google.publicKey)), kid: "k1", alg: "RS256" };

async function signedIn(): Promise<Record<string, string>> {
  const now = Math.floor(Date.now() / 1000);
  const token = await new SignJWT({
    iss: `https://securetoken.google.com/${PROJECT}`,
    aud: PROJECT,
    sub: "uid-123",
    iat: now - 10,
    exp: now + 3000,
    auth_time: now - 10,
  }).setProtectedHeader({ alg: "RS256", kid: "k1" }).sign(google.privateKey);
  return { authorization: `Bearer ${token}` };
}

/**
 * The API in front of a stand-in PostgREST that takes every request but a
 * write to /rpc/refuse, with the given push sender behind it.
 */
async function withApi(
  push: { queue: PushQueue; fcm: Fcm; waitMs?: number },
  test: (handle: (request: Request) => Promise<Response>) => Promise<void>,
) {
  const postgrest = Deno.serve({
    port: 0,
    hostname: "127.0.0.1",
    onListen: () => {},
  }, async (req) => {
    await req.body?.cancel();
    return new URL(req.url).pathname === "/rpc/refuse"
      ? Response.json({ code: "P0001" }, { status: 400 })
      : Response.json([]);
  });
  try {
    await test(createHandler({
      auth: { projectId: PROJECT, keys: createLocalJWKSet({ keys: [jwk] }) },
      upstream: `http://127.0.0.1:${postgrest.addr.port}`,
      secret: new Uint8Array(32),
      ready: () => Promise.resolve(true),
      push: { secret: "scheduler-secret-0123456789", ...push },
    }));
  } finally {
    await postgrest.shutdown();
  }
}

const api = (
  method: string,
  path: string,
  headers: Record<string, string> = {},
) =>
  new Request(`https://api.example/rest/v1${path}`, {
    method,
    headers,
    body: method === "GET" ? undefined : "{}",
  });

Deno.test("a write's push has gone out by the time the write is answered", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = fakeFcm();
  await withApi({ queue: q.queue, fcm: f.fcm }, async (handle) => {
    const response = await handle(
      api("POST", "/rpc/create_booking", await signedIn()),
    );
    await response.body?.cancel();
    assertEquals(response.status, 200);
    assertEquals(f.sent.length, 1);
    assertEquals(q.settled["n-1"].status, "sent");
  });
});

Deno.test("a read, a refused write and a signed-out write send nothing", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = fakeFcm();
  await withApi({ queue: q.queue, fcm: f.fcm }, async (handle) => {
    const statuses: number[] = [];
    for (
      const request of [
        api("GET", "/bookings", await signedIn()),
        api("POST", "/rpc/refuse", await signedIn()),
        api("POST", "/rpc/quote_booking"),
      ]
    ) {
      const response = await handle(request);
      await response.body?.cancel();
      statuses.push(response.status);
    }
    assertEquals(statuses, [200, 400, 200]);
    assertEquals(q.claims(), 0);
    assertEquals(f.sent.length, 0);
  });
});

Deno.test("a push that cannot go out never fails the write", async () => {
  const broken: PushQueue = {
    ...fakeQueue([], {}).queue,
    claim: () => Promise.reject(new Error("PostgREST 503 on /rpc/claim")),
  };
  await withApi({ queue: broken, fcm: fakeFcm().fcm }, async (handle) => {
    const response = await handle(
      api("POST", "/rpc/accept_offer", await signedIn()),
    );
    await response.body?.cancel();
    assertEquals(response.status, 200);
  });
});

Deno.test("a slow FCM holds a write no longer than the wait, and still delivers", async () => {
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const f = heldFcm();
  await withApi({ queue: q.queue, fcm: f.fcm, waitMs: 50 }, async (handle) => {
    const request = api("POST", "/rpc/create_booking", await signedIn());
    const started = Date.now();
    const response = await handle(request);
    await response.body?.cancel();
    assertEquals(response.status, 200);
    assert(Date.now() - started < 1_000, "answered without waiting for FCM");
    assertEquals(q.settled["n-1"], undefined);
    // The pass carried on after the answer; the next knock waits it out.
    f.release();
    const knocked = await handle(knock("scheduler-secret-0123456789"));
    await knocked.body?.cancel();
    assertEquals(q.settled["n-1"].status, "sent");
  });
});
