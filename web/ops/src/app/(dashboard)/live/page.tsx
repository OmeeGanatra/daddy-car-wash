import { createSessionClient } from "@/lib/supabase/session-client";
import { requestNow } from "@/lib/now";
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
 * Every job happening right now, and what is wrong with it.
 *
 * The point is not the list — it is the flags. An operator opening this at
 * 11am needs to know which of forty jobs needs them, and a table of forty
 * healthy rows with three bad ones hidden in it does not tell them.
 */

export const dynamic = "force-dynamic";

const LIVE = ["assigned", "washer_en_route", "washer_arrived", "in_progress"];

type Job = {
  id: string;
  booking_code: string;
  status: string;
  scheduled_start: string;
  scheduled_end: string;
  total_paise: number;
  payment_mode: string;
  services: { name: string } | null;
  zones: { name: string } | null;
  customer: { full_name: string | null } | null;
  washer: { full_name: string | null } | null;
};

type Flag = { label: string; detail: string };

/**
 * What is wrong with this job, if anything.
 *
 * Thresholds are deliberately generous. A flag that fires on a job that turns
 * out to be fine teaches operators to ignore flags, and an ignored flag is
 * worse than none.
 */
function flagsFor(job: Job, now: number): Flag[] {
  const start = new Date(job.scheduled_start).getTime();
  const end = new Date(job.scheduled_end).getTime();
  const flags: Flag[] = [];
  const minutes = (ms: number) => Math.round(ms / 60000);

  if (job.status === "assigned" && now > start) {
    flags.push({
      label: "Not started",
      detail: `Slot began ${minutes(now - start)} min ago and the washer has not set out.`,
    });
  }
  if (job.status === "washer_en_route" && now > start + 15 * 60000) {
    flags.push({
      label: "Late",
      detail: `${minutes(now - start)} min past the slot, still travelling.`,
    });
  }
  if (job.status === "washer_arrived" && now > start + 20 * 60000) {
    flags.push({
      label: "Stalled",
      detail: `Arrived but not started, ${minutes(now - start)} min past the slot.`,
    });
  }
  if (job.status === "in_progress" && now > end + 30 * 60000) {
    flags.push({
      label: "Overrunning",
      detail: `${minutes(now - end)} min past the expected finish.`,
    });
  }
  return flags;
}

export default async function LivePage() {
  const supabase = await createSessionClient();

  const { data, error } = await supabase
    .from("bookings")
    .select(
      `id, booking_code, status, scheduled_start, scheduled_end,
       total_paise, payment_mode,
       services(name), zones(name),
       customer:profiles!bookings_customer_id_fkey(full_name),
       washer:profiles!bookings_washer_id_fkey(full_name)`,
    )
    .in("status", LIVE)
    .order("scheduled_start", { ascending: true })
    .limit(200);

  const jobs = (data ?? []) as unknown as Job[];
  const now = await requestNow();
  const withFlags = jobs.map((job) => ({ job, flags: flagsFor(job, now) }));
  const troubled = withFlags.filter((row) => row.flags.length > 0);
  const cash = jobs
    .filter((job) => job.payment_mode === "cod")
    .reduce((sum, job) => sum + job.total_paise, 0);

  return (
    <div className="mx-auto max-w-7xl">
      <PageHeader
        title="Command centre"
        subtitle={`${jobs.length} job${jobs.length === 1 ? "" : "s"} in flight`}
      />

      {error ? (
        <Failure message={error.message} />
      ) : (
        <>
          <div className="mb-6 grid gap-3 sm:grid-cols-3">
            <Stat label="In flight" value={String(jobs.length)} />
            <Stat
              label="Needing attention"
              value={String(troubled.length)}
              tone={troubled.length > 0 ? "warn" : "calm"}
            />
            <Stat label="Cash to collect" value={<Money paise={cash} />} />
          </div>

          {troubled.length > 0 && (
            <section className="mb-8">
              <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-rose-700 dark:text-rose-400">
                Needing attention
              </h2>
              <ul className="space-y-2">
                {troubled.map(({ job, flags }) => (
                  <li
                    key={job.id}
                    className="rounded-lg border border-rose-300 bg-rose-50 p-3 text-sm dark:border-rose-800 dark:bg-rose-950/30"
                  >
                    <div className="flex flex-wrap items-baseline gap-2">
                      <RowLink href={`/bookings/${job.id}`}>
                        {job.booking_code}
                      </RowLink>
                      <Status value={job.status} />
                      <span className="text-warm-600 dark:text-navy-200">
                        {job.washer?.full_name ?? "unassigned"} ·{" "}
                        {job.zones?.name}
                      </span>
                    </div>
                    {flags.map((flag) => (
                      <p key={flag.label} className="mt-1 text-rose-900 dark:text-rose-200">
                        <strong>{flag.label}.</strong> {flag.detail}
                      </p>
                    ))}
                  </li>
                ))}
              </ul>
            </section>
          )}

          <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            All live jobs
          </h2>
          {jobs.length === 0 ? (
            <Empty>Nothing is happening right now.</Empty>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Booking</Th>
                  <Th>Slot</Th>
                  <Th>Status</Th>
                  <Th>Washer</Th>
                  <Th>Customer</Th>
                  <Th>Zone</Th>
                  <Th align="right">Value</Th>
                </tr>
              </thead>
              <tbody>
                {withFlags.map(({ job, flags }) => (
                  <tr
                    key={job.id}
                    className={flags.length > 0 ? "bg-rose-50/50 dark:bg-rose-950/20" : ""}
                  >
                    <Td>
                      <RowLink href={`/bookings/${job.id}`}>
                        {job.booking_code}
                      </RowLink>
                    </Td>
                    <Td>
                      <Instant at={job.scheduled_start} />
                    </Td>
                    <Td>
                      <Status value={job.status} />
                    </Td>
                    <Td>{job.washer?.full_name ?? "—"}</Td>
                    <Td>{job.customer?.full_name ?? "—"}</Td>
                    <Td>{job.zones?.name ?? "—"}</Td>
                    <Td align="right">
                      <Money paise={job.total_paise} />
                      {job.payment_mode === "cod" && (
                        <div className="text-xs text-amber-700 dark:text-amber-400">
                          cash
                        </div>
                      )}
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
          ? "border-rose-300 bg-rose-50 dark:border-rose-800 dark:bg-rose-950/30"
          : "border-warm-200 bg-white dark:border-navy-700 dark:bg-navy-800"
      }`}
    >
      <p className="text-xs uppercase tracking-wide text-warm-500">{label}</p>
      <p className="mt-1 text-2xl font-bold tabular-nums">{value}</p>
    </div>
  );
}
