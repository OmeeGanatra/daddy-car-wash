import {
  assertEquals,
  assertNotEquals,
} from "jsr:@std/assert@1";
import {
  hmacSha256Hex,
  timingSafeEqual,
  verifyPaymentSignature,
  verifyWebhookSignature,
} from "./signature.ts";

const SECRET = "webhook_secret_for_tests";

Deno.test("hmacSha256Hex matches a known vector", async () => {
  // RFC 4231 test case 1: key of 20 0x0b bytes, data "Hi There".
  const key = "\x0b".repeat(20);
  assertEquals(
    await hmacSha256Hex(key, "Hi There"),
    "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7",
  );
});

Deno.test("a genuine signature verifies", async () => {
  const body = JSON.stringify({ event: "payment.captured", id: "pay_1" });
  const signature = await hmacSha256Hex(SECRET, body);
  assertEquals(
    await verifyWebhookSignature({ rawBody: body, signature, secret: SECRET }),
    true,
  );
});

Deno.test("a tampered body is rejected", async () => {
  const body = JSON.stringify({ amount: 100 });
  const signature = await hmacSha256Hex(SECRET, body);
  const tampered = JSON.stringify({ amount: 1 });
  assertEquals(
    await verifyWebhookSignature({
      rawBody: tampered,
      signature,
      secret: SECRET,
    }),
    false,
  );
});

Deno.test("the wrong secret is rejected", async () => {
  const body = JSON.stringify({ event: "payment.captured" });
  const signature = await hmacSha256Hex("someone_elses_secret", body);
  assertEquals(
    await verifyWebhookSignature({ rawBody: body, signature, secret: SECRET }),
    false,
  );
});

Deno.test("a missing signature header is rejected", async () => {
  assertEquals(
    await verifyWebhookSignature({
      rawBody: "{}",
      signature: null,
      secret: SECRET,
    }),
    false,
  );
});

Deno.test("re-serialised JSON does NOT verify", async () => {
  // The most common way this check gets broken: parsing the body and
  // re-stringifying it before verifying. JS preserves key insertion order, so
  // the difference that actually bites is whitespace — and one byte is
  // enough.
  const raw = '{ "event": "payment.captured", "amount": 100 }';
  const signature = await hmacSha256Hex(SECRET, raw);
  const reserialised = JSON.stringify(JSON.parse(raw));

  assertNotEquals(raw, reserialised);
  assertEquals(
    await verifyWebhookSignature({
      rawBody: reserialised,
      signature,
      secret: SECRET,
    }),
    false,
  );
  assertEquals(
    await verifyWebhookSignature({ rawBody: raw, signature, secret: SECRET }),
    true,
  );
});

Deno.test("timingSafeEqual is correct for equal and unequal input", () => {
  assertEquals(timingSafeEqual("abc", "abc"), true);
  assertEquals(timingSafeEqual("abc", "abd"), false);
  assertEquals(timingSafeEqual("abc", "abcd"), false);
  assertEquals(timingSafeEqual("", ""), true);
});

Deno.test("checkout callback signature covers order|payment", async () => {
  const keySecret = "api_key_secret";
  const signature = await hmacSha256Hex(keySecret, "order_9|pay_9");

  assertEquals(
    await verifyPaymentSignature({
      orderId: "order_9",
      paymentId: "pay_9",
      signature,
      keySecret,
    }),
    true,
  );

  // A signature for a different payment on the same order must not pass.
  assertEquals(
    await verifyPaymentSignature({
      orderId: "order_9",
      paymentId: "pay_OTHER",
      signature,
      keySecret,
    }),
    false,
  );
});

Deno.test("the webhook secret and the API key secret are not interchangeable",
  async () => {
    // Conflating them is easy and would silently reject every real webhook.
    const body = '{"event":"payment.captured"}';
    const signature = await hmacSha256Hex("api_key_secret", body);
    assertEquals(
      await verifyWebhookSignature({
        rawBody: body,
        signature,
        secret: "webhook_secret",
      }),
      false,
    );
  });
