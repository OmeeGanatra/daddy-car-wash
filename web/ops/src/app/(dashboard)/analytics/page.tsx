import { createSessionClient } from "@/lib/supabase/session-client";
import { isoDaysAgo } from "@/lib/now";
import { Failure, Money, PageHeader, Table, Td, Th } from "@/components/ui";

/**
 * The numbers worth looking at weekly.
 *
 * Computed here from the last ninety days rather than from a warehouse,
 * because the honest alternative is nothing at all until one exists. Each is
 * labelled with what it actually counts, so nobody quotes it as something
 * else.
 */

export const dynamic = "force-dynamic";

type Booking = {
  id: string;
  customer_id: string;
  status: string;
  total_paise: number;
  payment_status: string;
  created_at: string;
  scheduled_start: string;
  zones: { name: string } | null;
  rating: number | null;
};

const CANCELLED = [
  "cancelled_by_customer",
  "cancelled_by_ops",
  "no_show_customer",
  "no_show_washer",
];

export default async function AnalyticsPage() {
  const supabase = await createSessionClient();
  const since = await isoDaysAgo(90);

  const { data, error } = await supabase
    .from("bookings")
    .select(
      "id, customer_id, status, total_paise, payment_status, created_at, scheduled_start, rating, zones(name)",
    )
    .gte("created_at", since)
    .limit(5000);

  if (error) return <Failure message={error.message} />;

  const bookings = (data ?? []) as unknown as Booking[];
  const completed = bookings.filter((booking) =>
    ["completed", "closed"].includes(booking.status),
  );
  const cancelled = bookings.filter((booking) =>
    CANCELLED.includes(booking.status),
  );
  const paid = bookings.filter((booking) => booking.payment_status === "paid");
  const revenue = paid.reduce((sum, booking) => sum + booking.total_paise, 0);

  const perCustomer = new Map<string, number>();
  for (const booking of bookings) {
    perCustomer.set(
      booking.customer_id,
      (perCustomer.get(booking.customer_id) ?? 0) + 1,
    );
  }
  const repeat = [...perCustomer.values()].filter((count) => count > 1).length;

  const rated = bookings.filter((booking) => booking.rating !== null);
  const meanRating =
    rated.length === 0
      ? null
      : rated.reduce((sum, booking) => sum + (booking.rating ?? 0), 0) /
        rated.length;

  const byZone = new Map<string, { bookings: number; revenue: number }>();
  for (const booking of bookings) {
    const zone = booking.zones?.name ?? "Unknown";
    const existing = byZone.get(zone) ?? { bookings: 0, revenue: 0 };
    existing.bookings += 1;
    if (booking.payment_status === "paid") existing.revenue += booking.total_paise;
    byZone.set(zone, existing);
  }
  const zones = [...byZone.entries()].sort(
    (a, b) => b[1].bookings - a[1].bookings,
  );

  const percent = (part: number, whole: number) =>
    whole === 0 ? "—" : `${Math.round((part / whole) * 100)}%`;

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Analytics"
        subtitle="Last 90 days, computed live from bookings."
      />

      <div className="mb-8 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <Stat label="Bookings made" value={String(bookings.length)} note="all statuses" />
        <Stat
          label="Completed"
          value={percent(completed.length, bookings.length)}
          note={`${completed.length} of ${bookings.length}`}
        />
        <Stat
          label="Cancelled or missed"
          value={percent(cancelled.length, bookings.length)}
          note={`${cancelled.length} bookings`}
        />
        <Stat
          label="Revenue"
          value={<Money paise={revenue} />}
          note="paid bookings, inclusive of GST"
        />
        <Stat
          label="Customers"
          value={String(perCustomer.size)}
          note="who booked at least once"
        />
        <Stat
          label="Repeat customers"
          value={percent(repeat, perCustomer.size)}
          note={`${repeat} booked more than once`}
        />
        <Stat
          label="Average booking"
          value={
            <Money paise={paid.length === 0 ? 0 : Math.round(revenue / paid.length)} />
          }
          note="paid bookings only"
        />
        <Stat
          label="Rating"
          value={meanRating === null ? "—" : meanRating.toFixed(2)}
          note={`${rated.length} rated`}
        />
      </div>

      <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
        By zone
      </h2>
      <Table>
        <thead>
          <tr>
            <Th>Zone</Th>
            <Th align="right">Bookings</Th>
            <Th align="right">Share</Th>
            <Th align="right">Revenue</Th>
          </tr>
        </thead>
        <tbody>
          {zones.map(([zone, stats]) => (
            <tr key={zone}>
              <Td>{zone}</Td>
              <Td align="right">{stats.bookings}</Td>
              <Td align="right">{percent(stats.bookings, bookings.length)}</Td>
              <Td align="right">
                <Money paise={stats.revenue} />
              </Td>
            </tr>
          ))}
        </tbody>
      </Table>
    </div>
  );
}

function Stat({
  label,
  value,
  note,
}: {
  label: string;
  value: React.ReactNode;
  note: string;
}) {
  return (
    <div className="rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-xl font-bold">{value}</p>
      <p className="mt-0.5 text-xs text-warm-400">{note}</p>
    </div>
  );
}
