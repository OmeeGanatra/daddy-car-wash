/**
 * Deleting a person's Firebase sign-in when they delete their account.
 *
 * `delete_my_account` removes everything Postgres holds about them, but the
 * phone number they signed in with lives in Firebase Authentication too, and
 * only an admin credential can delete another user there. The API's service
 * account is that credential, so the gateway does it the moment the database
 * call succeeds — the app makes one call and cannot forget the second (D155).
 */

import type { AccessToken } from "./google.ts";

export interface FirebaseAccounts {
  /** Deletes the sign-in with this Firebase uid. Gone already is success. */
  remove(uid: string): Promise<void>;
}

/** Firebase Authentication's admin API, as the container's service account. */
export function identityToolkitAccounts(
  projectId: string,
  accessToken: AccessToken,
): FirebaseAccounts {
  return {
    async remove(uid) {
      const response = await fetch(
        `https://identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:delete`,
        {
          method: "POST",
          headers: {
            authorization: `Bearer ${await accessToken()}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({ localId: uid }),
        },
      );
      if (response.ok) {
        await response.body?.cancel();
        return;
      }
      const text = await response.text();
      // Deleting twice — a retried request — finds nobody, which is the point.
      if (response.status === 400 && text.includes("USER_NOT_FOUND")) return;
      throw new Error(
        `Identity Toolkit ${response.status}: ${text.slice(0, 200)}`,
      );
    },
  };
}
