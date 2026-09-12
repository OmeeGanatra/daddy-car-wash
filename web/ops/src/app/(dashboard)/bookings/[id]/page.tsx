import { notFound } from "next/navigation";
import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Failure,
  Instant,
  Money,
  PageHeader,
  Status,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * One booking, with everything that happened to it.
 *
 * The timeline is the point. Nearly every support question is "why did this
 * happen", and the answer is almost always a row in booking_events — who moved
 * it, when, and from what. A detail page without the timeline sends support
 * back to the engineer with the SQL client.
 */

export const dynamic = "force-dynamic";

type Booking = {
  id: string;
  booking_code: string;
  status: string;
  scheduled_start: string;
  scheduled_end: string;
  payment_mode: string;
  payment_status: string;
  base_price_paise: number;
  addons_price_paise: number;
  travel_fee_paise: number;
  surge_uplift_paise: number;
  surge_multiplier_bps: number;
  discount_paise: number;
  subtotal_paise: number;
  gst_paise: number;
  gst_rate_bps: number;
  round_off_paise: number;
  total_paise: number;
  cancellation_reason: string | null;
  cancellation_fee_paise: number;
  customer_notes: string | null;
  ops_notes: string | null;
  rating: number | null;
  rating_comment: string | null;
  supplier_of_record: string;
  gst_treatment: string;
  services: { name: string; duration_minutes: number } | null;
  vehicles: { make: string; model: string; registration_no: string } | null;
  addresses: {
    line1: string;
    line2: string | null;
    landmark: string | null;
    city: string;
    pincode: string;
  } | null;
  customer: { id: string; full_name: string | null; phone: string } | null;
  washer: { id: string; full_name: string | null; phone: string } | null;
};

type Event = {
  seq: number;
  from_status: string | null;
  to_status: string;
  reason: string | null;
  created_at: string;
  actor_role: string | null;
  actor: { full_name: string | null } | null;
};

export default async function BookingPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const supabase = await createSessionClient();

  // Four round trips rather than one giant select. PostgREST can embed all of
  // it, but a single failure then loses the whole page — and the timeline
  // being present is what makes this page worth opening.
  const [bookingResult, eventsResult, paymentsResult, offersResult] =
    await Promise.all([
      supabase
        .from("bookings")
        .select(
          `*, services(name, duration_minutes),
           vehicles(make, model, registration_no),
           addresses(line1, line2, landmark, city, pincode),
           customer:profiles!bookings_customer_id_fkey(id, full_name, phone),
           washer:profiles!bookings_washer_id_fkey(id, full_name, phone)`,
        )
        .eq("id", id)
        .maybeSingle(),
      supabase
        .from("booking_events")
        .select(
          "seq, from_status, to_status, reason, created_at, actor_role, actor:profiles(full_name)",
        )
        .eq("booking_id", id)
        .order("seq", { ascending: true }),
      supabase
        .from("payments")
        .select("id, provider, status, amount_paise, method, razorpay_payment_id, created_at")
        .eq("booking_id", id)
        .order("created_at", { ascending: true }),
      supabase
        .from("booking_offers")
        .select(
          "id, rank, status, offered_at, expires_at, responded_at, washer_profiles(profiles(full_name))",
        )
        .eq("booking_id", id)
        .order("rank", { ascending: true }),
    ]);

  if (bookingResult.error) {
    return <Failure message={bookingResult.error.message} />;
  }
  if (!bookingResult.data) notFound();

  const booking = bookingResult.data as unknown as Booking;
  const events = (eventsResult.data ?? []) as unknown as Event[];

  return (
    <div className="mx-auto max-w-6xl">
      <PageHeader
        title={booking.booking_code}
        subtitle={`${booking.services?.name ?? "Wash"} · ${
          booking.vehicles
            ? `${booking.vehicles.make} ${booking.vehicles.model}`
            : "vehicle unknown"
        }`}
        action={<Status value={booking.status} />}
      />

      <div className="grid gap-6 lg:grid-cols-3">
        <section className="lg:col-span-2">
          <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Timeline
          </h2>
          {eventsResult.error ? (
            <Failure message={eventsResult.error.message} />
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>When</Th>
                  <Th>Change</Th>
                  <Th>By</Th>
                  <Th>Note</Th>
                </tr>
              </thead>
              <tbody>
                {events.map((event) => (
                  <tr key={event.seq}>
                    <Td>
                      <Instant at={event.created_at} />
                    </Td>
                    <Td>
                      <span className="text-warm-500">
                        {event.from_status?.replaceAll("_", " ") ?? "new"}
                      </span>
                      {" → "}
                      <Status value={event.to_status} />
                    </Td>
                    <Td>
                      {event.actor?.full_name ?? (
                        <span className="text-warm-400">system</span>
                      )}
                      {event.actor_role && (
                        <div className="text-xs text-warm-500">
                          {event.actor_role}
                        </div>
                      )}
                    </Td>
                    <Td>{event.reason ?? ""}</Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          )}

          <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Dispatch
          </h2>
          {/* The error is shown rather than folded into "no offers". An ops
              console that renders a failure as an empty list teaches its
              users that nothing happened. */}
          {offersResult.error ? (
            <Failure message={offersResult.error.message} />
          ) : (offersResult.data ?? []).length === 0 ? (
            <p className="text-sm text-warm-500">No offers were made.</p>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Rank</Th>
                  <Th>Washer</Th>
                  <Th>Offered</Th>
                  <Th>Answer</Th>
                  <Th>At</Th>
                </tr>
              </thead>
              <tbody>
                {(offersResult.data ?? []).map((offer) => {
                  const row = offer as unknown as {
                    id: string;
                    rank: number;
                    status: string;
                    offered_at: string;
                    responded_at: string | null;
                    washer_profiles: {
                      profiles: { full_name: string | null } | null;
                    } | null;
                  };
                  return (
                    <tr key={row.id}>
                      <Td>{row.rank}</Td>
                      <Td>{row.washer_profiles?.profiles?.full_name ?? "—"}</Td>
                      <Td>
                        <Instant at={row.offered_at} />
                      </Td>
                      <Td>
                        <Status value={row.status} />
                      </Td>
                      <Td>
                        <Instant at={row.responded_at} />
                      </Td>
                    </tr>
                  );
                })}
              </tbody>
            </Table>
          )}

          <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Payments
          </h2>
          {paymentsResult.error ? (
            <Failure message={paymentsResult.error.message} />
          ) : (paymentsResult.data ?? []).length === 0 ? (
            <p className="text-sm text-warm-500">Nothing recorded.</p>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>When</Th>
                  <Th>Provider</Th>
                  <Th>Status</Th>
                  <Th>Reference</Th>
                  <Th align="right">Amount</Th>
                </tr>
              </thead>
              <tbody>
                {(paymentsResult.data ?? []).map((payment) => {
                  const row = payment as unknown as {
                    id: string;
                    provider: string;
                    status: string;
                    amount_paise: number;
                    razorpay_payment_id: string | null;
                    created_at: string;
                  };
                  return (
                    <tr key={row.id}>
                      <Td>
                        <Instant at={row.created_at} />
                      </Td>
                      <Td>{row.provider}</Td>
                      <Td>
                        <Status value={row.status} />
                      </Td>
                      <Td>
                        <span className="font-mono text-xs">
                          {row.razorpay_payment_id ?? "—"}
                        </span>
                      </Td>
                      <Td align="right">
                        <Money paise={row.amount_paise} />
                      </Td>
                    </tr>
                  );
                })}
              </tbody>
            </Table>
          )}
        </section>

        <aside className="space-y-6">
          <Panel title="People">
            <Field label="Customer" value={booking.customer?.full_name} />
            <Field
              label="Phone"
              value={booking.customer?.phone}
              mono
            />
            <Field
              label="Washer"
              value={booking.washer?.full_name ?? "unassigned"}
            />
          </Panel>

          <Panel title="Where and when">
            <Field
              label="Scheduled"
              value={
                <>
                  <Instant at={booking.scheduled_start} /> –{" "}
                  <Instant at={booking.scheduled_end} withDate={false} />
                </>
              }
            />
            <Field
              label="Address"
              value={
                booking.addresses
                  ? [
                      booking.addresses.line1,
                      booking.addresses.line2,
                      booking.addresses.landmark,
                      booking.addresses.city,
                      booking.addresses.pincode,
                    ]
                      .filter(Boolean)
                      .join(", ")
                  : null
              }
            />
            <Field
              label="Vehicle"
              value={booking.vehicles?.registration_no}
              mono
            />
            {booking.customer_notes && (
              <Field label="Customer note" value={booking.customer_notes} />
            )}
          </Panel>

          <Panel title="Price, as agreed">
            <Line label="Base" paise={booking.base_price_paise} />
            {booking.addons_price_paise > 0 && (
              <Line label="Add-ons" paise={booking.addons_price_paise} />
            )}
            {booking.travel_fee_paise > 0 && (
              <Line label="Travel" paise={booking.travel_fee_paise} />
            )}
            {booking.surge_uplift_paise > 0 && (
              <Line
                label={`Surge ×${(booking.surge_multiplier_bps / 10000).toFixed(2)}`}
                paise={booking.surge_uplift_paise}
              />
            )}
            {booking.discount_paise > 0 && (
              <Line label="Discount" paise={-booking.discount_paise} />
            )}
            <Line label="Subtotal" paise={booking.subtotal_paise} />
            <Line
              label={`GST ${booking.gst_rate_bps / 100}%`}
              paise={booking.gst_paise}
            />
            {booking.round_off_paise !== 0 && (
              <Line label="Round off" paise={booking.round_off_paise} />
            )}
            <Line label="Total" paise={booking.total_paise} strong />
            <p className="mt-2 text-xs text-warm-500">
              {booking.supplier_of_record} supply ·{" "}
              {booking.gst_treatment.replaceAll("_", " ")}
            </p>
          </Panel>

          {booking.cancellation_reason && (
            <Panel title="Cancellation">
              <Field label="Reason" value={booking.cancellation_reason} />
              <Line label="Fee kept" paise={booking.cancellation_fee_paise} />
            </Panel>
          )}

          {booking.rating !== null && (
            <Panel title="Rating">
              <Field label="Stars" value={`${booking.rating} / 5`} />
              {booking.rating_comment && (
                <Field label="Comment" value={booking.rating_comment} />
              )}
            </Panel>
          )}
        </aside>
      </div>
    </div>
  );
}

function Panel({
  title,
  children,
}: {
  title: string;
  children: React.ReactNode;
}) {
  return (
    <section className="rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
      <h2 className="mb-3 text-xs font-semibold uppercase tracking-wide text-warm-500">
        {title}
      </h2>
      <dl className="space-y-2">{children}</dl>
    </section>
  );
}

function Field({
  label,
  value,
  mono = false,
}: {
  label: string;
  value: React.ReactNode;
  mono?: boolean;
}) {
  return (
    <div>
      <dt className="text-xs text-warm-500">{label}</dt>
      <dd className={`text-sm ${mono ? "font-mono" : ""}`}>
        {value ?? <span className="text-warm-400">—</span>}
      </dd>
    </div>
  );
}

function Line({
  label,
  paise,
  strong = false,
}: {
  label: string;
  paise: number;
  strong?: boolean;
}) {
  return (
    <div
      className={`flex justify-between gap-4 text-sm ${
        strong ? "border-t border-warm-200 pt-2 font-semibold dark:border-navy-700" : ""
      }`}
    >
      <dt className="text-warm-600 dark:text-navy-200">{label}</dt>
      <dd>
        <Money paise={paise} />
      </dd>
    </div>
  );
}
