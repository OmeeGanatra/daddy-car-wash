"use client";

import { sendPasswordResetEmail, signInWithEmailAndPassword } from "firebase/auth";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { startSession } from "@/lib/auth/actions";
import { explainSignInFailure } from "@/lib/auth/sign-in-errors";
import { firebaseAuth } from "@/lib/firebase/client";

/**
 * Email and password, for admins at a desk: no code to wait for. The same
 * Firebase account can also sign in by phone; tools/make-admin.sh --email
 * gives it the password (D159).
 */
export function EmailSignIn() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState<{ error: boolean; text: string } | null>(null);

  async function signIn(event: React.FormEvent) {
    event.preventDefault();
    setBusy(true);
    setNote(null);
    try {
      const credential = await signInWithEmailAndPassword(
        firebaseAuth(),
        email.trim(),
        password,
      );
      const outcome = await startSession(await credential.user.getIdToken());
      if (outcome.ok) {
        router.replace("/");
        router.refresh();
        return;
      }
      await firebaseAuth().signOut();
      setNote({ error: true, text: outcome.message });
    } catch (error) {
      const text = explainSignInFailure(error, "That email and password do not match.");
      if (text) setNote({ error: true, text });
    } finally {
      setBusy(false);
    }
  }

  async function reset() {
    if (!email.trim()) {
      setNote({ error: true, text: "Enter your email first." });
      return;
    }
    try {
      await sendPasswordResetEmail(firebaseAuth(), email.trim());
    } catch {
      // Said the same either way, so the form does not reveal who has an account.
    }
    setNote({ error: false, text: "If that email has an account, a reset link is on its way." });
  }

  const input =
    "mt-1 w-full rounded-md border border-warm-300 bg-white px-3 py-2.5 text-sm dark:border-navy-600 dark:bg-navy-900";

  return (
    <form onSubmit={signIn} className="mt-6">
      <label className="text-sm font-medium" htmlFor="email">Email</label>
      <input id="email" type="email" autoComplete="username" className={input}
        value={email} onChange={(e) => setEmail(e.target.value)} autoFocus />
      <label className="mt-3 block text-sm font-medium" htmlFor="password">Password</label>
      <input id="password" type="password" autoComplete="current-password" className={input}
        value={password} onChange={(e) => setPassword(e.target.value)} />
      <button type="submit" disabled={busy || !email || !password}
        className="mt-4 w-full rounded-md bg-navy-800 px-4 py-3 text-sm font-semibold text-white disabled:opacity-50 dark:bg-cyan-500 dark:text-navy-900">
        {busy ? "Signing in…" : "Sign in"}
      </button>
      <button type="button" onClick={reset}
        className="mt-3 w-full text-sm text-warm-600 dark:text-navy-200">
        Forgot password?
      </button>
      {note && (
        <p role={note.error ? "alert" : "status"}
          className={`mt-3 text-sm ${note.error ? "text-red-600" : "text-warm-600 dark:text-navy-200"}`}>
          {note.text}
        </p>
      )}
    </form>
  );
}
