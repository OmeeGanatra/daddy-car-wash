import { assertEquals } from "jsr:@std/assert@1";
import { callerIp, callerSubject, tooManyRequests } from "./rate_limit.ts";

function request(headers: Record<string, string>): Request {
  return new Request("https://example.test/fn", { method: "POST", headers });
}

function bearer(claims: Record<string, unknown>): string {
  const encode = (value: string) =>
    btoa(value).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  return `Bearer ${encode("{}")}.${encode(JSON.stringify(claims))}.sig`;
}

Deno.test("the leftmost forwarded address is the one the edge saw", () => {
  // The rest of the list is client-supplied and forgeable, so keying on it
  // would let a caller mint a fresh bucket per request.
  assertEquals(
    callerIp(request({ "x-forwarded-for": "203.0.113.7, 10.0.0.1, 10.0.0.2" })),
    "203.0.113.7",
  );
});

Deno.test("a single forwarded address works", () => {
  assertEquals(callerIp(request({ "x-forwarded-for": "203.0.113.7" })), "203.0.113.7");
});

Deno.test("an unidentifiable caller is still keyed", () => {
  // Not waved through. "unknown" is one crowded bucket, which is the point.
  assertEquals(callerIp(request({})), "unknown");
});

Deno.test("the subject comes from the token", () => {
  assertEquals(
    callerSubject(request({ Authorization: bearer({ sub: "fb_abc" }) })),
    "fb_abc",
  );
});

Deno.test("a missing or malformed token buckets as anonymous", () => {
  assertEquals(callerSubject(request({})), "anonymous");
  assertEquals(callerSubject(request({ Authorization: "Bearer nonsense" })), "anonymous");
  assertEquals(callerSubject(request({ Authorization: "Basic abc" })), "anonymous");
  assertEquals(
    callerSubject(request({ Authorization: bearer({ nosub: 1 }) })),
    "anonymous",
  );
});

Deno.test("a refusal carries Retry-After and says nothing else", () => {
  const response = tooManyRequests({ allowed: false, retryAfterSeconds: 42, exhausted: "ip" });
  assertEquals(response.status, 429);
  assertEquals(response.headers.get("Retry-After"), "42");
});

Deno.test("the refusal does not leak which limit was hit", async () => {
  // Telling an attacker whether to rotate accounts or addresses is telling
  // them how to get around it.
  const body = await tooManyRequests({
    allowed: false,
    retryAfterSeconds: 5,
    exhausted: "user",
  }).json();
  assertEquals(JSON.stringify(body).includes("user"), false);
  assertEquals(JSON.stringify(body).includes("ip"), false);
});
