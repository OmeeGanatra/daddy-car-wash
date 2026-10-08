"use client";

import { onIdTokenChanged } from "firebase/auth";
import { useEffect } from "react";
import { refreshSession } from "@/lib/auth/actions";
import { firebaseAuth, firebaseConfigured } from "@/lib/firebase/client";

/**
 * Keeps the session cookie holding a current token.
 *
 * Firebase replaces its ID token every hour while a tab is open; each new one
 * goes to the cookie, so an admin who leaves the console open is not signed out
 * mid-afternoon. A closed tab stops refreshing, the cookie lapses with its
 * token, and the next visit asks them to sign in again (D158).
 */
export function SessionKeeper() {
  useEffect(() => {
    if (!firebaseConfigured) return;
    return onIdTokenChanged(firebaseAuth(), async (user) => {
      if (user) await refreshSession(await user.getIdToken());
    });
  }, []);
  return null;
}
