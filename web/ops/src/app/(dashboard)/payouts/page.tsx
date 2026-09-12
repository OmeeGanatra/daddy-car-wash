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
 * What each washer is owed, and what has been sent.
 *
 * Earnings that have not been paid out are the first column, because a washer
 * chasing their money is the single fastest way to lose supply.
 */

export const dynamic = "force-dynamic";

type Earning = {
  washer_id: string;
  /** What the washer keeps, after commission, TCS and TDS. */
  net_paise: number;
  payout_id: string | null;
  washer_profiles: { profiles: { full_name: string | null } | null } | null;
};

export default async function PayoutsPage() {
  const supabase = await createSessionClient();

  const [earningsResult, payoutsResult] = await Promise.all([
    supabase
      .from("washer_earnings")
      .select(
        "washer_id, net_paise, payout_id, washer_profiles(profiles(full_name))",
      )
      .is("payout_id", null)
      .limit(2000),
    supabase
      .from("payouts")
      .select(
        "id, washer_id, net_paise, status, utr, created_at, washer_profiles(profiles(full_name))",
      )
      .order("created_at", { ascending: false })
      .limit(100),
  ]);

  const earnings = (earningsResult.data ?? []) as unknown as Earning[];

  const owed = new Map<string, { name: string; total: number; jobs: number }>();
  for (const earning of earnings) {
    const existing = owed.get(earning.washer_id) ?? {
      name: earning.washer_profiles?.profiles?.full_name ?? "Unknown",
      total: 0,
      jobs: 0,
    };
    existing.total += earning.net_paise;
    existing.jobs += 1;
    owed.set(earning.washer_id, existing);
  }

  const rows = [...owed.entries()].sort((a, b) => b[1].total - a[1].total);
  const total = rows.reduce((sum, [, row]) => sum + row.total, 0);

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Payouts"
        subtitle="Earnings not yet paid, and the runs that have gone out."
      />

      {earningsResult.error ? (
        <Failure message={earningsResult.error.message} />
      ) : (
        <>
          <div className="mb-6 rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
            <p className="text-xs uppercase tracking-wide text-warm-500">
              Owed to washers
            </p>
            <p className="mt-1 text-2xl font-bold">
              <Money paise={total} />
            </p>
            <p className="mt-1 text-sm text-warm-600 dark:text-navy-200">
              across {rows.length} washer{rows.length === 1 ? "" : "s"}
            </p>
          </div>

          {rows.length === 0 ? (
            <Empty>Nothing outstanding.</Empty>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Washer</Th>
                  <Th align="right">Jobs</Th>
                  <Th align="right">Owed</Th>
                </tr>
              </thead>
              <tbody>
                {rows.map(([id, row]) => (
                  <tr key={id}>
                    <Td>
                      <RowLink href={`/washers/${id}`}>{row.name}</RowLink>
                    </Td>
                    <Td align="right">{row.jobs}</Td>
                    <Td align="right">
                      <Money paise={row.total} />
                    </Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          )}

          <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Recent runs
          </h2>
          {(payoutsResult.data ?? []).length === 0 ? (
            <p className="text-sm text-warm-500">
              No payout has been run yet. The weekly run lands in M7.
            </p>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Raised</Th>
                  <Th>Washer</Th>
                  <Th>Status</Th>
                  <Th>UTR</Th>
                  <Th align="right">Amount</Th>
                </tr>
              </thead>
              <tbody>
                {(payoutsResult.data ?? []).map((payout) => {
                  const row = payout as unknown as {
                    id: string;
                    washer_id: string;
                    net_paise: number;
                    status: string;
                    utr: string | null;
                    created_at: string;
                    washer_profiles: {
                      profiles: { full_name: string | null } | null;
                    } | null;
                  };
                  return (
                    <tr key={row.id}>
                      <Td>
                        <Instant at={row.created_at} />
                      </Td>
                      <Td>
                        <RowLink href={`/washers/${row.washer_id}`}>
                          {row.washer_profiles?.profiles?.full_name ?? "—"}
                        </RowLink>
                      </Td>
                      <Td>
                        <Status value={row.status} />
                      </Td>
                      <Td>
                        <span className="font-mono text-xs">
                          {row.utr ?? "—"}
                        </span>
                      </Td>
                      <Td align="right">
                        <Money paise={row.net_paise} />
                      </Td>
                    </tr>
                  );
                })}
              </tbody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}
