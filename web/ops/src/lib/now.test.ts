import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { isoDaysAgo, requestNow, todayIst } from "./now";

/**
 * "Today" is the filter on half the console's screens, and it has to mean the
 * operator's today. India is UTC+5:30, so for five and a half hours every
 * evening the UTC date and the Indian date disagree — which is exactly when
 * somebody is closing the day's collections.
 */

beforeEach(() => vi.useFakeTimers());
afterEach(() => vi.useRealTimers());

describe("today, in IST", () => {
  it("is still today late in the Indian evening", async () => {
    // 22:00 IST on the 14th is 16:30 UTC on the 14th. Easy case.
    vi.setSystemTime(new Date("2026-09-14T16:30:00Z"));
    await expect(todayIst()).resolves.toBe("2026-09-14");
  });

  it("is tomorrow once IST has rolled over and UTC has not", async () => {
    // 19:00 UTC on the 14th is 00:30 IST on the 15th. An operator looking at
    // their screen at half past midnight is looking at the 15th, and a report
    // keyed on the UTC date would hand them the 14th.
    vi.setSystemTime(new Date("2026-09-14T19:00:00Z"));
    await expect(todayIst()).resolves.toBe("2026-09-15");
  });

  it("is still yesterday in the small hours of UTC", async () => {
    // 02:00 UTC on the 15th is 07:30 IST the same day.
    vi.setSystemTime(new Date("2026-09-15T02:00:00Z"));
    await expect(todayIst()).resolves.toBe("2026-09-15");
  });

  it("is written the way a date filter wants it", async () => {
    // ISO order, zero padded. `en-CA` is the locale that produces it; the
    // alternative is an en-GB string Postgres will not take.
    vi.setSystemTime(new Date("2026-01-05T06:00:00Z"));
    await expect(todayIst()).resolves.toMatch(/^\d{4}-\d{2}-\d{2}$/);
    await expect(todayIst()).resolves.toBe("2026-01-05");
  });
});

describe("counting back", () => {
  it("lands the same clock time, whole days earlier", async () => {
    vi.setSystemTime(new Date("2026-09-14T09:30:00Z"));

    await expect(isoDaysAgo(7)).resolves.toBe("2026-09-07T09:30:00.000Z");
  });

  it("takes zero days as now", async () => {
    vi.setSystemTime(new Date("2026-09-14T09:30:00Z"));

    await expect(isoDaysAgo(0)).resolves.toBe("2026-09-14T09:30:00.000Z");
  });

  it("crosses a month boundary", async () => {
    vi.setSystemTime(new Date("2026-03-02T09:30:00Z"));

    await expect(isoDaysAgo(3)).resolves.toBe("2026-02-27T09:30:00.000Z");
  });
});

describe("the request's clock", () => {
  it("is read once and answers the same thing to every caller", async () => {
    // The point of the async boundary: a component reading Date.now() in two
    // branches gets two answers, and a row can end up on the wrong side of a
    // "before the slot?" comparison because of it.
    vi.setSystemTime(new Date("2026-09-14T09:30:00Z"));

    expect(await requestNow()).toBe(await requestNow());
  });
});
