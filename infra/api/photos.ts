/**
 * Job photographs, received where Supabase Storage used to receive them.
 *
 * The washer app uploads with supabase_flutter's storage client, which posts
 * to /storage/v1/object/job-photos/<path>. This answers exactly that request,
 * so the app did not change. The bytes go to Cloud Storage in DCWash, under the
 * API's own service account — and because no policy constrains that account,
 * nothing is written until Postgres has said yes, as the washer, through the
 * same storage.objects policy that decided on Supabase (20260912120058).
 */

import { firstFilePart } from "./multipart.ts";

export interface PhotoStore {
  /**
   * Writes [bytes] as [name]. Never replaces: evidence is append-only, so an
   * existing object is reported rather than overwritten.
   */
  put(
    name: string,
    bytes: Uint8Array<ArrayBuffer>,
    contentType: string,
  ): Promise<"stored" | "exists">;
}

export const BUCKET = "job-photos";

/** 20260912120032's bucket limits. */
const MAX_BYTES = 5 * 1024 * 1024;
const ALLOWED_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);

/**
 * `bookings/<booking id>/<phase>/<file>` — the layout the washer app writes and
 * record_photo insists on. Checked here as well as in Postgres so a malformed
 * name never reaches Cloud Storage even as a question.
 */
const PATH =
  /^bookings\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\/(before|after|damage)\/[A-Za-z0-9][A-Za-z0-9_.-]{0,99}$/;

export interface UploadContext {
  /** The caller's token as PostgREST will accept it; null when anonymous. */
  token: string | null;
  /** Where PostgREST listens. */
  upstream: string;
  store: PhotoStore | undefined;
}

export async function uploadPhoto(
  request: Request,
  path: string,
  context: UploadContext,
): Promise<Response> {
  if (!context.store) {
    return storageError(503, "Unavailable", "Photo storage is not set up.");
  }
  if (!context.token) {
    return storageError(403, "Unauthorized", "Sign in to upload.");
  }
  if (!PATH.test(path)) {
    return storageError(400, "InvalidKey", "Not a job photograph's path.");
  }

  // Refused before it is read, rather than after five megabytes of it are in
  // memory. Dart's multipart request always says how long it is.
  const declared = Number(request.headers.get("content-length") ?? "NaN");
  if (!Number.isFinite(declared) || declared > MAX_BYTES + 64 * 1024) {
    return storageError(
      413,
      "Payload too large",
      "Photographs are 5 MB at most.",
    );
  }

  const part = firstFilePart(
    new Uint8Array(await request.arrayBuffer()),
    request.headers.get("content-type"),
  );
  if (!part || part.bytes.length === 0) {
    return storageError(400, "InvalidRequest", "No photograph in the upload.");
  }
  if (part.bytes.length > MAX_BYTES) {
    return storageError(
      413,
      "Payload too large",
      "Photographs are 5 MB at most.",
    );
  }
  if (!ALLOWED_TYPES.has(part.type)) {
    return storageError(
      415,
      "invalid_mime_type",
      `${part.type || "That file"} is not a photograph.`,
    );
  }

  // Postgres decides, as the washer. A refusal here is the storage.objects
  // policy's own, and nothing has been written anywhere.
  const approval = await fetch(
    new URL("/rpc/authorize_photo_upload", context.upstream),
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${context.token}`,
        "content-type": "application/json",
        accept: "application/json",
      },
      body: JSON.stringify({ p_path: path }),
    },
  );
  if (approval.status === 401 || approval.status === 403) {
    await approval.body?.cancel();
    return storageError(
      403,
      "Unauthorized",
      "Only the washer on this job can add its photographs, and only while it is under way.",
    );
  }
  if (!approval.ok) {
    return storageError(
      502,
      "Internal",
      `Approval failed: ${await approval.text()}`,
    );
  }
  const id = await approval.json() as string;

  const key = `${BUCKET}/${path}`;
  if (await context.store.put(key, part.bytes, part.type) === "exists") {
    return storageError(409, "Duplicate", "That photograph is already stored.");
  }
  // Supabase's answer, which the storage client reads `Key` from.
  return Response.json({ Key: key, Id: id });
}

/** Errors in Supabase Storage's shape, which the storage client parses. */
export function storageError(
  status: number,
  error: string,
  message: string,
): Response {
  return Response.json({ statusCode: String(status), error, message }, {
    status,
  });
}

/**
 * Cloud Storage, as the service account Cloud Run gives this container.
 *
 * The token comes from the metadata server and is kept until a minute before
 * it lapses, so an upload costs one request to Cloud Storage, not two.
 */
export function cloudStoragePhotoStore(bucket: string): PhotoStore {
  let cached: { token: string; expiresAt: number } | undefined;

  async function accessToken(): Promise<string> {
    if (cached && cached.expiresAt > Date.now() + 60_000) return cached.token;
    const response = await fetch(
      "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token",
      { headers: { "Metadata-Flavor": "Google" } },
    );
    if (!response.ok) {
      throw new Error(`Metadata server answered ${response.status}`);
    }
    const body = await response.json() as {
      access_token: string;
      expires_in: number;
    };
    cached = {
      token: body.access_token,
      expiresAt: Date.now() + body.expires_in * 1000,
    };
    return cached.token;
  }

  return {
    async put(name, bytes, contentType) {
      const url = new URL(
        `https://storage.googleapis.com/upload/storage/v1/b/${
          encodeURIComponent(bucket)
        }/o`,
      );
      url.searchParams.set("uploadType", "media");
      url.searchParams.set("name", name);
      // Create only. Cloud Storage refuses with 412 if the name exists.
      url.searchParams.set("ifGenerationMatch", "0");
      const response = await fetch(url, {
        method: "POST",
        headers: {
          authorization: `Bearer ${await accessToken()}`,
          "content-type": contentType,
        },
        body: bytes,
      });
      await response.body?.cancel();
      if (response.status === 412) return "exists";
      if (!response.ok) {
        throw new Error(`Cloud Storage answered ${response.status}`);
      }
      return "stored";
    },
  };
}
