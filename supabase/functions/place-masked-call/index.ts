import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, fail, json, log, requireEnv } from "../_shared/http.ts";
import { checkRateLimit, tooManyRequests } from "../_shared/rate_limit.ts";

/**
 * Connects a washer to their customer without either learning the other's
 * number.
 *
 * The provider dials both legs and bridges them; neither party's handset ever
 * receives the other's number. This function is the only place the customer's
 * number is read on a washer's behalf, and it never returns it — the response
 * says a call is being placed, not who it is to.
 *
 * India requires this for a marketplace that connects strangers at a home
 * address, and it is the reason `washer_job_v` has no phone column.
 */

interface CallProvider {
  place(from: string, to: string, reference: string): Promise<Response>;
}

/**
 * Exotel's connect-two-numbers API.
 *
 * Behind an interface because the provider is a procurement decision, not an
 * architectural one — Knowlarity and Twilio expose the same shape, and the
 * washer app must not know which was chosen.
 */
function exotel(): CallProvider {
  const sid = requireEnv("EXOTEL_SID");
  const key = requireEnv("EXOTEL_API_KEY");
  const token = requireEnv("EXOTEL_API_TOKEN");
  const callerId = requireEnv("EXOTEL_CALLER_ID");

  return {
    place(from, to, reference) {
      return fetch(
        `https://api.exotel.com/v1/Accounts/${sid}/Calls/connect.json`,
        {
          method: "POST",
          headers: {
            Authorization: `Basic ${btoa(`${key}:${token}`)}`,
            "Content-Type": "application/x-www-form-urlencoded",
          },
          body: new URLSearchParams({
            From: from,
            To: to,
            CallerId: callerId,
            CallType: "trans",
            CustomField: reference,
          }),
        },
      );
    },
  };
}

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

  const verdict = await checkRateLimit(req, {
    bucket: "place-masked-call",
    // A washer calls a customer once or twice per job. Ten an hour is a
    // generous ceiling on a real day and a hard stop on using this endpoint
    // to make somebody's phone ring all afternoon.
    perUser: 10,
    perIp: 30,
    windowSeconds: 3600,
  });
  if (!verdict.allowed) {
    log("warn", "rate_limited", { bucket: "place-masked-call" });
    return tooManyRequests(verdict);
  }

  const { booking_id: bookingId } = await req.json();
  if (!bookingId) return fail("invalid_request", "booking_id is required");

  // The caller's own token, so RLS decides whether this job is theirs. This
  // is the check that stops one washer calling another's customer.
  const asCaller = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_PUBLISHABLE_KEY"),
    { global: { headers: { Authorization: authorization } } },
  );

  const { data: job, error: jobError } = await asCaller
    .from("washer_job_v")
    .select("booking_id, status")
    .eq("booking_id", bookingId)
    .maybeSingle();

  if (jobError || !job) {
    return fail("not_found", "No such job", 404);
  }

  // Only while the washer is actually on their way to or at the address.
  // Before that they have no reason to call, and afterwards it is contact
  // with a stranger the customer did not agree to.
  const callable = ["washer_en_route", "washer_arrived", "in_progress"];
  if (!callable.includes(job.status as string)) {
    return fail(
      "not_callable",
      "This job is not under way",
      409,
    );
  }

  // service_role, because reading the two numbers is exactly what no user
  // token may do. Nothing read here is returned to the caller.
  const asService = createClient(
    requireEnv("SUPABASE_URL"),
    requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
  );

  const { data: parties, error: partiesError } = await asService
    .from("bookings")
    .select(
      `booking_code,
       customer:profiles!bookings_customer_id_fkey(phone),
       washer:profiles!bookings_washer_id_fkey(phone)`,
    )
    .eq("id", bookingId)
    .single();

  if (partiesError || !parties) {
    log("error", "call.parties_unavailable", { booking_id: bookingId });
    return fail("not_found", "No such job", 404);
  }

  const washerPhone = (parties.washer as unknown as { phone: string })?.phone;
  const customerPhone =
    (parties.customer as unknown as { phone: string })?.phone;
  if (!washerPhone || !customerPhone) {
    return fail("not_callable", "A number is missing", 409);
  }

  let provider: CallProvider;
  try {
    provider = exotel();
  } catch {
    // Unconfigured is a real state, not a crash. The washer is told plainly
    // that calling is unavailable rather than shown a spinner that never ends.
    log("warn", "call.provider_unconfigured", { booking_id: bookingId });
    return fail(
      "provider_unconfigured",
      "Masked calling is not configured in this environment",
      503,
    );
  }

  const response = await provider.place(
    washerPhone,
    customerPhone,
    parties.booking_code as string,
  );

  if (!response.ok) {
    log("error", "call.provider_rejected", {
      booking_id: bookingId,
      status: response.status,
    });
    return fail("call_failed", "The call could not be placed", 502);
  }

  // Logged without either number. The question these logs answer is "did a
  // call happen on this booking", and neither party's number helps with it.
  log("info", "call.placed", { booking_id: bookingId });

  // Deliberately nothing about who was called. The washer's app asks for a
  // call and is told one is coming; it never receives a number to display,
  // cache, or leak in a screenshot.
  return json({ placed: true });
});
