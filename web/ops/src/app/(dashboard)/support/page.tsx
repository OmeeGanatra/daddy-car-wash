import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  Instant,
  PageHeader,
  RowLink,
  Status,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * The ticket inbox.
 *
 * Open and urgent first, then by age. A support queue sorted newest-first
 * buries the ticket that has been waiting three days, which is always the one
 * that becomes a complaint.
 */

export const dynamic = "force-dynamic";

type Ticket = {
  id: string;
  subject: string;
  status: string;
  priority: string;
  created_at: string;
  updated_at: string;
  bookings: { id: string; booking_code: string } | null;
  // Aliased: support_tickets links to profiles twice, for the customer and
  // for whoever it is assigned to.
  customer: { full_name: string | null; phone: string } | null;
};

const PRIORITY_RANK: Record<string, number> = {
  urgent: 0,
  high: 1,
  normal: 2,
  low: 3,
};

export default async function SupportPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string }>;
}) {
  const { status } = await searchParams;
  const supabase = await createSessionClient();

  let query = supabase
    .from("support_tickets")
    .select(
      `id, subject, status, priority, created_at, updated_at,
       bookings(id, booking_code),
       customer:profiles!support_tickets_user_id_fkey(full_name, phone)`,
    )
    .limit(200);

  query = status
    ? query.eq("status", status)
    : query.in("status", ["open", "pending"]);

  const { data, error } = await query;
  const tickets = ((data ?? []) as unknown as Ticket[]).sort((a, b) => {
    const byPriority =
      (PRIORITY_RANK[a.priority] ?? 9) - (PRIORITY_RANK[b.priority] ?? 9);
    return byPriority !== 0
      ? byPriority
      : a.created_at.localeCompare(b.created_at);
  });

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Support"
        subtitle="Most urgent first, then oldest — a queue sorted newest-first buries the ticket that becomes a complaint."
      />

      <form className="mb-4 flex gap-2">
        <select
          name="status"
          defaultValue={status ?? ""}
          aria-label="Status"
          className="rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        >
          <option value="">Open and pending</option>
          {["open", "pending", "resolved", "closed"].map((value) => (
            <option key={value} value={value}>
              {value}
            </option>
          ))}
        </select>
        <button
          type="submit"
          className="rounded-md bg-navy-800 px-4 py-1.5 text-sm font-semibold text-white dark:bg-cyan-500 dark:text-navy-900"
        >
          Filter
        </button>
      </form>

      {error ? (
        <Failure message={error.message} />
      ) : tickets.length === 0 ? (
        <Empty>Nothing waiting.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Subject</Th>
              <Th>Priority</Th>
              <Th>Status</Th>
              <Th>Customer</Th>
              <Th>Booking</Th>
              <Th>Opened</Th>
            </tr>
          </thead>
          <tbody>
            {tickets.map((ticket) => (
              <tr key={ticket.id}>
                <Td>
                  <RowLink href={`/support/${ticket.id}`}>
                    {ticket.subject}
                  </RowLink>
                </Td>
                <Td>
                  <Status value={ticket.priority} />
                </Td>
                <Td>
                  <Status value={ticket.status} />
                </Td>
                <Td>{ticket.customer?.full_name ?? "—"}</Td>
                <Td>
                  {ticket.bookings ? (
                    <RowLink href={`/bookings/${ticket.bookings.id}`}>
                      {ticket.bookings.booking_code}
                    </RowLink>
                  ) : (
                    "—"
                  )}
                </Td>
                <Td>
                  <Instant at={ticket.created_at} />
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      )}
    </div>
  );
}
