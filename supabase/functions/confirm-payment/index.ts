import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, fail, json, log, requireEnv } from "../_shared/http.ts";
import { checkRateLimit, tooManyRequests } from "../_shared/rate_limit.ts";
import { verifyPaymentSignature } from "../_shared/signature.ts";

/**
 * Records a payment the customer's own checkout just reported.
 *
 * A hint, not the truth. The webhook is the source of truth and this endpoint
 * changes nothing it would not have changed anyway — `app.record_payment` is
 * idempotent on the provider's payment id and refuses to move a booking
 * backwards, so whichever arrives first wins and the second is a no-op.
 *
 * It exists because the webhook is not fast. Razorpay delivers it in seconds
 * usually and minutes sometimes, and a customer who has just paid should not
 * be watching a spinner in either case.
 *
 * Three things are proved before anything is recorded, and none of them are
 * taken from the request body:
 *
 *  1. The caller owns the booking — checked by RLS, using their own token.
 *  2. The order belongs to that booking — checked against `payment_orders`,
 *     which only this service writes. A signature attests that Razorpay made
 *     an order/payment pair; it says nothing about whose booking it was for.
 *  3. Razorpay produced the pair — checked against the API key secret, which
 *     only Razorpay and this function know.
 *
 * The amount comes from the order row, never from the client. A caller who
 * could name their own amount could pay one rupee for a full detail.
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

  // A person pays once and may retry a handful of times after a failure.
  // Anything beyond that is a loop or somebody grinding signatures, and each
  // attempt costs an HMAC and two queries.
  const verdict = await checkRateLimit(req, {
    bucket: "confirm-payment",
    perUser: 20,
    perIp: 60,
  });
  if (!verdict.allowed) {
    log("warn", "rate_limited", { bucket: "confirm-payment" });
    return tooManyRequests(verdict);
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return fail("invalid_request", "Body must be JSON");
  }

  const bookingId = body.booking_id as string | undefined;
  const orderId = body.razorpay_order_id as string | undefined;
  const paymentId = body.razorpay_payment_id as string | undefined;
  const signature = body.razorpay_signature as string | undefined;

  if (!bookingId || !orderId || !paymentId || !signature) {
    return fail(
      "invalid_request",
      "booking_id, razorpay_order_id, razorpay_payment_id and " +
        "razorpay_signature are all required",
    );
  }

  // The caller's own token, so RLS decides what they may see. service_role
  // here would let any signed-in user report payments against anyone's
  // booking.
  const supabase = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_PUBLISHABLE_KEY"),
    { global: { headers: { Authorization: authorization } } },
  );

  const { data: booking, error: bookingError } = await supabase
    .from("bookings")
    .select("id, booking_code, status, payment_mode")
    .eq("id", bookingId)
    .single();

  if (bookingError || !booking) {
    return fail("not_found", "Booking not found", 404);
  }
  if (booking.payment_mode !== "online") {
    return fail("not_payable", "This booking is cash on completion", 409);
  }

  // The order row is the link between a Razorpay order and one customer's
  // booking, and RLS on it means a caller can only match their own.
  const { data: order, error: orderError } = await supabase
    .from("payment_orders")
    .select("razorpay_order_id, amount_paise")
    .eq("razorpay_order_id", orderId)
    .eq("booking_id", bookingId)
    .maybeSingle();

  if (orderError || !order) {
    log("warn", "confirm.order_mismatch", { bookingId, orderId });
    return fail("not_found", "No such order for this booking", 404);
  }

  const verified = await verifyPaymentSignature({
    orderId,
    paymentId,
    signature,
    keySecret: requireEnv("RAZORPAY_KEY_SECRET"),
  });

  if (!verified) {
    // Terse on purpose: somebody probing this learns nothing about why.
    log("warn", "confirm.signature_rejected", { bookingId, orderId });
    return fail("invalid_signature", "Signature verification failed", 401);
  }

  // Past this point the claim is proved, so it is recorded with the same
  // function the webhook uses. Whichever got here first, the other is a no-op.
  const admin = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
  );

  const { data: recorded, error: recordError } = await admin
    .schema("app")
    .rpc("record_payment", {
      p_booking_id: bookingId,
      p_razorpay_order_id: orderId,
      p_razorpay_payment_id: paymentId,
      p_amount_paise: order.amount_paise,
      p_status: "paid",
      p_method: (body.method as string | undefined) ?? null,
      p_signature: signature,
      p_raw: { source: "checkout_callback" },
    });

  if (recordError) {
    log("error", "confirm.record_failed", {
      bookingId,
      orderId,
      detail: recordError.message,
    });
    // The payment is real and Razorpay will send the webhook regardless, so
    // this is a delay rather than a loss. Saying so keeps the app from
    // telling the customer their money went nowhere.
    return fail("record_failed", "Payment taken; confirmation delayed", 503);
  }

  log("info", "confirm.recorded", {
    bookingId,
    orderId,
    wasNew: (recorded as { was_new?: boolean } | null)?.was_new ?? false,
  });

  // The status is read back rather than assumed: the webhook may have arrived
  // first and already moved it, and the app should render what is true.
  const { data: after } = await supabase
    .from("bookings")
    .select("status, payment_status")
    .eq("id", bookingId)
    .single();

  return json({
    booking_id: bookingId,
    status: after?.status ?? "pending_payment",
    payment_status: after?.payment_status ?? "pending",
  });
});
