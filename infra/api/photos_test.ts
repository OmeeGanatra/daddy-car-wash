import { assertEquals } from "@std/assert";
import {
  createLocalJWKSet,
  exportJWK,
  generateKeyPair,
  jwtVerify,
  SignJWT,
} from "jose";
import { createHandler, type HandlerOptions } from "./main.ts";
import type { PhotoStore } from "./photos.ts";

const PROJECT = "dcwash-test";
const google = await generateKeyPair("RS256", { extractable: true });
const jwk = { ...(await exportJWK(google.publicKey)), kid: "k1", alg: "RS256" };
const secret = crypto.getRandomValues(new Uint8Array(48));

const BOOKING = "ed600000-0000-4000-8000-000000000001";
const PATH = `bookings/${BOOKING}/before/front_1790000000000.jpg`;
const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]);

/** What the stand-in PostgREST was asked. */
const approvals: { path: string; role: unknown }[] = [];

// A stand-in PostgREST: approves any path, except one naming "refused",
// which it turns down the way the storage.objects policy does.
const postgrest = Deno.serve({
  port: 0,
  hostname: "127.0.0.1",
  onListen: () => {},
}, async (req) => {
  const { payload } = await jwtVerify(
    req.headers.get("authorization")!.replace(/^Bearer /, ""),
    secret,
  );
  const { p_path } = await req.json();
  approvals.push({ path: p_path, role: payload.role });
  if (String(p_path).includes("refused")) {
    return Response.json({
      code: "42501",
      message: 'new row violates row-level security policy for table "objects"',
    }, { status: 403 });
  }
  return Response.json("0b5c7e9a-0000-4000-8000-00000000abcd");
});

/** A store that remembers, and can be told a name is taken or to break. */
function fakeStore(mode: "ok" | "exists" | "broken" = "ok") {
  const stored: { name: string; bytes: Uint8Array; type: string }[] = [];
  const store: PhotoStore = {
    put(name, bytes, type) {
      if (mode === "broken") return Promise.reject(new Error("GCS 500"));
      if (mode === "exists") return Promise.resolve("exists");
      stored.push({ name, bytes, type });
      return Promise.resolve("stored");
    },
  };
  return { store, stored };
}

function handlerWith(photos: PhotoStore | undefined) {
  const options: HandlerOptions = {
    auth: { projectId: PROJECT, keys: createLocalJWKSet({ keys: [jwk] }) },
    upstream: `http://127.0.0.1:${postgrest.addr.port}`,
    secret,
    ready: () => Promise.resolve(true),
    photos,
  };
  return createHandler(options);
}

const now = () => Math.floor(Date.now() / 1000);
const washerToken = () =>
  new SignJWT({
    iss: `https://securetoken.google.com/${PROJECT}`,
    aud: PROJECT,
    sub: "washer-uid",
    phone_number: "+919876543211",
    iat: now() - 10,
    exp: now() + 3000,
    auth_time: now() - 10,
    firebase: { sign_in_provider: "phone" },
  }).setProtectedHeader({ alg: "RS256", kid: "k1" }).sign(google.privateKey);

/** The request the washer app's storage client makes, byte for byte in shape. */
function upload(
  path: string,
  { token, type = "image/jpeg", bytes = JPEG, bucket = "job-photos" }: {
    token?: string;
    type?: string;
    bytes?: Uint8Array;
    bucket?: string;
  } = {},
): Request {
  const boundary = "dart-http-boundary-test";
  const encoder = new TextEncoder();
  const body = new Uint8Array([
    ...encoder.encode(
      `--${boundary}\r\ncontent-disposition: form-data; name="cacheControl"\r\n\r\n3600\r\n`,
    ),
    ...encoder.encode(
      `--${boundary}\r\ncontent-type: ${type}\r\ncontent-disposition: form-data; name=""; filename=""\r\n\r\n`,
    ),
    ...bytes,
    ...encoder.encode(`\r\n--${boundary}--\r\n`),
  ]);
  const headers: Record<string, string> = {
    "content-type": `multipart/form-data; boundary=${boundary}`,
    "content-length": String(body.length),
    "x-upsert": "false",
  };
  if (token) headers.authorization = `Bearer ${token}`;
  return new Request(
    `https://api.example/storage/v1/object/${bucket}/${path}`,
    { method: "POST", headers, body },
  );
}

async function send(handler: ReturnType<typeof handlerWith>, request: Request) {
  const response = await handler(request);
  return { status: response.status, body: await response.json() };
}

Deno.test("the assigned washer's photograph is approved, stored, and answered as Supabase did", async () => {
  approvals.length = 0;
  const { store, stored } = fakeStore();
  const { status, body } = await send(
    handlerWith(store),
    upload(PATH, { token: await washerToken() }),
  );
  assertEquals(status, 200);
  assertEquals(body, {
    Key: `job-photos/${PATH}`,
    Id: "0b5c7e9a-0000-4000-8000-00000000abcd",
  });
  assertEquals(approvals, [{ path: PATH, role: "authenticated" }]);
  assertEquals(stored.length, 1);
  assertEquals(stored[0].name, `job-photos/${PATH}`);
  assertEquals(stored[0].type, "image/jpeg");
  assertEquals(stored[0].bytes, JPEG);
});

Deno.test("when Postgres says no, nothing is stored", async () => {
  const { store, stored } = fakeStore();
  const refused = `bookings/${BOOKING}/before/refused_1.jpg`;
  const { status, body } = await send(
    handlerWith(store),
    upload(refused, { token: await washerToken() }),
  );
  assertEquals(status, 403);
  assertEquals(body.statusCode, "403");
  assertEquals(stored.length, 0);
});

Deno.test("without signing in there is nothing to ask", async () => {
  approvals.length = 0;
  const { store, stored } = fakeStore();
  const { status } = await send(handlerWith(store), upload(PATH));
  assertEquals(status, 403);
  assertEquals(approvals.length, 0);
  assertEquals(stored.length, 0);
});

Deno.test("a token that fails verification is a 401 before anything else", async () => {
  const { store } = fakeStore();
  const { status } = await send(
    handlerWith(store),
    upload(PATH, { token: "aaa.bbb.ccc" }),
  );
  assertEquals(status, 401);
});

Deno.test("only the job-photos bucket exists here", async () => {
  const { store } = fakeStore();
  const { status } = await send(
    handlerWith(store),
    upload(PATH, { token: await washerToken(), bucket: "avatars" }),
  );
  assertEquals(status, 404);
});

Deno.test("a path that is not a job photograph's is refused before Postgres is asked", async () => {
  approvals.length = 0;
  const { store } = fakeStore();
  for (
    const path of [
      "bookings/not-a-uuid/before/x.jpg",
      `bookings/${BOOKING}/receipts/x.jpg`,
      `bookings/${BOOKING}/before/.hidden`,
      `other/${BOOKING}/before/x.jpg`,
    ]
  ) {
    const { status } = await send(
      handlerWith(store),
      upload(path, { token: await washerToken() }),
    );
    assertEquals(status, 400, path);
  }
  assertEquals(approvals.length, 0);
});

Deno.test("only photographs, and only up to 5 MB", async () => {
  const { store } = fakeStore();
  const pdf = await send(
    handlerWith(store),
    upload(PATH, { token: await washerToken(), type: "application/pdf" }),
  );
  assertEquals(pdf.status, 415);

  const huge = await send(
    handlerWith(store),
    upload(PATH, {
      token: await washerToken(),
      bytes: new Uint8Array(5 * 1024 * 1024 + 1),
    }),
  );
  assertEquals(huge.status, 413);
});

Deno.test("an existing photograph is never replaced", async () => {
  const { store } = fakeStore("exists");
  const { status } = await send(
    handlerWith(store),
    upload(PATH, { token: await washerToken() }),
  );
  assertEquals(status, 409);
});

Deno.test("storage down is a 502, and storage unset a 503", async () => {
  const broken = await send(
    handlerWith(fakeStore("broken").store),
    upload(PATH, { token: await washerToken() }),
  );
  assertEquals(broken.status, 502);

  const unset = await send(
    handlerWith(undefined),
    upload(PATH, { token: await washerToken() }),
  );
  assertEquals(unset.status, 503);
});

Deno.test({
  name: "(shut down the stand-in PostgREST)",
  fn: () => postgrest.shutdown(),
  sanitizeResources: false,
  sanitizeOps: false,
});
