/**
 * Webhook signature verification.
 *
 * Razorpay signs every webhook with HMAC-SHA256 over the raw request body,
 * using the webhook secret. Verifying it is the only thing standing between
 * "a payment was captured" and "anyone on the internet can mark any booking
 * paid", so it is isolated here and tested directly.
 */

/**
 * Constant-time comparison.
 *
 * A naive `===` on hex strings leaks, through timing, how many leading
 * characters were correct — which is enough to forge a signature byte by byte
 * given enough attempts. The cost of doing it properly is nil.
 */
export function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let mismatch = 0;
  for (let i = 0; i < a.length; i++) {
    mismatch |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return mismatch === 0;
}

/** Hex-encodes bytes. */
function toHex(buffer: ArrayBuffer): string {
  return Array.from(new Uint8Array(buffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/** Computes the HMAC-SHA256 of `payload` under `secret`, hex-encoded. */
export async function hmacSha256Hex(
  secret: string,
  payload: string,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(payload),
  );
  return toHex(signature);
}

/**
 * Verifies a Razorpay webhook signature.
 *
 * `rawBody` must be the bytes exactly as received. Parsing and re-serialising
 * the JSON first changes key order and whitespace, and the signature will
 * never match again — the single most common way this check is broken.
 */
export async function verifyWebhookSignature({
  rawBody,
  signature,
  secret,
}: {
  rawBody: string;
  signature: string | null;
  secret: string;
}): Promise<boolean> {
  if (!signature) return false;
  const expected = await hmacSha256Hex(secret, rawBody);
  return timingSafeEqual(expected, signature);
}

/**
 * Verifies a Razorpay Checkout callback signature.
 *
 * Signed over `order_id|payment_id` with the API key secret — a different
 * payload and a different secret from the webhook, which is easy to conflate.
 */
export async function verifyPaymentSignature({
  orderId,
  paymentId,
  signature,
  keySecret,
}: {
  orderId: string;
  paymentId: string;
  signature: string;
  keySecret: string;
}): Promise<boolean> {
  const expected = await hmacSha256Hex(keySecret, `${orderId}|${paymentId}`);
  return timingSafeEqual(expected, signature);
}
