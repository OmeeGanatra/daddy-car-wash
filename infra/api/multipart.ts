/**
 * The one file in a multipart/form-data upload.
 *
 * Not `Request.formData()`: Dart's MultipartRequest, which the app's storage
 * client uploads with, names its file part `""`, and Deno's parser drops a
 * part with an empty name without a word — the upload would arrive empty. This
 * reads the body as bytes and returns the first part that is a file, whatever
 * it is called.
 */

export interface FilePart {
  /** The part's own Content-Type, or "" if it gave none. */
  type: string;
  bytes: Uint8Array<ArrayBuffer>;
}

const CRLF = new Uint8Array([13, 10]);
const HEADER_END = new Uint8Array([13, 10, 13, 10]);

export function firstFilePart(
  body: Uint8Array<ArrayBuffer>,
  contentType: string | null,
): FilePart | null {
  const boundary = boundaryOf(contentType);
  if (!boundary) return null;
  const encoder = new TextEncoder();
  const opening = encoder.encode(`--${boundary}`);
  // Every delimiter after the first is preceded by CRLF, which belongs to
  // the delimiter rather than to the part before it.
  const delimiter = encoder.encode(`\r\n--${boundary}`);

  let cursor = indexOf(body, opening, 0);
  if (cursor < 0) return null;
  cursor += opening.length;

  while (cursor < body.length) {
    // `--` straight after a delimiter closes the body.
    if (body[cursor] === 45 && body[cursor + 1] === 45) return null;
    if (!startsWith(body, CRLF, cursor)) return null;
    const headersStart = cursor + CRLF.length;
    const headersEnd = indexOf(body, HEADER_END, headersStart);
    if (headersEnd < 0) return null;
    const contentStart = headersEnd + HEADER_END.length;
    const next = indexOf(body, delimiter, contentStart);
    if (next < 0) return null;

    const headers = parseHeaders(
      new TextDecoder().decode(body.subarray(headersStart, headersEnd)),
    );
    const disposition = headers.get("content-disposition") ?? "";
    if (/;\s*filename\*?=/i.test(disposition)) {
      return {
        type: (headers.get("content-type") ?? "").split(";")[0].trim()
          .toLowerCase(),
        bytes: body.subarray(contentStart, next),
      };
    }
    cursor = next + delimiter.length;
  }
  return null;
}

function boundaryOf(contentType: string | null): string | null {
  if (!contentType || !/^multipart\/form-data\b/i.test(contentType)) {
    return null;
  }
  const match = /;\s*boundary=(?:"([^"]+)"|([^;\s]+))/i.exec(contentType);
  return match?.[1] ?? match?.[2] ?? null;
}

function parseHeaders(block: string): Map<string, string> {
  const headers = new Map<string, string>();
  for (const line of block.split("\r\n")) {
    const colon = line.indexOf(":");
    if (colon > 0) {
      headers.set(
        line.slice(0, colon).trim().toLowerCase(),
        line.slice(colon + 1).trim(),
      );
    }
  }
  return headers;
}

function startsWith(haystack: Uint8Array, needle: Uint8Array, at: number) {
  if (at + needle.length > haystack.length) return false;
  for (let i = 0; i < needle.length; i++) {
    if (haystack[at + i] !== needle[i]) return false;
  }
  return true;
}

function indexOf(haystack: Uint8Array, needle: Uint8Array, from: number) {
  const last = haystack.length - needle.length;
  outer: for (let i = from; i <= last; i++) {
    for (let j = 0; j < needle.length; j++) {
      if (haystack[i + j] !== needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}
