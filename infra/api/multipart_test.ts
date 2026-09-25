import { assertEquals } from "@std/assert";
import { firstFilePart } from "./multipart.ts";

const encoder = new TextEncoder();
const BOUNDARY = "dart-http-boundary-7c3f2e";
const TYPE = `multipart/form-data; boundary=${BOUNDARY}`;

/** A body shaped exactly like Dart's MultipartRequest builds for uploadBinary. */
function dartUpload(
  file: Uint8Array,
  fileType = "image/jpeg",
): Uint8Array<ArrayBuffer> {
  const parts = [
    encoder.encode(
      `--${BOUNDARY}\r\ncontent-disposition: form-data; name="cacheControl"\r\n\r\n3600\r\n`,
    ),
    encoder.encode(
      `--${BOUNDARY}\r\ncontent-type: ${fileType}\r\ncontent-disposition: form-data; name=""; filename=""\r\n\r\n`,
    ),
    file,
    encoder.encode(`\r\n--${BOUNDARY}--\r\n`),
  ];
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const part of parts) {
    out.set(part, at);
    at += part.length;
  }
  return out;
}

const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]);

Deno.test("finds the file Dart sends under an empty name, which formData() drops", async () => {
  const body = dartUpload(JPEG);
  // The reason this module exists: the platform parser loses the file.
  const form = await new Request("http://x/", {
    method: "POST",
    headers: { "content-type": TYPE },
    body,
  }).formData();
  assertEquals([...form.keys()], ["cacheControl"]);

  const part = firstFilePart(body, TYPE);
  assertEquals(part?.type, "image/jpeg");
  assertEquals(part?.bytes, JPEG);
});

Deno.test("keeps bytes that look like line breaks and dashes inside the file", () => {
  const tricky = new Uint8Array([
    ...JPEG,
    13,
    10,
    45,
    45,
    ...encoder.encode("dart-http"),
    13,
    10,
    0,
  ]);
  assertEquals(firstFilePart(dartUpload(tricky), TYPE)?.bytes, tricky);
});

Deno.test("reads a quoted boundary, as browsers send", () => {
  assertEquals(
    firstFilePart(
      dartUpload(JPEG),
      `multipart/form-data; boundary="${BOUNDARY}"`,
    )?.bytes,
    JPEG,
  );
});

Deno.test("reports the part's own type, lower-cased, parameters dropped", () => {
  assertEquals(
    firstFilePart(dartUpload(JPEG, "IMAGE/PNG; q=1"), TYPE)?.type,
    "image/png",
  );
});

Deno.test("a body with no file part has no file", () => {
  const body = encoder.encode(
    `--${BOUNDARY}\r\ncontent-disposition: form-data; name="cacheControl"\r\n\r\n3600\r\n--${BOUNDARY}--\r\n`,
  );
  assertEquals(firstFilePart(body, TYPE), null);
});

Deno.test("anything that is not multipart, or is cut short, has no file", () => {
  assertEquals(firstFilePart(JPEG, "image/jpeg"), null);
  assertEquals(firstFilePart(dartUpload(JPEG), null), null);
  assertEquals(firstFilePart(dartUpload(JPEG), "multipart/form-data"), null);
  const truncated = dartUpload(JPEG).subarray(0, 120);
  assertEquals(firstFilePart(truncated, TYPE), null);
});
