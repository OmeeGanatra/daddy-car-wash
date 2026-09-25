/**
 * Building an FCM message from a template and a payload.
 *
 * Kept separate from the function that sends it so the parts that are easy to
 * get wrong — variable substitution, the priority mapping, what reaches a lock
 * screen — are testable without a Firebase project.
 */

/** A template row, as the database stores it. */
export interface Template {
  key: string;
  title_en: string;
  body_en: string;
  title_hi: string | null;
  body_hi: string | null;
  deep_link: string | null;
  priority: "low" | "normal" | "high" | "time_sensitive";
  category: string;
}

export interface Notification {
  id: string;
  user_id: string;
  booking_id: string | null;
  template_key: string;
  payload: Record<string, unknown>;
}

/**
 * Substitutes `{{name}}` from the payload.
 *
 * A variable with no value leaves the placeholder out rather than printing
 * "undefined" or the braces. A message that reads "Your  is booked" is poor;
 * one that reads "Your {{service}} is booked" is a bug report from a customer.
 */
export function render(
  template: string,
  payload: Record<string, unknown>,
): string {
  return template
    .replace(/\{\{(\w+)\}\}/g, (_, name: string) => {
      const value = payload[name];
      return value === undefined || value === null ? "" : String(value);
    })
    // Substituting an absent variable can leave a double space or a space
    // before punctuation. Tidying here beats tidying in 46 templates.
    .replace(/\s{2,}/g, " ")
    .replace(/\s+([.,!?])/g, "$1")
    .trim();
}

/**
 * Resolves the deep link, which may itself carry variables.
 *
 * Returns null when a variable is missing, because a link to
 * `/bookings//track` is worse than no link: it opens the app on a broken
 * screen instead of leaving it on the home tab.
 */
export function renderLink(
  template: string | null,
  payload: Record<string, unknown>,
): string | null {
  if (!template) return null;
  let missing = false;
  const link = template.replace(/\{\{(\w+)\}\}/g, (_, name: string) => {
    const value = payload[name];
    if (value === undefined || value === null || value === "") {
      missing = true;
      return "";
    }
    return String(value);
  });
  return missing ? null : link;
}

/** FCM's own priority words, which are not ours. */
export function androidPriority(
  priority: Template["priority"],
): "normal" | "high" {
  return priority === "high" || priority === "time_sensitive"
    ? "high"
    : "normal";
}

/**
 * APNs interruption level.
 *
 * `time-sensitive` pierces a Focus mode, which is right for "your washer has
 * arrived" and wrong for everything else — an app that marks all its pushes
 * time-sensitive is an app users turn off entirely.
 */
export function apnsInterruption(
  priority: Template["priority"],
): "passive" | "active" | "time-sensitive" {
  switch (priority) {
    case "time_sensitive":
      return "time-sensitive";
    case "low":
      return "passive";
    default:
      return "active";
  }
}

/**
 * The FCM v1 message body for one device.
 *
 * Data values must all be strings — FCM rejects the message otherwise, and it
 * rejects the whole batch rather than the offending key.
 */
/**
 * The copy for one device's language, falling back to English.
 *
 * A template with no Hindi is sent in English rather than not sent: a missing
 * translation should degrade to a message the reader can probably follow, not
 * to silence about their booking.
 */
export function copyFor(
  template: Template,
  locale: string,
): { title: string; body: string } {
  if (locale === "hi" && template.title_hi && template.body_hi) {
    return { title: template.title_hi, body: template.body_hi };
  }
  return { title: template.title_en, body: template.body_en };
}

export function buildMessage(
  token: string,
  template: Template,
  notification: Notification,
  locale = "en",
): Record<string, unknown> {
  const copy = copyFor(template, locale);
  const title = render(copy.title, notification.payload);
  const body = render(copy.body, notification.payload);
  const link = renderLink(template.deep_link, notification.payload);

  const data: Record<string, string> = {
    notification_id: notification.id,
    template_key: notification.template_key,
  };
  if (link) data.deep_link = link;
  if (notification.booking_id) data.booking_id = notification.booking_id;

  return {
    token,
    notification: { title, body },
    data,
    android: {
      priority: androidPriority(template.priority),
      notification: {
        channel_id: template.category,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
    },
    apns: {
      headers: {
        "apns-priority": androidPriority(template.priority) === "high"
          ? "10"
          : "5",
      },
      payload: {
        aps: {
          alert: { title, body },
          sound: template.priority === "time_sensitive" ? "default" : undefined,
          "interruption-level": apnsInterruption(template.priority),
        },
      },
    },
  };
}

/**
 * Whether an FCM error means the token is dead.
 *
 * Only these two justify invalidating it. Treating a transient 503 as a dead
 * token silently unsubscribes a working device, and nobody notices until a
 * washer stops being offered work.
 */
export function isDeadToken(status: number, errorCode?: string): boolean {
  if (status === 404) return true;
  return (
    errorCode === "UNREGISTERED" || errorCode === "INVALID_ARGUMENT"
  );
}
