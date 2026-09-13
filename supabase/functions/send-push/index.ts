import { createClient } from "jsr:@supabase/supabase-js@2";
import { fail, json, log, requireEnv } from "../_shared/http.ts";
import { checkRateLimit, tooManyRequests } from "../_shared/rate_limit.ts";
import {
  buildMessage,
  isDeadToken,
  type Notification,
  type Template,
} from "../_shared/push.ts";

/**
 * Drains the queued notifications and sends them through FCM.
 *
 * Pull rather than push: pg_cron wakes this function and it reads the queue
 * itself. The alternative — the database posting each notification as it is
 * created — would put the FCM service account inside Postgres, and a database
 * that can send push notifications is a database whose compromise sends push
 * notifications.
 *
 * Invoked with the scheduler's shared secret, not a user's token.
 */

const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
const BATCH = 200;

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return fail("method_not_allowed", "POST only", 405);
  }

  // A constant-time compare is not needed here: the secret is compared once
  // per cron tick, and an attacker who could time that could simply call the
  // function repeatedly, which does nothing they could not do by waiting.
  if (req.headers.get("x-scheduler-secret") !== requireEnv("SCHEDULER_SECRET")) {
    return fail("unauthenticated", "Bad scheduler secret", 401);
  }

  // The scheduler secret is the real gate; this bounds what a leaked secret
  // could do. Twice a minute is double what the cron sends, so a legitimate
  // overlap between a slow run and the next tick is never refused.
  const verdict = await checkRateLimit(req, {
    bucket: "send-push",
    perUser: 4,
    perIp: 4,
  });
  if (!verdict.allowed) {
    log("warn", "rate_limited", { bucket: "send-push" });
    return tooManyRequests(verdict);
  }

  // service_role: this reads other people's notifications and their device
  // tokens by design, which no user's token may do.
  const supabase = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
  );

  const { data: queued, error } = await supabase
    .from("notifications")
    .select("id, user_id, booking_id, template_key, payload")
    .eq("status", "queued")
    .eq("channel", "push")
    .order("created_at", { ascending: true })
    .limit(BATCH);

  if (error) {
    log("error", "queue_read_failed", { message: error.message });
    return fail("queue_read_failed", error.message, 500);
  }
  if (!queued || queued.length === 0) {
    return json({ sent: 0, failed: 0 });
  }

  const { data: templateRows } = await supabase
    .from("notification_templates")
    .select(
      "key, title_en, body_en, title_hi, body_hi, deep_link, priority, category",
    );
  const templates = new Map<string, Template>(
    (templateRows ?? []).map((t) => [t.key as string, t as Template]),
  );

  const { data: tokenRows } = await supabase
    .from("device_tokens")
    .select("user_id, token, locale")
    .eq("is_valid", true)
    .in("user_id", [...new Set(queued.map((n) => n.user_id as string))]);

  // Each device carries its own language, so one person's Hindi phone and
  // English tablet both get something they can read.
  const tokensByUser = new Map<string, { token: string; locale: string }[]>();
  for (const row of tokenRows ?? []) {
    const list = tokensByUser.get(row.user_id as string) ?? [];
    list.push({
      token: row.token as string,
      locale: (row.locale as string) ?? "en",
    });
    tokensByUser.set(row.user_id as string, list);
  }

  // Closed over `supabase` rather than taking it as a parameter: the client's
  // generic type is inferred from createClient and spelling it out in a
  // signature pins a shape that changes with every supabase-js release.
  const settle = async (
    id: string,
    status: "sent" | "delivered" | "failed",
    settleError: string | null,
  ): Promise<void> => {
    await supabase
      .from("notifications")
      .update({
        status,
        sent_at: status === "failed" ? null : new Date().toISOString(),
        error: settleError,
      })
      .eq("id", id);
  };

  const accessToken = await mintAccessToken();
  const projectId = requireEnv("FCM_PROJECT_ID");

  let sent = 0;
  let failed = 0;
  const deadTokens: string[] = [];

  for (const row of queued) {
    const notification = row as unknown as Notification;
    const template = templates.get(notification.template_key);
    const tokens = tokensByUser.get(notification.user_id) ?? [];

    if (!template) {
      // The template was deactivated between queueing and sending. Not an
      // error worth retrying, and not something to leave queued forever.
      await settle(notification.id, "failed", "unknown template");
      failed++;
      continue;
    }
    if (tokens.length === 0) {
      // Nothing to send to. Marked delivered rather than failed: the message
      // is not owed to anyone, and a permanently failing row would show up in
      // every alert.
      await settle(notification.id, "delivered", null);
      continue;
    }

    let anyDelivered = false;
    let lastError: string | null = null;

    for (const device of tokens) {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: buildMessage(
              device.token,
              template,
              notification,
              device.locale,
            ),
          }),
        },
      );

      if (response.ok) {
        anyDelivered = true;
        continue;
      }

      const body = await response.json().catch(() => ({}));
      const code = body?.error?.details?.[0]?.errorCode ?? body?.error?.status;
      lastError = `${response.status} ${code ?? "unknown"}`;
      if (isDeadToken(response.status, code)) deadTokens.push(device.token);
      log("warn", "push_failed", {
        notification_id: notification.id,
        status: response.status,
        code,
      });
    }

    if (anyDelivered) {
      await settle(notification.id, "sent", null);
      sent++;
    } else {
      await settle(notification.id, "failed", lastError);
      failed++;
    }
  }

  // One statement rather than one per token: a user with three dead tokens
  // should not cost three round trips.
  if (deadTokens.length > 0) {
    await supabase
      .from("device_tokens")
      .update({ is_valid: false })
      .in("token", deadTokens);
  }

  log("info", "push_batch", { sent, failed, dead_tokens: deadTokens.length });
  return json({ sent, failed, dead_tokens: deadTokens.length });
});

/**
 * Exchanges the service account key for an OAuth access token.
 *
 * FCM's legacy server key was retired; v1 needs a signed JWT. The key lives in
 * an Edge Function secret and is never read by anything else — not the apps,
 * not Postgres.
 */
async function mintAccessToken(): Promise<string> {
  const credentials = JSON.parse(requireEnv("FCM_SERVICE_ACCOUNT")) as {
    client_email: string;
    private_key: string;
  };

  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: credentials.client_email,
    scope: FCM_SCOPE,
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const unsigned = `${base64Url(JSON.stringify(header))}.${
    base64Url(JSON.stringify(claims))
  }`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(credentials.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );

  const assertion = `${unsigned}.${base64UrlBytes(new Uint8Array(signature))}`;
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  if (!response.ok) {
    throw new Error(`Token exchange failed: ${response.status}`);
  }
  const token = await response.json() as { access_token: string };
  return token.access_token;
}

function base64Url(value: string): string {
  return base64UrlBytes(new TextEncoder().encode(value));
}

function base64UrlBytes(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");
}

/**
 * Strips the PEM armour and decodes the body.
 *
 * Returns an ArrayBuffer rather than a Uint8Array: importKey wants a
 * BufferSource, and a Uint8Array over an ArrayBufferLike does not satisfy it
 * under the current lib types.
 */
function pemToBytes(pem: string): ArrayBuffer {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const bytes = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return bytes.buffer as ArrayBuffer;
}
