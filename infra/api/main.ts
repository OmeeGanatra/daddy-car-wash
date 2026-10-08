/**
 * The API the apps talk to: PostgREST, behind a gateway that checks who is
 * calling. One container on Cloud Run. See DECISIONS.md D144.
 *
 *   /rest/v1/*   PostgREST, exactly where supabase_flutter looks for it, so
 *                the ninety `.from()` and `.rpc()` call sites stay as they are.
 *                A write answers once what it queued for push has gone out
 *   /storage/v1/object/job-photos/*
 *                job photographs, into Cloud Storage once Postgres approves
 *                them — where the storage client has always uploaded
 *   /internal/push
 *                Cloud Scheduler's knock, once a minute: sends what Postgres
 *                queued with no write to send it — an offer re-made after one
 *                lapsed. Refused without the scheduler's secret
 *   /health      200 once PostgREST can answer. Not /healthz: Cloud Run
 *                reserves paths ending in z and answers them itself, so
 *                /healthz never reaches the container at all.
 *
 * PostgREST runs as a child of this process, listening on loopback only, and
 * trusts a signing secret generated here at startup. Nothing outside the
 * container can reach it, and nothing outside this process ever knows the
 * secret — there is no key to leak, rotate or store.
 */

import { type FirebaseAccounts, identityToolkitAccounts } from "./accounts.ts";
import {
  type AuthConfig,
  constantTimeEqual,
  firebaseSigningKeys,
  identify,
  internalToken,
} from "./auth.ts";
import { serviceAccountToken } from "./google.ts";
import {
  BUCKET,
  cloudStoragePhotoStore,
  type PhotoStore,
  storageError,
  uploadPhoto,
} from "./photos.ts";
import {
  drainer,
  type Fcm,
  fcmV1,
  postgrestQueue,
  type PushQueue,
} from "./push_sender.ts";

export interface HandlerOptions {
  auth: AuthConfig;
  /** Where PostgREST listens. */
  upstream: string;
  /** The secret PostgREST verifies our tokens with. */
  secret: Uint8Array;
  /** Whether PostgREST is ready, for /health. */
  ready: () => Promise<boolean>;
  /** Where job photographs go. Unset, uploads answer 503. */
  photos?: PhotoStore;
  /** Firebase sign-ins, deleted with the account. Unset, they are left. */
  accounts?: FirebaseAccounts;
  /**
   * The push sender. Unset, /internal/push does not exist and writes send
   * nothing. `waitMs` is how long a write waits for its push; two seconds.
   */
  push?: { secret: string; queue: PushQueue; fcm: Fcm; waitMs?: number };
}

const REST_PREFIX = "/rest/v1";
const WRITES = new Set(["POST", "PATCH", "PUT", "DELETE"]);
const OBJECT_PREFIX = "/storage/v1/object/";

// Hop-by-hop headers describe one connection, not the request, and must not be
// forwarded. The rest are ours to set: the caller's Authorization is replaced,
// and `apikey` is Supabase's and means nothing here.
const DROP_REQUEST_HEADERS = [
  "authorization",
  "apikey",
  "host",
  "connection",
  "keep-alive",
  "te",
  "trailer",
  "transfer-encoding",
  "upgrade",
  "proxy-authorization",
  "proxy-connection",
  "content-length",
  // PostgREST does not compress, and a compressed body passing through here
  // would be decoded by fetch while still labelled compressed.
  "accept-encoding",
];
const DROP_RESPONSE_HEADERS = [
  "connection",
  "keep-alive",
  "transfer-encoding",
  "upgrade",
  "proxy-authenticate",
  "trailer",
  "content-length",
];

export function createHandler(options: HandlerOptions) {
  const push = options.push && {
    ...options.push,
    sendQueued: drainer(options.push.queue, options.push.fcm),
  };
  // What a write queued goes out before it is answered, not at the next knock:
  // an offer lapses in 45 seconds. Waited for, because Cloud Run throttles an
  // instance's CPU once it has answered; bounded, because nobody's booking
  // should wait on FCM. A pass that outlasts the wait carries on, and its
  // claim keeps anyone else from sending the same rows meanwhile (D152).
  const afterWrite = push &&
    (() => within(push.sendQueued(), push.waitMs ?? 2_000));

  return async (request: Request): Promise<Response> => {
    const url = new URL(request.url);

    if (
      push && request.method === "POST" && url.pathname === "/internal/push"
    ) {
      const presented = request.headers.get("x-scheduler-secret") ?? "";
      if (!constantTimeEqual(presented, push.secret)) {
        log("warn", "push.knock_refused", {});
        return json(401, { code: "DCW401", message: "Not the scheduler." });
      }
      // Waited for in full: the knock is the one request whose whole purpose
      // is to keep this instance's CPU while the queue drains.
      const outcome = await push.sendQueued();
      return "error" in outcome
        ? json(502, {
          code: "DCW502",
          message: "The push queue could not be drained.",
        })
        : json(200, outcome);
    }

    if (url.pathname === "/health") {
      return (await options.ready())
        ? new Response("ok\n")
        : new Response("starting\n", { status: 503 });
    }

    if (
      url.pathname === REST_PREFIX || url.pathname.startsWith(`${REST_PREFIX}/`)
    ) {
      return rest(request, url, options, afterWrite);
    }

    if (request.method === "POST" && url.pathname.startsWith(OBJECT_PREFIX)) {
      return storage(request, url, options);
    }

    return json(404, {
      code: "DCW404",
      message:
        "Not served here. Sign-in, files and live location run on Firebase; " +
        "see DECISIONS.md D143.",
    });
  };
}

async function rest(
  request: Request,
  url: URL,
  options: HandlerOptions,
  afterWrite?: () => Promise<void>,
): Promise<Response> {
  const caller = await identify(
    request.headers.get("authorization"),
    options.auth,
  );

  if (caller.kind === "rejected") {
    log("warn", "auth.rejected", { reason: caller.reason, path: url.pathname });
    // Shaped like PostgREST's own answer to a bad JWT, so the apps handle it
    // exactly as they did before this gateway existed.
    return json(401, {
      code: "PGRST301",
      details: null,
      hint: null,
      message: caller.reason === "expired" ? "JWT expired" : "JWT invalid",
    }, { "www-authenticate": `Bearer error="invalid_token"` });
  }
  if (caller.kind === "unavailable") {
    log("error", "auth.keys_unreachable", {});
    return json(503, {
      code: "DCW503",
      details: null,
      hint: null,
      message: "Sign-in could not be checked just now. Try again.",
    }, { "retry-after": "5" });
  }

  const headers = new Headers(request.headers);
  for (const name of DROP_REQUEST_HEADERS) headers.delete(name);
  const token = internalToken(caller, options.secret);
  if (token) headers.set("authorization", `Bearer ${await token}`);

  const target = new URL(
    url.pathname.slice(REST_PREFIX.length) || "/",
    options.upstream,
  );
  target.search = url.search;

  let upstream: Response;
  try {
    upstream = await fetch(target, {
      method: request.method,
      headers,
      body: request.method === "GET" || request.method === "HEAD"
        ? undefined
        : request.body,
      redirect: "manual",
    });
  } catch (error) {
    log("error", "postgrest.unreachable", {
      detail: String(error),
      caller: caller.kind,
    });
    return json(502, {
      code: "DCW502",
      details: null,
      hint: null,
      message: "The database API is not answering.",
    });
  }

  // PostgREST has committed by the time it answers, so whatever the write's
  // triggers queued is there to be claimed. Signed-out callers can queue
  // nothing, and a refused write queued nothing either.
  if (
    afterWrite && WRITES.has(request.method) && upstream.ok &&
    caller.kind !== "anon"
  ) {
    await afterWrite();
  }

  // An account deleted in Postgres is deleted in Firebase too, or the person
  // could go on signing in to an account that no longer exists (D155). A
  // failure here leaves the data deleted and is logged with the uid, so the
  // sign-in can be removed by hand.
  if (
    options.accounts && request.method === "POST" && upstream.ok &&
    caller.kind === "user" &&
    url.pathname === `${REST_PREFIX}/rpc/delete_my_account`
  ) {
    const uid = String(caller.claims.sub);
    try {
      await options.accounts.remove(uid);
      log("info", "account.deleted", {});
    } catch (error) {
      log("error", "account.firebase_delete_failed", {
        uid,
        detail: String(error),
      });
    }
  }

  const responseHeaders = new Headers(upstream.headers);
  for (const name of DROP_RESPONSE_HEADERS) responseHeaders.delete(name);
  return new Response(upstream.body, {
    status: upstream.status,
    statusText: upstream.statusText,
    headers: responseHeaders,
  });
}

async function storage(
  request: Request,
  url: URL,
  options: HandlerOptions,
): Promise<Response> {
  const [bucket, ...rest] = decodeURIComponent(
    url.pathname.slice(OBJECT_PREFIX.length),
  ).split("/");
  if (bucket !== BUCKET) {
    return storageError(404, "Bucket not found", "Bucket not found");
  }

  const caller = await identify(
    request.headers.get("authorization"),
    options.auth,
  );
  if (caller.kind === "rejected") {
    log("warn", "auth.rejected", { reason: caller.reason, path: url.pathname });
    return storageError(401, "Unauthorized", `JWT ${caller.reason}`);
  }
  if (caller.kind === "unavailable") {
    return storageError(503, "Unavailable", "Sign-in could not be checked.");
  }

  const token = internalToken(caller, options.secret);
  try {
    return await uploadPhoto(request, rest.join("/"), {
      token: token ? await token : null,
      upstream: options.upstream,
      store: options.photos,
    });
  } catch (error) {
    log("error", "photos.upload_failed", { detail: String(error) });
    return storageError(502, "Internal", "The photograph could not be stored.");
  }
}

/** Waits for `work`, but never longer than `ms`. */
async function within(work: Promise<unknown>, ms: number): Promise<void> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  await Promise.race([
    work,
    new Promise<void>((resolve) => (timer = setTimeout(resolve, ms))),
  ]);
  clearTimeout(timer);
}

function json(
  status: number,
  body: unknown,
  extra: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", ...extra },
  });
}

/** One JSON line, which Cloud Logging parses into fields. Never a token. */
function log(
  severity: "info" | "warn" | "error",
  event: string,
  fields: Record<string, unknown>,
) {
  console.log(
    JSON.stringify({ severity: severity.toUpperCase(), event, ...fields }),
  );
}

// ---------------------------------------------------------------------------
// Running it
// ---------------------------------------------------------------------------

function required(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set.`);
  return value;
}

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(
    /\//g,
    "_",
  )
    .replace(/=+$/, "");
}

async function main() {
  const port = Number(Deno.env.get("PORT") ?? "8080");
  const binary = Deno.env.get("DCW_POSTGREST_BIN") ??
    "/usr/local/bin/postgrest";

  // PostgREST treats its jwt-secret as the UTF-8 bytes of the string it is
  // given, so the key both sides use is the encoded text, not the raw random.
  const secretText = base64url(crypto.getRandomValues(new Uint8Array(48)));
  const secret = new TextEncoder().encode(secretText);

  // Only what PostgREST and libpq read, and nothing else from this
  // environment — the service key in particular has no business in the child.
  const childEnv: Record<string, string> = {};
  for (const [key, value] of Object.entries(Deno.env.toObject())) {
    if (key.startsWith("PGRST_") || key.startsWith("PG")) childEnv[key] = value;
  }
  Object.assign(childEnv, {
    PGRST_JWT_SECRET: secretText,
    PGRST_SERVER_HOST: "127.0.0.1",
    PGRST_SERVER_PORT: "3000",
    PGRST_ADMIN_SERVER_PORT: "3001",
  });

  const child = new Deno.Command(binary, {
    env: childEnv,
    clearEnv: true,
    stdout: "inherit",
    stderr: "inherit",
  }).spawn();

  // If PostgREST dies, so does the instance, and Cloud Run replaces it. An
  // instance that answers every request with 502 is worse than no instance.
  child.status.then((status) => {
    log("error", "postgrest.exited", {
      code: status.code,
      signal: status.signal,
    });
    Deno.exit(1);
  });
  Deno.addSignalListener("SIGTERM", () => {
    child.kill("SIGTERM");
    Deno.exit(0);
  });

  const ready = async () => {
    try {
      const response = await fetch("http://127.0.0.1:3001/ready");
      await response.body?.cancel();
      return response.ok;
    } catch {
      return false;
    }
  };

  // Listen only once PostgREST can serve, so Cloud Run never routes a request
  // to an instance that would fail it. A database that never comes up fails
  // the deploy here, loudly, rather than going live broken.
  const deadline = Date.now() + 120_000;
  while (!(await ready())) {
    if (Date.now() > deadline) {
      throw new Error("PostgREST was not ready after 120s.");
    }
    await new Promise((resolve) => setTimeout(resolve, 250));
  }

  const handler = createHandler({
    auth: {
      projectId: required("DCW_FIREBASE_PROJECT_ID"),
      serviceKey: Deno.env.get("DCW_SERVICE_KEY") || undefined,
      keys: firebaseSigningKeys(),
    },
    upstream: "http://127.0.0.1:3000",
    secret,
    ready,
    accounts: identityToolkitAccounts(
      required("DCW_FIREBASE_PROJECT_ID"),
      serviceAccountToken(),
    ),
    photos: Deno.env.get("DCW_PHOTO_BUCKET")
      ? cloudStoragePhotoStore(Deno.env.get("DCW_PHOTO_BUCKET")!)
      : undefined,
    push: Deno.env.get("DCW_PUSH_SECRET")
      ? {
        // Trimmed: a secret stored with a trailing newline would otherwise
        // match nothing an HTTP header can carry.
        secret: Deno.env.get("DCW_PUSH_SECRET")!.trim(),
        queue: postgrestQueue(
          "http://127.0.0.1:3000",
          () => internalToken({ kind: "service" }, secret)!,
        ),
        fcm: fcmV1(required("DCW_FIREBASE_PROJECT_ID"), serviceAccountToken()),
      }
      : undefined,
  });

  Deno.serve({
    port,
    hostname: "0.0.0.0",
    onListen: () => log("info", "api.listening", { port }),
  }, handler);
}

if (import.meta.main) {
  await main();
}
