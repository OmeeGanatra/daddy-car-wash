import { assertEquals } from "@std/assert";
import {
  androidPriority,
  apnsInterruption,
  buildMessage,
  copyFor,
  isDeadToken,
  type Notification,
  render,
  renderLink,
  type Template,
} from "./push.ts";

const template: Template = {
  key: "washer_en_route",
  title_en: "{{washer_name}} is on the way",
  body_en: "About {{eta_minutes}} minutes away.",
  title_hi: null,
  body_hi: null,
  deep_link: "/bookings/{{booking_id}}/track",
  priority: "high",
  category: "booking",
};

const notification: Notification = {
  id: "n1",
  user_id: "u1",
  booking_id: "b1",
  template_key: "washer_en_route",
  payload: { washer_name: "Ravi", eta_minutes: 12, booking_id: "b1" },
};

Deno.test("variables are substituted", () => {
  assertEquals(
    render(template.title_en, notification.payload),
    "Ravi is on the way",
  );
  assertEquals(
    render(template.body_en, notification.payload),
    "About 12 minutes away.",
  );
});

Deno.test("a missing variable leaves no braces and no gap", () => {
  // "Your {{service}} is booked" reaching a customer is a bug report.
  assertEquals(render("Your {{service}} is booked", {}), "Your is booked");
  assertEquals(render("{{a}} and {{b}}", { a: "x" }), "x and");
});

Deno.test("a missing variable does not leave a space before punctuation", () => {
  assertEquals(render("Rated {{rating}}.", {}), "Rated.");
});

Deno.test("a link with every variable present is used", () => {
  assertEquals(
    renderLink(template.deep_link, notification.payload),
    "/bookings/b1/track",
  );
});

Deno.test("a link with a missing variable is dropped entirely", () => {
  // "/bookings//track" opens the app on a broken screen, which is worse than
  // leaving it on the home tab.
  assertEquals(renderLink(template.deep_link, {}), null);
  assertEquals(renderLink(null, {}), null);
});

Deno.test("priority maps to FCM's words, not ours", () => {
  assertEquals(androidPriority("time_sensitive"), "high");
  assertEquals(androidPriority("high"), "high");
  assertEquals(androidPriority("normal"), "normal");
  assertEquals(androidPriority("low"), "normal");
});

Deno.test("only time-sensitive pierces a Focus mode", () => {
  assertEquals(apnsInterruption("time_sensitive"), "time-sensitive");
  assertEquals(apnsInterruption("high"), "active");
  assertEquals(apnsInterruption("low"), "passive");
});

Deno.test("the message carries the ids the app needs to act on it", () => {
  const message = buildMessage("tok", template, notification) as {
    data: Record<string, string>;
    notification: { title: string };
  };
  assertEquals(message.data.notification_id, "n1");
  assertEquals(message.data.booking_id, "b1");
  assertEquals(message.data.deep_link, "/bookings/b1/track");
  assertEquals(message.notification.title, "Ravi is on the way");
});

Deno.test("every data value is a string", () => {
  // FCM rejects the whole message for one non-string value, not just the key.
  const message = buildMessage("tok", template, {
    ...notification,
    payload: { ...notification.payload, eta_minutes: 12 },
  }) as { data: Record<string, unknown> };
  for (const value of Object.values(message.data)) {
    assertEquals(typeof value, "string");
  }
});

Deno.test("a notification with no booking omits the booking id", () => {
  const message = buildMessage("tok", template, {
    ...notification,
    booking_id: null,
    payload: {},
  }) as { data: Record<string, string> };
  assertEquals("booking_id" in message.data, false);
});

Deno.test("only unregistered tokens are treated as dead", () => {
  assertEquals(isDeadToken(404), true);
  assertEquals(isDeadToken(400, "UNREGISTERED"), true);
  assertEquals(isDeadToken(400, "INVALID_ARGUMENT"), true);
  // A transient outage must not silently unsubscribe a working device.
  assertEquals(isDeadToken(503), false);
  assertEquals(isDeadToken(500, "INTERNAL"), false);
  assertEquals(isDeadToken(429, "QUOTA_EXCEEDED"), false);
});

Deno.test("a Hindi device gets the Hindi copy", () => {
  const bilingual: Template = {
    ...template,
    title_hi: "{{washer_name}} रास्ते में हैं",
    body_hi: "लगभग {{eta_minutes}} मिनट दूर।",
  };
  const message = buildMessage("tok", bilingual, notification, "hi") as {
    notification: { title: string; body: string };
  };
  assertEquals(message.notification.title, "Ravi रास्ते में हैं");
  assertEquals(message.notification.body, "लगभग 12 मिनट दूर।");
});

Deno.test("an English device gets English from the same template", () => {
  const bilingual: Template = {
    ...template,
    title_hi: "{{washer_name}} रास्ते में हैं",
    body_hi: "लगभग {{eta_minutes}} मिनट दूर।",
  };
  const message = buildMessage("tok", bilingual, notification, "en") as {
    notification: { title: string };
  };
  assertEquals(message.notification.title, "Ravi is on the way");
});

Deno.test("a template with no Hindi falls back rather than going silent", () => {
  // A missing translation should degrade to a message the reader can probably
  // follow, not to silence about their booking.
  const message = buildMessage("tok", template, notification, "hi") as {
    notification: { title: string };
  };
  assertEquals(message.notification.title, "Ravi is on the way");
});

Deno.test("placeholders are identical in both languages", () => {
  // The sender substitutes before it knows which language it is sending, so a
  // variable renamed in one would render as an empty gap in the other.
  const hindi = copyFor(
    {
      ...template,
      title_hi: "{{washer_name}} रास्ते में हैं",
      body_hi: "{{eta_minutes}} मिनट",
    },
    "hi",
  );
  const names = (text: string) =>
    [...text.matchAll(/\{\{(\w+)\}\}/g)].map((m) => m[1]).sort();
  assertEquals(names(hindi.title), names(template.title_en));
  assertEquals(names(hindi.body), names(template.body_en));
});
