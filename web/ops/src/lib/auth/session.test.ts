import { createHmac } from "node:crypto";
import { afterEach, describe, expect, it, vi } from "vitest";

import { devSignInAllowed, mintDevToken, readSession } from "./session";

/** The cookie jar `next/headers` would otherwise reach for. */
const jar = new Map<string, string>();

vi.mock("next/headers", () => ({
  cookies: async () => ({
    get: (name: string) =>
      jar.has(name) ? { name, value: jar.get(name) } : undefined,
    set: (name: string, value: string) => jar.set(name, value),
    delete: (name: string) => jar.delete(name),
  }),
}));

const COOKIE = "dcw_ops_session";
const LOCAL_SECRET = "super-secret-jwt-token-with-at-least-32-characters-long";

function claimsOf(token: string): Record<string, unknown> {
  return JSON.parse(Buffer.from(token.split(".")[1], "base64url").toString());
}

/** A token with whatever claims a test wants, signed or not. */
function tokenWith(claims: Record<string, unknown>): string {
  const part = (value: unknown) =>
    Buffer.from(JSON.stringify(value)).toString("base64url");
  return `${part({ alg: "HS256", typ: "JWT" })}.${part(claims)}.signature`;
}

afterEach(() => {
  jar.clear();
  vi.unstubAllEnvs();
});

describe("minting a development token", () => {
  it("is shaped like the Firebase token Postgres expects", () => {
    // `app.current_user_id()` reads `sub`, and RLS reads `role`. A token
    // missing either resolves to nobody and every page renders empty.
    const claims = claimsOf(mintDevToken("fb_admin_1"));

    expect(claims.sub).toBe("fb_admin_1");
    expect(claims.role).toBe("authenticated");
    expect(claims.exp).toBeGreaterThan(Date.now() / 1000);
  });

  it("signs with the local secret Postgres verifies against", () => {
    const token = mintDevToken("fb_admin_1");
    const [header, payload, signature] = token.split(".");
    const expected = createHmac("sha256", LOCAL_SECRET)
      .update(`${header}.${payload}`)
      .digest("base64url");

    expect(signature).toBe(expected);
  });

  it("falls back when the secret is set but blank", () => {
    // This cost an afternoon. `??` does not fire on an empty string, so every
    // token was signed with "" and Postgres answered "no suitable key" —
    // which reads like a configuration problem somewhere else entirely.
    vi.stubEnv("SUPABASE_JWT_SECRET", "");
    const [header, payload, signature] = mintDevToken("fb_admin_1").split(".");

    expect(signature).toBe(
      createHmac("sha256", LOCAL_SECRET)
        .update(`${header}.${payload}`)
        .digest("base64url"),
    );
  });

  it("uses a real secret when one is configured", () => {
    vi.stubEnv("SUPABASE_JWT_SECRET", "a-real-deployed-secret");
    const [header, payload, signature] = mintDevToken("fb_admin_1").split(".");

    expect(signature).toBe(
      createHmac("sha256", "a-real-deployed-secret")
        .update(`${header}.${payload}`)
        .digest("base64url"),
    );
  });
});

describe("dev sign-in", () => {
  it("is offered only in the dev flavour", () => {
    vi.stubEnv("NEXT_PUBLIC_DCW_FLAVOR", "dev");
    expect(devSignInAllowed()).toBe(true);
  });

  it("is refused everywhere else", () => {
    // A password-free sign-in button reachable in production would be the
    // whole console handed over.
    for (const flavor of ["staging", "prod", "", undefined]) {
      vi.stubEnv("NEXT_PUBLIC_DCW_FLAVOR", flavor as string);
      expect(devSignInAllowed(), `flavor: ${flavor}`).toBe(false);
    }
  });
});

describe("reading a session", () => {
  it("returns nobody when there is no cookie", async () => {
    await expect(readSession()).resolves.toBeNull();
  });

  it("returns the subject of a live token", async () => {
    jar.set(COOKIE, mintDevToken("fb_admin_1"));

    await expect(readSession()).resolves.toMatchObject({ uid: "fb_admin_1" });
  });

  it("refuses an expired one", async () => {
    // Left unchecked, every page renders its empty state and the operator
    // sees what looks like a permissions bug rather than "sign in again".
    const past = Math.floor(Date.now() / 1000) - 60;
    jar.set(COOKIE, tokenWith({ sub: "fb_admin_1", exp: past }));

    await expect(readSession()).resolves.toBeNull();
  });

  it("accepts one that expires in a moment", async () => {
    const soon = Math.floor(Date.now() / 1000) + 60;
    jar.set(COOKIE, tokenWith({ sub: "fb_admin_1", exp: soon }));

    await expect(readSession()).resolves.toMatchObject({ uid: "fb_admin_1" });
  });

  it("refuses a token with no subject", async () => {
    jar.set(COOKIE, tokenWith({ role: "authenticated" }));

    await expect(readSession()).resolves.toBeNull();
  });

  it("refuses rubbish rather than throwing", async () => {
    // A malformed cookie is a signed-out operator, not a crashed console.
    for (const junk of ["", "not-a-token", "a.b", "a.@@@.c"]) {
      jar.set(COOKIE, junk);
      await expect(readSession(), junk).resolves.toBeNull();
    }
  });

  it("does not pretend to have verified the signature", async () => {
    // Deliberate, and the middleware says so: a forged cookie gets a console
    // shell with no data in it, because Postgres checks the signature on
    // every query. What matters is that nothing here treats `uid` as proof —
    // only `token` is ever sent onward, and it is passed through untouched.
    const forged = tokenWith({
      sub: "fb_somebody_else",
      exp: Math.floor(Date.now() / 1000) + 60,
    });
    jar.set(COOKIE, forged);

    await expect(readSession()).resolves.toEqual({
      uid: "fb_somebody_else",
      token: forged,
    });
  });
});
