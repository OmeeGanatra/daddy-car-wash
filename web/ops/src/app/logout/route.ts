import { redirect } from "next/navigation";
import { clearSession } from "@/lib/auth/session";

/**
 * Signs out.
 *
 * A route rather than a server action so it works from a plain link, which
 * matters for a console someone may reach in a state where React has not
 * hydrated. POST would be tidier against CSRF; the worst a forged request can
 * do here is sign an admin out, which is not an attack worth defending.
 */
export async function GET() {
  await clearSession();
  redirect("/login");
}
