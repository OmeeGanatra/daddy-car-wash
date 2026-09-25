/**
 * Sending what Postgres has queued: the push half of the notifications outbox.
 *
 * Postgres decides who is told what — a booking moves, a trigger queues a row
 * in `notifications` — and never talks to FCM itself: a database that can send
 * push notifications is a database whose compromise sends them (D067). Cloud
 * Scheduler calls POST /internal/push every minute and this drains the queue.
 *
 * Ported from the send-push Edge Function when push moved off Supabase. The
 * decisions it carries are that function's: every device of the person gets
 * the message in its own language; a template that vanished fails the row
 * rather than leaving it queued forever; a person with no device is
 * "delivered", not failed; and only FCM's two dead-token answers retire a
 * token. See DECISIONS.md D151.
 */

import type { AccessToken } from "./google.ts";
import {
  buildMessage,
  isDeadToken,
  type Notification,
  type Template,
} from "./push.ts";

/** One device the person can be reached on, and the language it reads. */
export interface Device {
  token: string;
  locale: string;
}

export type Settlement = "sent" | "delivered" | "failed";

/** The queue and what it needs to be read and settled. */
export interface PushQueue {
  queued(limit: number): Promise<Notification[]>;
  templates(): Promise<Map<string, Template>>;
  devices(userIds: string[]): Promise<Map<string, Device[]>>;
  settle(id: string, status: Settlement, error: string | null): Promise<void>;
  retire(tokens: string[]): Promise<void>;
}

export type FcmResult =
  | { ok: true }
  | { ok: false; status: number; code?: string };

export interface Fcm {
  send(message: Record<string, unknown>): Promise<FcmResult>;
}

export interface DrainResult {
  sent: number;
  delivered: number;
  failed: number;
  dead_tokens: number;
}

export async function drain(
  queue: PushQueue,
  fcm: Fcm,
  batch = 200,
): Promise<DrainResult> {
  const result: DrainResult = {
    sent: 0,
    delivered: 0,
    failed: 0,
    dead_tokens: 0,
  };
  const queued = await queue.queued(batch);
  if (queued.length === 0) return result;

  const templates = await queue.templates();
  const devices = await queue.devices([
    ...new Set(queued.map((n) => n.user_id)),
  ]);
  const dead = new Set<string>();

  for (const notification of queued) {
    const template = templates.get(notification.template_key);
    const targets = devices.get(notification.user_id) ?? [];

    if (!template) {
      await queue.settle(notification.id, "failed", "unknown template");
      result.failed++;
      continue;
    }
    if (targets.length === 0) {
      // Owed to nobody. A permanently failing row would alert forever.
      await queue.settle(notification.id, "delivered", null);
      result.delivered++;
      continue;
    }

    let reached = false;
    let lastError: string | null = null;
    for (const device of targets) {
      const answer = await fcm.send(
        buildMessage(device.token, template, notification, device.locale),
      );
      if (answer.ok) {
        reached = true;
        continue;
      }
      lastError = `${answer.status} ${answer.code ?? "unknown"}`;
      if (isDeadToken(answer.status, answer.code)) dead.add(device.token);
      log("warn", "push.failed", {
        notification_id: notification.id,
        status: answer.status,
        code: answer.code,
      });
    }

    if (reached) {
      await queue.settle(notification.id, "sent", null);
      result.sent++;
    } else {
      await queue.settle(notification.id, "failed", lastError);
      result.failed++;
    }
  }

  if (dead.size > 0) await queue.retire([...dead]);
  result.dead_tokens = dead.size;
  log("info", "push.batch", { ...result });
  return result;
}

/**
 * The queue, read and written through PostgREST as service_role — which reads
 * everyone's notifications and device tokens by design, as no person may.
 */
export function postgrestQueue(
  upstream: string,
  serviceToken: () => Promise<string>,
): PushQueue {
  async function call(path: string, init: RequestInit = {}): Promise<Response> {
    const response = await fetch(new URL(path, upstream), {
      ...init,
      headers: {
        authorization: `Bearer ${await serviceToken()}`,
        "content-type": "application/json",
        accept: "application/json",
        ...init.headers,
      },
    });
    if (!response.ok) {
      throw new Error(
        `PostgREST ${response.status} on ${path}: ${await response.text()}`,
      );
    }
    return response;
  }

  // PostgREST's in() list, each value quoted: FCM tokens carry colons.
  const inList = (values: string[]) =>
    `in.(${values.map((v) => `"${v.replaceAll('"', "")}"`).join(",")})`;

  return {
    async queued(limit) {
      const query = new URLSearchParams({
        select: "id,user_id,booking_id,template_key,payload",
        status: "eq.queued",
        channel: "eq.push",
        order: "created_at.asc",
        limit: String(limit),
      });
      return await (await call(`/notifications?${query}`)).json();
    },
    async templates() {
      const query = new URLSearchParams({
        select:
          "key,title_en,body_en,title_hi,body_hi,deep_link,priority,category",
      });
      const rows: Template[] =
        await (await call(`/notification_templates?${query}`)).json();
      return new Map(rows.map((t) => [t.key, t]));
    },
    async devices(userIds) {
      const query = new URLSearchParams({
        select: "user_id,token,locale",
        is_valid: "is.true",
        user_id: inList(userIds),
      });
      const rows: { user_id: string; token: string; locale: string | null }[] =
        await (await call(`/device_tokens?${query}`)).json();
      const byUser = new Map<string, Device[]>();
      for (const row of rows) {
        const list = byUser.get(row.user_id) ?? [];
        list.push({ token: row.token, locale: row.locale ?? "en" });
        byUser.set(row.user_id, list);
      }
      return byUser;
    },
    async settle(id, status, error) {
      await call(`/notifications?id=eq.${encodeURIComponent(id)}`, {
        method: "PATCH",
        body: JSON.stringify({
          status,
          sent_at: status === "failed" ? null : new Date().toISOString(),
          error,
        }),
      });
    },
    async retire(tokens) {
      // One statement for the lot: three dead tokens are not three round trips.
      await call(`/device_tokens?token=${encodeURIComponent(inList(tokens))}`, {
        method: "PATCH",
        body: JSON.stringify({ is_valid: false }),
      });
    },
  };
}

/**
 * FCM's v1 API, as the container's service account: the metadata server's
 * token carries the cloud-platform scope, which FCM accepts, so there is no
 * Firebase key anywhere.
 */
export function fcmV1(projectId: string, accessToken: AccessToken): Fcm {
  return {
    async send(message) {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: "POST",
          headers: {
            authorization: `Bearer ${await accessToken()}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({ message }),
        },
      );
      if (response.ok) {
        await response.body?.cancel();
        return { ok: true };
      }
      const body = await response.json().catch(() => ({}));
      return {
        ok: false,
        status: response.status,
        code: body?.error?.details?.[0]?.errorCode ?? body?.error?.status,
      };
    },
  };
}

function log(
  severity: "info" | "warn" | "error",
  event: string,
  fields: Record<string, unknown>,
) {
  console.log(
    JSON.stringify({ severity: severity.toUpperCase(), event, ...fields }),
  );
}
