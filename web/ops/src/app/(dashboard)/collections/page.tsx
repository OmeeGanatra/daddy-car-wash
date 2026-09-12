import { createSessionClient } from "@/lib/supabase/session-client";
import { isoDaysAgo } from "@/lib/now";
import {
  Empty,
  Failure,
  Money,
  PageHeader,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * What came in, by day.
 *
 * Online against cash, because they behave completely differently: online
 * money is already in the account, and cash is in a washer's pocket until
 * somebody hands it over. A single "revenue" number hides the second, which is
 * the one that goes missing.
 */

export const dynamic = "force-dynamic";

type Payment = {
  id: string;
  provider: string;
  status: string;
  amount_paise: number;
  reconciled_at: string | null;
  created_at: string;
};

type Day = {
  date: string;
  online: number;
  cash: number;
  cashUnreconciled: number;
  count: number;
};

export default async function CollectionsPage() {
  const supabase = await createSessionClient();

  // Thirty days. Longer belongs in analytics with a proper aggregate; this
  // screen answers "did today's money arrive".
  const since = await isoDaysAgo(30);

  const [paymentsResult, refundsResult] = await Promise.all([
    supabase
      .from("payments")
      .select("id, provider, status, amount_paise, reconciled_at, created_at")
      .eq("status", "paid")
      .gte("created_at", since)
      .order("created_at", { ascending: false })
      .limit(2000),
    supabase
      .from("refunds")
      .select("amount_paise, status, created_at")
      .gte("created_at", since)
      .limit(2000),
  ]);

  const payments = (paymentsResult.data ?? []) as unknown as Payment[];

  const byDay = new Map<string, Day>();
  for (const payment of payments) {
    // Grouped by IST calendar day. Grouping by UTC would split an evening's
    // takings across two days, every day.
    const date = new Date(payment.created_at).toLocaleDateString("en-CA", {
      timeZone: "Asia/Kolkata",
    });
    const day =
      byDay.get(date) ??
      { date, online: 0, cash: 0, cashUnreconciled: 0, count: 0 };
    if (payment.provider === "cash") {
      day.cash += payment.amount_paise;
      if (!payment.reconciled_at) day.cashUnreconciled += payment.amount_paise;
    } else {
      day.online += payment.amount_paise;
    }
    day.count += 1;
    byDay.set(date, day);
  }

  const days = [...byDay.values()].sort((a, b) => b.date.localeCompare(a.date));
  const online = days.reduce((sum, day) => sum + day.online, 0);
  const cash = days.reduce((sum, day) => sum + day.cash, 0);
  const outstanding = days.reduce((sum, day) => sum + day.cashUnreconciled, 0);
  const refunded = (refundsResult.data ?? [])
    .filter((row) => (row as { status: string }).status === "processed")
    .reduce((sum, row) => sum + (row as { amount_paise: number }).amount_paise, 0);

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader title="Collections" subtitle="Last 30 days, by IST day." />

      {paymentsResult.error ? (
        <Failure message={paymentsResult.error.message} />
      ) : (
        <>
          <div className="mb-6 grid gap-3 sm:grid-cols-4">
            <Stat label="Online" value={<Money paise={online} />} />
            <Stat label="Cash" value={<Money paise={cash} />} />
            <Stat
              label="Cash not handed over"
              value={<Money paise={outstanding} />}
              tone={outstanding > 0 ? "warn" : "calm"}
            />
            <Stat label="Refunded" value={<Money paise={refunded} />} />
          </div>

          {days.length === 0 ? (
            <Empty>Nothing collected in the last 30 days.</Empty>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Day</Th>
                  <Th align="right">Payments</Th>
                  <Th align="right">Online</Th>
                  <Th align="right">Cash</Th>
                  <Th align="right">Outstanding</Th>
                  <Th align="right">Total</Th>
                </tr>
              </thead>
              <tbody>
                {days.map((day) => (
                  <tr key={day.date}>
                    <Td>{day.date}</Td>
                    <Td align="right">{day.count}</Td>
                    <Td align="right">
                      <Money paise={day.online} />
                    </Td>
                    <Td align="right">
                      <Money paise={day.cash} />
                    </Td>
                    <Td align="right">
                      {day.cashUnreconciled > 0 ? (
                        <span className="text-amber-700 dark:text-amber-400">
                          <Money paise={day.cashUnreconciled} />
                        </span>
                      ) : (
                        <span className="text-warm-400">—</span>
                      )}
                    </Td>
                    <Td align="right">
                      <Money paise={day.online + day.cash} />
                    </Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          )}
        </>
      )}
    </div>
  );
}

function Stat({
  label,
  value,
  tone = "calm",
}: {
  label: string;
  value: React.ReactNode;
  tone?: "calm" | "warn";
}) {
  return (
    <div
      className={`rounded-lg border p-4 ${
        tone === "warn"
          ? "border-amber-300 bg-amber-50 dark:border-amber-800 dark:bg-amber-950/30"
          : "border-warm-200 bg-white dark:border-navy-700 dark:bg-navy-800"
      }`}
    >
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-xl font-bold">{value}</p>
    </div>
  );
}
