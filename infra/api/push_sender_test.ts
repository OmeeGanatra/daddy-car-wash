import { assertEquals } from "@std/assert";
import { createLocalJWKSet } from "jose";
import { createHandler } from "./main.ts";
import type { Notification, Template } from "./push.ts";
import {
  type Device,
  drain,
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

/** A queue that remembers how everything was settled. */
function fakeQueue(
  queued: Notification[],
  devices: Record<string, Device[]>,
  templates: Template[] = [template("washer_en_route")],
) {
  const settled: Record<string, { status: Settlement; error: string | null }> =
    {};
  const retired: string[] = [];
  let reads = 0;
  const queue: PushQueue = {
    queued: () => Promise.resolve(queued),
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
  return { queue, settled, retired, reads: () => reads };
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
    await queue.queued(200);
    const devices = await queue.devices(["u-1"]);
    await queue.settle("n-1", "sent", null);
    await queue.retire(["a:1", "b:2"]);

    assertEquals(seen.every((s) => s.auth === "Bearer service-token"), true);
    assertEquals(
      seen[0].path,
      "/notifications?select=id,user_id,booking_id,template_key,payload&status=eq.queued&channel=eq.push&order=created_at.asc&limit=200",
    );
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

Deno.test("a knock during a drain waits its turn instead of sending twice", async () => {
  let release: () => void = () => {};
  const gate = new Promise<void>((resolve) => (release = resolve));
  const q = fakeQueue([notification("n-1", "u-1")], {
    "u-1": [{ token: "phone", locale: "en" }],
  });
  const slow: Fcm = {
    async send() {
      await gate;
      return { ok: true };
    },
  };
  const handle = knockHandler(q.queue, slow);
  const first = handle(knock("scheduler-secret-0123456789"));
  const second = await handle(knock("scheduler-secret-0123456789"));
  assertEquals(second.status, 202);
  await second.body?.cancel();
  release();
  assertEquals((await first).status, 200);
  await (await first).body?.cancel();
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
