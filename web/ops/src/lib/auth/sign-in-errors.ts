import { FirebaseError } from "firebase/app";

/** Firebase's answers that mean the person typed something wrong. */
const WRONG_CREDENTIALS = new Set([
  "auth/invalid-credential",
  "auth/wrong-password",
  "auth/user-not-found",
  "auth/invalid-email",
  "auth/invalid-login-credentials",
  "auth/invalid-verification-code",
  "auth/code-expired",
]);

/**
 * What to tell an admin when sign-in fails.
 *
 * A page loaded before a deploy calls a server action the new deployment does
 * not have; Next.js answers "Failed to find Server Action". That is not the
 * admin's fault and a reload fixes it, so the page reloads itself rather than
 * claiming the password was wrong (D160).
 */
export function explainSignInFailure(
  error: unknown,
  wrongMessage: string,
): string | null {
  if (error instanceof FirebaseError) {
    // The code goes on the end, so a report of "it says wrong" says which.
    if (WRONG_CREDENTIALS.has(error.code)) return `${wrongMessage} (${error.code})`;
    if (error.code === "auth/too-many-requests") {
      return "Too many attempts. Wait a few minutes and try again.";
    }
    if (error.code === "auth/operation-not-allowed") {
      return "This sign-in method is not turned on for WASHIT yet.";
    }
    if (error.code === "auth/network-request-failed") {
      return "No connection. Check your internet and try again.";
    }
  }
  if (String(error).includes("Server Action")) {
    window.location.reload();
    return null;
  }
  const code = error instanceof FirebaseError ? ` (${error.code})` : "";
  return `Something went wrong. Reload the page and try again.${code}`;
}
