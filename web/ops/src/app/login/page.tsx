import { redirect } from "next/navigation";
import { SignInChoice } from "@/app/login/sign-in-choice";
import { firebaseConfigured } from "@/lib/firebase/client";
import {
  devSignInAllowed,
  mintDevToken,
  readSession,
  writeSession,
} from "@/lib/auth/session";

/**
 * Admin sign-in.
 *
 * The same Firebase phone sign-in the apps use, against the live API: no admin
 * password exists to leak, and access is revoked by taking the admin role off
 * the profile (D158). The local button below exists so the console is
 * exercisable against a seeded database, and is compiled out of any build
 * whose flavour is not `dev`.
 */

const SEEDED_ADMIN_UID = "fb_seed_admin_000000000";

export default async function LoginPage() {
  if (await readSession()) redirect("/");

  async function signInLocally() {
    "use server";
    if (!devSignInAllowed()) {
      throw new Error("Local sign-in is not available in this environment.");
    }
    await writeSession(mintDevToken(SEEDED_ADMIN_UID));
    redirect("/");
  }

  return (
    <main className="flex min-h-screen items-center justify-center p-8">
      <div
        className="w-full max-w-sm rounded-xl border border-warm-200 bg-white p-8
                   dark:border-navy-700 dark:bg-navy-800"
      >
        <h1 className="text-2xl font-bold tracking-tight">WASHIT</h1>
        <p className="mt-1 text-sm text-warm-600 dark:text-navy-200">
          Operations console
        </p>

        {firebaseConfigured && <SignInChoice />}

        <p className="mt-4 text-xs text-warm-400">
          Restricted to WASHIT accounts.
        </p>

        {devSignInAllowed() && (
          <form action={signInLocally} className="mt-6 border-t border-warm-200 pt-6 dark:border-navy-700">
            <button
              type="submit"
              className="w-full rounded-md border border-warm-300 px-4 py-2.5
                         text-sm font-medium hover:bg-warm-100
                         dark:border-navy-600 dark:hover:bg-navy-700"
            >
              Continue as local admin
            </button>
            <p className="mt-2 text-xs text-warm-400">
              Development only. Signs in as the seeded ops account against the
              local stack.
            </p>
          </form>
        )}
      </div>
    </main>
  );
}
