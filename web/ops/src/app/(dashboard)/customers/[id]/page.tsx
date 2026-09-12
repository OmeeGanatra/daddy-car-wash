import { notFound } from "next/navigation";
import { createSessionClient } from "@/lib/supabase/session-client";
import {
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
 * One customer, as support needs them.
 *
 * History first and the wallet ledger beside it, because "where did my refund
 * go" and "why was I charged" are the two calls, and both are answered by
 * those two lists next to each other.
 */

export const dynamic = "force-dynamic";

export default async function CustomerPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const supabase = await createSessionClient();

  const [profileResult, bookingsResult, walletResult, vehiclesResult] =
    await Promise.all([
      supabase
        .from("profiles")
        .select("id, full_name, phone, email, status, created_at")
        .eq("id", id)
        .maybeSingle(),
      supabase
        .from("bookings")
        .select(
          "id, booking_code, status, scheduled_start, total_paise, payment_status",
        )
        .eq("customer_id", id)
        .order("scheduled_start", { ascending: false })
        .limit(50),
      supabase
        .from("wallet_ledger")
        .select("id, direction, amount_paise, reason, created_at")
        .eq("user_id", id)
        .order("created_at", { ascending: false })
        .limit(50),
      supabase
        .from("vehicles")
        .select("id, make, model, registration_no, vehicle_class")
        .eq("user_id", id),
    ]);

  if (profileResult.error) return <Failure message={profileResult.error.message} />;
  if (!profileResult.data) notFound();

  const customer = profileResult.data as {
    full_name: string | null;
    phone: string;
    email: string | null;
    status: string;
    created_at: string;
  };
  const bookings = (bookingsResult.data ?? []) as unknown as {
    id: string;
    booking_code: string;
    status: string;
    scheduled_start: string;
    total_paise: number;
    payment_status: string;
  }[];
  const wallet = (walletResult.data ?? []) as unknown as {
    id: string;
    direction: string;
    amount_paise: number;
    reason: string | null;
    created_at: string;
  }[];

  const balance = wallet.reduce(
    (sum, row) =>
      sum + (row.direction === "credit" ? row.amount_paise : -row.amount_paise),
    0,
  );
  const noShows = bookings.filter(
    (booking) => booking.status === "no_show_customer",
  ).length;
  const spent = bookings
    .filter((booking) => booking.payment_status === "paid")
    .reduce((sum, booking) => sum + booking.total_paise, 0);

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title={customer.full_name ?? "Unnamed customer"}
        subtitle={`${customer.phone}${customer.email ? ` · ${customer.email}` : ""}`}
        action={<Status value={customer.status} />}
      />

      <div className="mb-6 grid gap-3 sm:grid-cols-4">
        <Stat label="Bookings" value={String(bookings.length)} />
        <Stat label="Spent" value={<Money paise={spent} />} />
        <Stat label="Wallet" value={<Money paise={balance} />} />
        <Stat label="No-shows" value={String(noShows)} tone={noShows > 0 ? "warn" : "calm"} />
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        <section className="lg:col-span-2">
          <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Bookings
          </h2>
          <Table>
            <thead>
              <tr>
                <Th>Code</Th>
                <Th>Slot</Th>
                <Th>Status</Th>
                <Th align="right">Total</Th>
              </tr>
            </thead>
            <tbody>
              {bookings.map((booking) => (
                <tr key={booking.id}>
                  <Td>
                    <RowLink href={`/bookings/${booking.id}`}>
                      {booking.booking_code}
                    </RowLink>
                  </Td>
                  <Td>
                    <Instant at={booking.scheduled_start} />
                  </Td>
                  <Td>
                    <Status value={booking.status} />
                  </Td>
                  <Td align="right">
                    <Money paise={booking.total_paise} />
                  </Td>
                </tr>
              ))}
            </tbody>
          </Table>
        </section>

        <aside className="space-y-6">
          <section className="rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
            <h2 className="mb-3 text-xs font-semibold uppercase tracking-wide text-warm-500">
              Wallet
            </h2>
            {wallet.length === 0 ? (
              <p className="text-sm text-warm-500">Nothing yet.</p>
            ) : (
              <ul className="space-y-2 text-sm">
                {wallet.map((row) => (
                  <li key={row.id} className="flex justify-between gap-3">
                    <span>
                      <span className="text-warm-600 dark:text-navy-200">
                        {row.reason ?? row.direction}
                      </span>
                      <span className="block text-xs text-warm-400">
                        <Instant at={row.created_at} />
                      </span>
                    </span>
                    <span
                      className={
                        row.direction === "credit"
                          ? "text-emerald-700 dark:text-emerald-400"
                          : "text-rose-700 dark:text-rose-400"
                      }
                    >
                      {row.direction === "credit" ? "+" : "−"}
                      <Money paise={row.amount_paise} />
                    </span>
                  </li>
                ))}
              </ul>
            )}
          </section>

          <section className="rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
            <h2 className="mb-3 text-xs font-semibold uppercase tracking-wide text-warm-500">
              Vehicles
            </h2>
            <ul className="space-y-2 text-sm">
              {(vehiclesResult.data ?? []).map((vehicle) => {
                const row = vehicle as unknown as {
                  id: string;
                  make: string;
                  model: string;
                  registration_no: string;
                  vehicle_class: string;
                };
                return (
                  <li key={row.id}>
                    {row.make} {row.model}
                    <span className="block font-mono text-xs text-warm-500">
                      {row.registration_no} · {row.vehicle_class}
                    </span>
                  </li>
                );
              })}
            </ul>
          </section>
        </aside>
      </div>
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
      className={`rounded-lg border p-3 ${
        tone === "warn"
          ? "border-amber-300 bg-amber-50 dark:border-amber-800 dark:bg-amber-950/30"
          : "border-warm-200 bg-white dark:border-navy-700 dark:bg-navy-800"
      }`}
    >
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-lg font-bold">{value}</p>
    </div>
  );
}
