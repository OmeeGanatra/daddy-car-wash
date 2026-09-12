import Link from "next/link";
import { createSessionClient } from "@/lib/supabase/session-client";
import { requestNow } from "@/lib/now";
import { Failure, Money, PageHeader } from "@/components/ui";

/**
 * What needs someone right now.
 *
 * Not a dashboard of vanity numbers. Each card is a count of things that are
 * waiting on a person, and links straight to the queue holding them — so the
 * first screen of the day answers "what do I do" rather than "how are we
 * doing".
 */

export const dynamic = "force-dynamic";

export default async function DashboardHome() {
  const supabase = await createSessionClient();
  const now = await requestNow();
  const soon = new Date(now + 2 * 3600000).toISOString();

  const [
    undispatched,
    pendingDocs,
    openTickets,
    failedRefunds,
    unreconciledCash,
    liveJobs,
  ] = await Promise.all([
    supabase
      .from("bookings")
      .select("id", { count: "exact", head: true })
      .eq("status", "confirmed")
      .is("washer_id", null)
      .lte("scheduled_start", soon),
    supabase
      .from("washer_documents")
      .select("id", { count: "exact", head: true })
      .eq("status", "pending"),
    supabase
      .from("support_tickets")
      .select("id", { count: "exact", head: true })
      .in("status", ["open", "pending"]),
    supabase
      .from("refunds")
      .select("id", { count: "exact", head: true })
      .eq("status", "failed"),
    supabase
      .from("payments")
      .select("amount_paise")
      .eq("provider", "cash")
      .eq("status", "paid")
      .is("reconciled_at", null)
      .limit(2000),
    supabase
      .from("bookings")
      .select("id", { count: "exact", head: true })
      .in("status", [
        "assigned",
        "washer_en_route",
        "washer_arrived",
        "in_progress",
      ]),
  ]);

  const cash = (unreconciledCash.data ?? []).reduce(
    (sum, row) => sum + (row as { amount_paise: number }).amount_paise,
    0,
  );

  const anyError = [
    undispatched.error,
    pendingDocs.error,
    openTickets.error,
    failedRefunds.error,
    unreconciledCash.error,
    liveJobs.error,
  ].find(Boolean);

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Operations"
        subtitle="Everything below is waiting on a person."
      />

      {anyError && <Failure message={anyError.message} />}

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
        <Card
          href="/dispatch"
          label="Needing a washer"
          value={String(undispatched.count ?? 0)}
          note="confirmed, unassigned, within two hours"
          urgent={(undispatched.count ?? 0) > 0}
        />
        <Card
          href="/live"
          label="Jobs in flight"
          value={String(liveJobs.count ?? 0)}
          note="assigned through in progress"
        />
        <Card
          href="/washers"
          label="Documents to review"
          value={String(pendingDocs.count ?? 0)}
          note="washers waiting on a decision"
          urgent={(pendingDocs.count ?? 0) > 0}
        />
        <Card
          href="/support"
          label="Open tickets"
          value={String(openTickets.count ?? 0)}
          note="open and pending"
          urgent={(openTickets.count ?? 0) > 0}
        />
        <Card
          href="/refunds"
          label="Failed refunds"
          value={String(failedRefunds.count ?? 0)}
          note="customers told their money is coming"
          urgent={(failedRefunds.count ?? 0) > 0}
        />
        <Card
          href="/cod"
          label="Cash outstanding"
          value={<Money paise={cash} />}
          note="collected, not handed over"
          urgent={cash > 0}
        />
      </div>
    </div>
  );
}

function Card({
  href,
  label,
  value,
  note,
  urgent = false,
}: {
  href: string;
  label: string;
  value: React.ReactNode;
  note: string;
  urgent?: boolean;
}) {
  return (
    <Link
      href={href}
      className={`block rounded-lg border p-4 transition-colors ${
        urgent
          ? "border-amber-300 bg-amber-50 hover:bg-amber-100 dark:border-amber-800 dark:bg-amber-950/30 dark:hover:bg-amber-950/50"
          : "border-warm-200 bg-white hover:bg-warm-50 dark:border-navy-700 dark:bg-navy-800 dark:hover:bg-navy-700"
      }`}
    >
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-2xl font-bold tabular-nums">{value}</p>
      <p className="mt-0.5 text-xs text-warm-500">{note}</p>
    </Link>
  );
}
