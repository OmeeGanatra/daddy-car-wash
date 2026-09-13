/**
 * Stands in for Next's `server-only`, which only resolves inside Next's
 * bundler.
 *
 * The guard it provides is a build-time one — importing a server module from
 * a client component fails `next build` — and that check still runs in CI.
 * Aliasing it here lets the same modules be unit tested without weakening it.
 */
export {};
