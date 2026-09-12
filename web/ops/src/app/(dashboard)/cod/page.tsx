import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  Instant,
  Money,
  PageHeader,
  RowLink,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * Who is holding cash.
 *
 * The one screen where the number being wrong costs real money quietly. Every
 * row is a sum a washer collected and has not handed over, oldest first —
 * because the age of an unreconciled collection is what turns an oversight
 * into a problem.
 */

export const dynamic = "force-dynamic";

type Collection = {
  id: string;
  amount_paise: number;
  created_at: string;
  reconciled_at: string | null;
  collected_by: string | null;
  bookings: { id: string; booking_code: string } | null;
  collector: { full_name: string | null } | null;
};

export default async function CodPage() {
  const supabase = await createSessionClient();

  const { data, error } = await supabase
    .from("payments")
    .select(
      `id, amount_paise, created_at, reconciled_at, collected_by,
       bookings(id, booking_code),
       collector:profiles!payments_collected_by_fkey(full_name)`,
    )
    .eq("provider", "cash")
    .eq("status", "paid")
    .is("reconciled_at", null)
    .order("created_at", { ascending: true })
    .limit(500);

  const rows = (data ?? []) as unknown as Collection[];

  const byWasher = new Map<
    string,
    { name: string; total: number; count: number; oldest: string }
  >();
  for (const row of rows) {
    const key = row.collected_by ?? "unknown";
    const existing = byWasher.get(key);
    if (existing) {
      existing.total += row.amount_paise;
      existing.count += 1;
    } else {
      byWasher.set(key, {
        name: row.collector?.full_name ?? "Unknown",
        total: row.amount_paise,
        count: 1,
        // Rows arrive oldest first, so the first one seen is the oldest.
        oldest: row.created_at,
      });
    }
  }

  const holders = [...byWasher.entries()].sort(
    (a, b) => b[1].total - a[1].total,
  );
  const outstanding = rows.reduce((sum, row) => sum + row.amount_paise, 0);

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Cash reconciliation"
        subtitle="Collected and not yet handed over."
      />

      {error ? (
        <Failure message={error.message} />
      ) : rows.length === 0 ? (
        <Empty>Every cash collection is accounted for.</Empty>
      ) : (
        <>
          <div className="mb-6 rounded-lg border border-amber-300 bg-amber-50 p-4 dark:border-amber-800 dark:bg-amber-950/30">
            <p className="text-xs uppercase tracking-wide text-amber-800 dark:text-amber-300">
              Outstanding
            </p>
            <p className="mt-1 text-2xl font-bold">
              <Money paise={outstanding} />
            </p>
            <p className="mt-1 text-sm text-amber-900 dark:text-amber-200">
              across {rows.length} collection{rows.length === 1 ? "" : "s"} and{" "}
              {holders.length} washer{holders.length === 1 ? "" : "s"}
            </p>
          </div>

          <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            By washer
          </h2>
          <Table>
            <thead>
              <tr>
                <Th>Washer</Th>
                <Th align="right">Collections</Th>
                <Th>Oldest</Th>
                <Th align="right">Holding</Th>
              </tr>
            </thead>
            <tbody>
              {holders.map(([id, holder]) => (
                <tr key={id}>
                  <Td>
                    {id === "unknown" ? (
                      holder.name
                    ) : (
                      <RowLink href={`/washers/${id}`}>{holder.name}</RowLink>
                    )}
                  </Td>
                  <Td align="right">{holder.count}</Td>
                  <Td>
                    <Instant at={holder.oldest} />
                  </Td>
                  <Td align="right">
                    <Money paise={holder.total} />
                  </Td>
                </tr>
              ))}
            </tbody>
          </Table>

          <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Every collection
          </h2>
          <Table>
            <thead>
              <tr>
                <Th>Collected</Th>
                <Th>Booking</Th>
                <Th>Washer</Th>
                <Th align="right">Amount</Th>
              </tr>
            </thead>
            <tbody>
              {rows.map((row) => (
                <tr key={row.id}>
                  <Td>
                    <Instant at={row.created_at} />
                  </Td>
                  <Td>
                    {row.bookings ? (
                      <RowLink href={`/bookings/${row.bookings.id}`}>
                        {row.bookings.booking_code}
                      </RowLink>
                    ) : (
                      "—"
                    )}
                  </Td>
                  <Td>{row.collector?.full_name ?? "—"}</Td>
                  <Td align="right">
                    <Money paise={row.amount_paise} />
                  </Td>
                </tr>
              ))}
            </tbody>
          </Table>
        </>
      )}
    </div>
  );
}
