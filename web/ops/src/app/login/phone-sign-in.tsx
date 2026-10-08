"use client";

import {
  RecaptchaVerifier,
  signInWithPhoneNumber,
  type ConfirmationResult,
} from "firebase/auth";
import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { startSession } from "@/lib/auth/actions";
import { explainSignInFailure } from "@/lib/auth/sign-in-errors";
import { firebaseAuth } from "@/lib/firebase/client";

/**
 * Sign-in with a mobile number and a one-time code — the same Firebase phone
 * sign-in the apps use, so an admin is a person with a number, made an admin
 * in the database by tools/make-admin.sh (D158).
 */
export function PhoneSignIn() {
  const router = useRouter();
  const [phone, setPhone] = useState("");
  const [code, setCode] = useState("");
  const [sent, setSent] = useState<ConfirmationResult | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const verifier = useRef<RecaptchaVerifier | null>(null);

  async function sendCode(event: React.FormEvent) {
    event.preventDefault();
    const digits = phone.replace(/\D/g, "").slice(-10);
    if (!/^[6-9]\d{9}$/.test(digits)) {
      setError("Enter a 10-digit Indian mobile number.");
      return;
    }
    setBusy(true);
    setError(null);
    try {
      const auth = firebaseAuth();
      verifier.current ??= new RecaptchaVerifier(auth, "recaptcha", {
        size: "invisible",
      });
      setSent(await signInWithPhoneNumber(auth, `+91${digits}`, verifier.current));
    } catch {
      setError("The code could not be sent. Check the number and try again.");
      verifier.current?.clear();
      verifier.current = null;
    } finally {
      setBusy(false);
    }
  }

  async function confirm(event: React.FormEvent) {
    event.preventDefault();
    if (!sent) return;
    setBusy(true);
    setError(null);
    try {
      const credential = await sent.confirm(code.trim());
      const outcome = await startSession(await credential.user.getIdToken());
      if (outcome.ok) {
        router.replace("/");
        router.refresh();
        return;
      }
      await firebaseAuth().signOut();
      setSent(null);
      setCode("");
      setError(outcome.message);
    } catch (error) {
      const text = explainSignInFailure(error, "That code is not right, or it has expired.");
      if (text) setError(text);
    } finally {
      setBusy(false);
    }
  }

  const input =
    "mt-1 w-full rounded-md border border-warm-300 bg-white px-3 py-2.5 text-sm dark:border-navy-600 dark:bg-navy-900";
  const button =
    "mt-4 w-full rounded-md bg-navy-800 px-4 py-3 text-sm font-semibold text-white disabled:opacity-50 dark:bg-cyan-500 dark:text-navy-900";

  return (
    <div className="mt-6">
      {sent ? (
        <form onSubmit={confirm}>
          <label className="text-sm font-medium" htmlFor="code">
            Code sent to +91 {phone.replace(/\D/g, "").slice(-10)}
          </label>
          <input
            id="code"
            className={input}
            inputMode="numeric"
            autoComplete="one-time-code"
            maxLength={6}
            value={code}
            onChange={(e) => setCode(e.target.value)}
            autoFocus
          />
          <button type="submit" className={button} disabled={busy || code.trim().length < 6}>
            {busy ? "Checking…" : "Sign in"}
          </button>
          <button
            type="button"
            className="mt-3 w-full text-sm text-warm-600 dark:text-navy-200"
            onClick={() => {
              setSent(null);
              setCode("");
            }}
          >
            Use a different number
          </button>
        </form>
      ) : (
        <form onSubmit={sendCode}>
          <label className="text-sm font-medium" htmlFor="phone">
            Mobile number
          </label>
          <div className="flex items-center gap-2">
            <span className="mt-1 text-sm text-warm-600 dark:text-navy-200">+91</span>
            <input
              id="phone"
              className={input}
              inputMode="tel"
              autoComplete="tel-national"
              placeholder="98765 43210"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              autoFocus
            />
          </div>
          <button type="submit" className={button} disabled={busy}>
            {busy ? "Sending…" : "Send code"}
          </button>
        </form>
      )}
      {error && (
        <p role="alert" className="mt-3 text-sm text-red-600">
          {error}
        </p>
      )}
      <div id="recaptcha" />
    </div>
  );
}
