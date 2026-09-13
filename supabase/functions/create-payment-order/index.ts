import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, fail, json, log, requireEnv } from "../_shared/http.ts";
import { checkRateLimit, tooManyRequests } from "../_shared/rate_limit.ts";

/**
 * Creates a Razorpay order for a booking awaiting payment.
 *
 * The amount is read from the booking row, never from the request. A client
 * that could name its own amount could pay one rupee for a full detail.
 */
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return fail("method_not_allowed", "POST only", 405);
  }

  const authorization = req.headers.get("Authorization");
  if (!authorization) {
    return fail("unauthenticated", "Missing authorization", 401);
  }

  // Ten a minute is far above anything a person does — a booking needs one —
  // and far below what a loop does. Every one of these costs a Razorpay API
  // call, so the limit protects our quota as much as the endpoint.
  const verdict = await checkRateLimit(req, {
    bucket: "create-payment-order",
    perUser: 10,
    perIp: 30,
  });
  if (!verdict.allowed) {
    log("warn", "rate_limited", { bucket: "create-payment-order" });
    return tooManyRequests(verdict);
  }

  const { booking_id: bookingId } = await req.json();
  if (!bookingId) {
    return fail("invalid_request", "booking_id is required");
  }

  // The caller's own token, so RLS decides whether this booking is theirs.
  // Using service_role here would let any signed-in user create an order
  // against anyone's booking.
  const supabase = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_PUBLISHABLE_KEY"),
    { global: { headers: { Authorization: authorization } } },
  );

  const { data: booking, error } = await supabase
    .from("bookings")
    .select("id, booking_code, total_paise, status, payment_mode")
    .eq("id", bookingId)
    .single();

  if (error || !booking) {
    return fail("not_found", "Booking not found", 404);
  }
  if (booking.status !== "pending_payment") {
    return fail(
      "not_payable",
      `Booking is ${booking.status}, not awaiting payment`,
      409,
    );
  }
  if (booking.payment_mode !== "online") {
    return fail("not_payable", "This booking is cash on completion", 409);
  }

  const keyId = requireEnv("RAZORPAY_KEY_ID");
  const response = await fetch("https://api.razorpay.com/v1/orders", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Basic ${
        btoa(`${keyId}:${requireEnv("RAZORPAY_KEY_SECRET")}`)
      }`,
    },
    body: JSON.stringify({
      amount: booking.total_paise,
      currency: "INR",
      receipt: booking.booking_code,
      // Auto-capture: an authorized-but-uncaptured state is a whole second
      // reconciliation problem for no benefit at this size.
      payment_capture: 1,
      // Carried back on every webhook, so a payment can be matched to its
      // booking even if our own order row was never written.
      notes: { booking_id: booking.id, booking_code: booking.booking_code },
    }),
  });

  if (!response.ok) {
    const detail = await response.text();
    log("error", "razorpay.order_failed", {
      bookingId,
      status: response.status,
      detail,
    });
    return fail("provider_error", "Could not start payment", 502);
  }

  const order = await response.json();

  // Record what we asked for, under service_role because no client role may
  // write here. Two things need this row: the client callback, which has to
  // prove the order it is reporting belongs to this booking before a signature
  // means anything, and reconciliation, which otherwise cannot tell an order
  // that was abandoned from one that was never created.
  const admin = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
  );
  const { error: recordError } = await admin
    .from("payment_orders")
    .upsert(
      {
        booking_id: booking.id,
        razorpay_order_id: order.id,
        amount_paise: booking.total_paise,
      },
      { onConflict: "razorpay_order_id" },
    );

  if (recordError) {
    // The order exists at Razorpay whatever we do next, so the customer must
    // not be sent to a checkout we cannot later confirm. The webhook would
    // still settle it, but they would watch a spinner until it did.
    log("error", "razorpay.order_not_recorded", {
      bookingId,
      orderId: order.id,
      detail: recordError.message,
    });
    return fail("provider_error", "Could not start payment", 502);
  }

  log("info", "razorpay.order_created", {
    bookingId,
    orderId: order.id,
    amount: booking.total_paise,
  });

  return json({
    order_id: order.id,
    amount: booking.total_paise,
    currency: "INR",
    // Public by design: it identifies the merchant, and every checkout SDK
    // needs it in the client.
    key_id: keyId,
    booking_code: booking.booking_code,
  });
});
