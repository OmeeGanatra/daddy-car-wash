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
 * Refunds, failures first.
 *
 * A failed refund is a customer who has been told their money is coming and is
 * watching an account it never reaches. Nothing else on this screen is
 * urgent; that is.
 */

export const dynamic = "force-dynamic";

type Refund = {
  id: string;
  amount_paise: number;
  status: string;
  reason: string | null;
  razorpay_refund_id: string | null;
  created_at: string;
  bookings: { id: string; booking_code: string } | null;
};

export default async function RefundsPage() {
  const supabase = await createSessionClient();

  const { data, error } = await supabase
    .from("refunds")
    .select(
      `id, amount_paise, status, reason, razorpay_refund_id,
       created_at, bookings(id, booking_code)`,
    )
    .order("created_at", { ascending: false })
    .limit(200);

  const refunds = (data ?? []) as unknown as Refund[];
  const failed = refunds.filter((refund) => refund.status === "failed");
  const pending = refunds.filter((refund) =>
    ["pending", "processing"].includes(refund.status),
  );

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader title="Refunds" />

      {error ? (
        <Failure message={error.message} />
      ) : (
        <>
          {failed.length > 0 && (
            <div className="mb-6 rounded-lg border border-rose-300 bg-rose-50 p-4 dark:border-rose-800 dark:bg-rose-950/30">
              <p className="font-semibold text-rose-900 dark:text-rose-200">
                {failed.length} refund{failed.length === 1 ? "" : "s"} failed
              </p>
              <p className="mt-1 text-sm text-rose-800 dark:text-rose-300">
                Each of these is a customer who has been told their money is
                coming.
              </p>
            </div>
          )}

          <div className="mb-6 grid gap-3 sm:grid-cols-3">
            <Stat label="Failed" value={String(failed.length)} tone={failed.length > 0 ? "warn" : "calm"} />
            <Stat label="In flight" value={String(pending.length)} />
            <Stat
              label="Refunded (last 200)"
              value={
                <Money
                  paise={refunds
                    .filter((refund) => refund.status === "processed")
                    .reduce((sum, refund) => sum + refund.amount_paise, 0)}
                />
              }
            />
          </div>

          {refunds.length === 0 ? (
            <Empty>No refunds yet.</Empty>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Raised</Th>
                  <Th>Booking</Th>
                  <Th>Status</Th>
                  <Th>Reason</Th>
                  <Th>Reference</Th>
                  <Th align="right">Amount</Th>
                </tr>
              </thead>
              <tbody>
                {[...failed, ...refunds.filter((r) => r.status !== "failed")].map(
                  (refund) => (
                    <tr
                      key={refund.id}
                      className={
                        refund.status === "failed"
                          ? "bg-rose-50/60 dark:bg-rose-950/20"
                          : ""
                      }
                    >
                      <Td>
                        <Instant at={refund.created_at} />
                      </Td>
                      <Td>
                        {refund.bookings ? (
                          <RowLink href={`/bookings/${refund.bookings.id}`}>
                            {refund.bookings.booking_code}
                          </RowLink>
                        ) : (
                          "—"
                        )}
                      </Td>
                      <Td>
                        <Status value={refund.status} />
                      </Td>
                      <Td>{refund.reason ?? "—"}</Td>
                      <Td>
                        <span className="font-mono text-xs">
                          {refund.razorpay_refund_id ?? "—"}
                        </span>
                      </Td>
                      <Td align="right">
                        <Money paise={refund.amount_paise} />
                      </Td>
                    </tr>
                  ),
                )}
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
          ? "border-rose-300 bg-rose-50 dark:border-rose-800 dark:bg-rose-950/30"
          : "border-warm-200 bg-white dark:border-navy-700 dark:bg-navy-800"
      }`}
    >
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-xl font-bold">{value}</p>
    </div>
  );
}
