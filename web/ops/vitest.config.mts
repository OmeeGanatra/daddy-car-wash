import { defineConfig } from "vitest/config";
import { fileURLToPath } from "node:url";

/**
 * The console had no tests at all, which for the surface that cancels
 * bookings and issues refunds was the largest gap in this repository.
 *
 * `.mts` rather than `.ts`: this package has no `"type": "module"`, which
 * Next relies on, so Vite would load a `.ts` config as CommonJS and warn
 * about the ESM syntax in it.
 *
 * Node rather than a browser environment: everything worth testing here is
 * either server-side (sessions, middleware, request time) or a component that
 * renders to a string. Nothing needs a DOM, and not pulling one in keeps the
 * suite fast enough to run on every commit.
 */
export default defineConfig({
  test: { environment: "node", include: ["src/**/*.test.ts?(x)"] },
  resolve: {
    alias: {
      "@": fileURLToPath(new URL("./src", import.meta.url)),
      "server-only": fileURLToPath(
        new URL("./test/server-only.ts", import.meta.url),
      ),
    },
  },
});
