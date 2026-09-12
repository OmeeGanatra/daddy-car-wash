import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  Instant,
  Money,
  PageHeader,
  RowLink,
  Status,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * Every booking, searchable.
 *
 * The single most-opened screen in any operations console, because nearly
 * every question that reaches support is about one booking. So the filters are
 * the ones support actually uses — a code someone read out on the phone, a
 * status, a day — and not a generic query builder.
 */

export const dynamic = "force-dynamic";

const STATUSES = [
  "pending_payment",
  "confirmed",
  "assigned",
  "washer_en_route",
  "washer_arrived",
  "in_progress",
  "completed",
  "closed",
  "cancelled_by_customer",
  "cancelled_by_ops",
  "no_show_customer",
  "no_show_washer",
  "failed_payment",
  "disputed",
];

type Row = {
  id: string;
  booking_code: string;
  status: string;
  scheduled_start: string;
  total_paise: number;
  payment_status: string;
  payment_mode: string;
  services: { name: string } | null;
  customer: { full_name: string | null; phone: string } | null;
  washer: { full_name: string | null } | null;
};

export default async function BookingsPage({
  searchParams,
}: {
  searchParams: Promise<{ q?: string; status?: string; on?: string }>;
}) {
  const filters = await searchParams;
  const supabase = await createSessionClient();

  let query = supabase
    .from("bookings")
    .select(
      `id, booking_code, status, scheduled_start, total_paise,
       payment_status, payment_mode,
       services(name),
       customer:profiles!bookings_customer_id_fkey(full_name, phone),
       washer:profiles!bookings_washer_id_fkey(full_name)`,
    )
    .order("scheduled_start", { ascending: false })
    .limit(100);

  if (filters.status) query = query.eq("status", filters.status);
  if (filters.q) {
    // Booking code or phone. Both are what someone reads out on a call, and
    // neither is a uuid — searching by id would be a feature for nobody.
    const term = filters.q.trim();
    query = query.ilike("booking_code", `%${term}%`);
  }
  if (filters.on) {
    // A whole IST day, expressed as the instants that bound it. Comparing a
    // timestamptz to a bare date would silently use UTC and lose the 5:30
    // either side.
    const start = new Date(`${filters.on}T00:00:00+05:30`).toISOString();
    const end = new Date(`${filters.on}T23:59:59.999+05:30`).toISOString();
    query = query.gte("scheduled_start", start).lte("scheduled_start", end);
  }

  const { data, error } = await query;
  const rows = (data ?? []) as unknown as Row[];

  return (
    <div className="mx-auto max-w-7xl">
      <PageHeader
        title="Bookings"
        subtitle={
          error ? undefined : `${rows.length} shown, newest first`
        }
      />

      <form className="mb-4 flex flex-wrap gap-2" role="search">
        <input
          type="search"
          name="q"
          defaultValue={filters.q ?? ""}
          placeholder="Booking code"
          aria-label="Booking code"
          className="rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        />
        <select
          name="status"
          defaultValue={filters.status ?? ""}
          aria-label="Status"
          className="rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        >
          <option value="">Any status</option>
          {STATUSES.map((status) => (
            <option key={status} value={status}>
              {status.replaceAll("_", " ")}
            </option>
          ))}
        </select>
        <input
          type="date"
          name="on"
          defaultValue={filters.on ?? ""}
          aria-label="Scheduled on"
          className="rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        />
        <button
          type="submit"
          className="rounded-md bg-navy-800 px-4 py-1.5 text-sm font-semibold text-white dark:bg-cyan-500 dark:text-navy-900"
        >
          Search
        </button>
      </form>

      {error ? (
        <Failure message={error.message} />
      ) : rows.length === 0 ? (
        <Empty>No bookings match that.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Code</Th>
              <Th>Scheduled</Th>
              <Th>Status</Th>
              <Th>Customer</Th>
              <Th>Washer</Th>
              <Th>Service</Th>
              <Th>Payment</Th>
              <Th align="right">Total</Th>
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => (
              <tr key={row.id} className="hover:bg-warm-50 dark:hover:bg-navy-800/60">
                <Td>
                  <RowLink href={`/bookings/${row.id}`}>
                    {row.booking_code}
                  </RowLink>
                </Td>
                <Td>
                  <Instant at={row.scheduled_start} />
                </Td>
                <Td>
                  <Status value={row.status} />
                </Td>
                <Td>
                  <div>{row.customer?.full_name ?? "—"}</div>
                  <div className="font-mono text-xs text-warm-500">
                    {maskPhone(row.customer?.phone)}
                  </div>
                </Td>
                <Td>{row.washer?.full_name ?? <span className="text-warm-400">unassigned</span>}</Td>
                <Td>{row.services?.name ?? "—"}</Td>
                <Td>
                  <Status value={row.payment_status} />
                  <div className="mt-0.5 text-xs text-warm-500">
                    {row.payment_mode}
                  </div>
                </Td>
                <Td align="right">
                  <Money paise={row.total_paise} />
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      )}
    </div>
  );
}

/**
 * A phone number, mostly hidden.
 *
 * Enough to confirm the caller is who they say; not enough to be worth
 * exfiltrating a screenshot of. The full number is one click away on the
 * booking itself, where the access is worth auditing.
 */
function maskPhone(phone: string | null | undefined): string {
  if (!phone) return "—";
  return phone.length <= 4 ? phone : `${phone.slice(0, 3)}•••••${phone.slice(-3)}`;
}
