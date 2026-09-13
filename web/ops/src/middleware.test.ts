import { describe, expect, it } from "vitest";

import { config, middleware } from "./middleware";

/**
 * The only thing standing between an unauthenticated request and every
 * customer's address.
 *
 * A redirect here rather than a check inside each page, because a page that
 * guards itself is a page somebody adds later without the guard — so the one
 * guard that does exist is worth holding in place.
 */

/** A request shaped the way the middleware reads one. */
function request(pathname: string, { signedIn = false } = {}) {
  const url = new URL(`https://ops.example${pathname}`);
  return {
    nextUrl: { pathname, clone: () => new URL(url) },
    cookies: { has: (name: string) => signedIn && name === "dcw_ops_session" },
  } as unknown as Parameters<typeof middleware>[0];
}

function destinationOf(response: Response): string | null {
  const location = response.headers.get("location");
  return location === null ? null : new URL(location).pathname;
}

describe("an unauthenticated request", () => {
  it("is sent to the login page", () => {
    expect(destinationOf(middleware(request("/")))).toBe("/login");
  });

  it("is sent there from anywhere, not just the root", () => {
    // Every one of these renders something that costs money to get wrong.
    for (const path of [
      "/bookings",
      "/bookings/abc-123",
      "/refunds",
      "/payouts",
      "/config",
      "/customers/xyz",
    ]) {
      expect(destinationOf(middleware(request(path))), path).toBe("/login");
    }
  });

  it("is left alone on the login page itself", () => {
    // Redirecting /login to /login is a loop.
    expect(destinationOf(middleware(request("/login")))).toBeNull();
  });
});

describe("a signed-in request", () => {
  it("passes through", () => {
    expect(
      destinationOf(middleware(request("/bookings", { signedIn: true }))),
    ).toBeNull();
  });

  it("is bounced off the login page", () => {
    expect(
      destinationOf(middleware(request("/login", { signedIn: true }))),
    ).toBe("/");
  });
});

describe("what the matcher covers", () => {
  /// Next only calls the middleware for paths the matcher admits, so a hole
  /// here is a hole in the guard above regardless of what that code says.
  /// Anchored, because that is how Next applies a matcher. Unanchored it
  /// matches a substring, and every static path "passes".
  const matcher = new RegExp(`^${config.matcher[0]}$`);

  it("admits every page of the console", () => {
    for (const path of ["/", "/bookings", "/refunds", "/customers/xyz"]) {
      expect(matcher.test(path), path).toBe(true);
    }
  });

  it("skips the static assets, which carry nothing", () => {
    for (const path of [
      "/_next/static/chunk.js",
      "/_next/image",
      "/favicon.ico",
      "/logo.svg",
    ]) {
      expect(matcher.test(path), path).toBe(false);
    }
  });
});
