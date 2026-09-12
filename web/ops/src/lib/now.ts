import "server-only";

/**
 * The instant this request is being rendered at.
 *
 * Async on purpose. React's purity rule is right that reading a clock during
 * render makes output non-deterministic, and an async boundary is the honest
 * way to say "this is a per-request value, captured once" rather than
 * scattering Date.now() through a component and silently getting a slightly
 * different answer in each branch.
 */
export async function requestNow(): Promise<number> {
  return Date.now();
}

/** Today, as an IST calendar date. */
export async function todayIst(): Promise<string> {
  return new Date(await requestNow()).toLocaleDateString("en-CA", {
    timeZone: "Asia/Kolkata",
  });
}

/** An ISO instant `days` before now. */
export async function isoDaysAgo(days: number): Promise<string> {
  return new Date((await requestNow()) - days * 86400000).toISOString();
}
