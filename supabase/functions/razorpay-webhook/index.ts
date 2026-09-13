import { createClient } from "jsr:@supabase/supabase-js@2";
import { fail, json, log, requireEnv } from "../_shared/http.ts";
import { checkRateLimit, tooManyRequests } from "../_shared/rate_limit.ts";
import { verifyWebhookSignature } from "../_shared/signature.ts";

/**
 * Razorpay webhook receiver.
 *
 * This is the source of truth for whether a booking is paid. The client
 * callback is a hint — it arrives faster, but a phone can die between paying
 * and reporting it, and only the webhook retries.
 *
 * Handles payment.captured, payment.failed, order.paid and refund.processed.
 * Every path is idempotent: Razorpay retries on any non-2xx, and will happily
 * deliver the same event several times.
 */
Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return fail("method_not_allowed", "POST only", 405);
  }

  // Read the body as raw text and verify against THAT. Parsing first and
  // re-serialising changes whitespace, and the signature can never match.
  const rawBody = await req.text();
  const signature = req.headers.get("x-razorpay-signature");

  const verified = await verifyWebhookSignature({
    rawBody,
    signature,
    secret: requireEnv("RAZORPAY_WEBHOOK_SECRET"),
  });

  if (!verified) {
    // Deliberately terse. An attacker probing this endpoint learns nothing
    // about why their signature was wrong.
    log("warn", "webhook.signature_rejected", {
      hasSignature: signature !== null,
    });
    return fail("invalid_signature", "Signature verification failed", 401);
  }

  // After the signature check, not before. Verification is an HMAC with no
  // I/O, so it is the cheaper way to shed a flood of junk; the rate limit
  // costs two database round trips and exists to protect the writes below it.
  //
  // The ceiling is far above anything Razorpay sends for a business this size,
  // so it only ever catches a genuine flood. A 429 is safe here because
  // Razorpay retries any non-2xx — it delays a payment confirmation rather
  // than losing one.
  const verdict = await checkRateLimit(req, {
    bucket: "razorpay-webhook",
    // There is no user to key on. The IP budget is what protects this.
    perUser: 600,
    perIp: 600,
  });
  if (!verdict.allowed) {
    log("warn", "rate_limited", { bucket: "razorpay-webhook" });
    return tooManyRequests(verdict);
  }

  const payload = JSON.parse(rawBody);
  const event = payload.event as string;

  // service_role, because this request carries no user. RLS does not apply to
  // it — but the append-only tables are still protected, by GRANT rather than
  // by policy.
  const supabase = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
    { auth: { persistSession: false } },
  );

  try {
    switch (event) {
      case "payment.captured":
      case "order.paid": {
        const payment = payload.payload?.payment?.entity;
        if (!payment) break;
        await record(supabase, payment, "paid");
        break;
      }
      case "payment.authorized": {
        const payment = payload.payload?.payment?.entity;
        if (!payment) break;
        await record(supabase, payment, "authorized");
        break;
      }
      case "payment.failed": {
        const payment = payload.payload?.payment?.entity;
        if (!payment) break;
        await record(supabase, payment, "failed");
        break;
      }
      case "refund.processed": {
        const refund = payload.payload?.refund?.entity;
        if (!refund) break;
        const { error } = await supabase
          .from("refunds")
          .update({ status: "processed", razorpay_refund_id: refund.id })
          .eq("razorpay_refund_id", refund.id);
        if (error) throw error;
        log("info", "webhook.refund_processed", { refundId: refund.id });
        break;
      }
      default:
        // Unknown events are acknowledged rather than retried forever.
        log("info", "webhook.ignored", { event });
    }
  } catch (error) {
    log("error", "webhook.failed", { event, error: String(error) });
    // A 5xx asks Razorpay to retry, which is what we want for a transient
    // failure on our side.
    return fail("processing_failed", "Could not process event", 500);
  }

  return json({ received: true });
});

/** Records one payment against the booking named in the order's notes. */
async function record(
  // deno-lint-ignore no-explicit-any
  supabase: any,
  // deno-lint-ignore no-explicit-any
  payment: any,
  status: string,
): Promise<void> {
  // The booking id travels in notes, set when the order was created. Looking
  // it up by order id would work too, but notes survive even if our payments
  // row was never written because the client died before checkout completed.
  const bookingId = payment.notes?.booking_id;
  if (!bookingId) {
    log("warn", "webhook.no_booking_id", { paymentId: payment.id });
    return;
  }

  const { data, error } = await supabase.schema("app").rpc("record_payment", {
    p_booking_id: bookingId,
    p_razorpay_order_id: payment.order_id,
    p_razorpay_payment_id: payment.id,
    p_amount_paise: payment.amount,
    p_status: status,
    p_method: payment.method ?? null,
    p_raw: payment,
  });
  if (error) throw error;

  log("info", "webhook.payment_recorded", {
    bookingId,
    paymentId: payment.id,
    status,
    wasNew: data?.was_new,
  });
}
