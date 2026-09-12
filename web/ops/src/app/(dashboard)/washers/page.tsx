import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  PageHeader,
  RowLink,
  Status,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * The supply side.
 *
 * Applications first, because an unreviewed application is a washer who wanted
 * to work and was ignored — the one thing on this screen with a clock running
 * on it.
 */

export const dynamic = "force-dynamic";

type Washer = {
  user_id: string;
  status: string;
  kyc_status: string;
  supply_model: string;
  vehicle_type: string;
  rating_avg: number | null;
  rating_count: number;
  jobs_completed: number;
  accepted_rate_bps: number;
  created_at: string;
  profiles: { full_name: string | null; phone: string } | null;
};

export default async function WashersPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string }>;
}) {
  const filters = await searchParams;
  const supabase = await createSessionClient();

  let query = supabase
    .from("washer_profiles")
    .select(
      `user_id, status, kyc_status, supply_model, vehicle_type,
       rating_avg, rating_count, jobs_completed, accepted_rate_bps, created_at,
       profiles(full_name, phone)`,
    )
    .order("created_at", { ascending: false })
    .limit(200);

  if (filters.status) query = query.eq("status", filters.status);

  const [washersResult, pendingDocsResult] = await Promise.all([
    query,
    supabase
      .from("washer_documents")
      .select("washer_id")
      .eq("status", "pending"),
  ]);

  const washers = (washersResult.data ?? []) as unknown as Washer[];
  const pendingByWasher = new Map<string, number>();
  for (const row of pendingDocsResult.data ?? []) {
    const id = (row as { washer_id: string }).washer_id;
    pendingByWasher.set(id, (pendingByWasher.get(id) ?? 0) + 1);
  }

  const applicants = washers.filter((washer) =>
    ["applied", "under_review"].includes(washer.status),
  );

  return (
    <div className="mx-auto max-w-7xl">
      <PageHeader
        title="Washers"
        subtitle={`${washers.length} shown${
          applicants.length > 0
            ? ` · ${applicants.length} waiting on a decision`
            : ""
        }`}
      />

      <form className="mb-4 flex gap-2">
        <select
          name="status"
          defaultValue={filters.status ?? ""}
          aria-label="Status"
          className="rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        >
          <option value="">Any status</option>
          {["applied", "under_review", "active", "paused", "blocked"].map(
            (status) => (
              <option key={status} value={status}>
                {status.replaceAll("_", " ")}
              </option>
            ),
          )}
        </select>
        <button
          type="submit"
          className="rounded-md bg-navy-800 px-4 py-1.5 text-sm font-semibold text-white dark:bg-cyan-500 dark:text-navy-900"
        >
          Filter
        </button>
      </form>

      {washersResult.error ? (
        <Failure message={washersResult.error.message} />
      ) : washers.length === 0 ? (
        <Empty>Nobody matches that.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Name</Th>
              <Th>Status</Th>
              <Th>KYC</Th>
              <Th>Engagement</Th>
              <Th align="right">Jobs</Th>
              <Th align="right">Rating</Th>
              <Th align="right">Accepts</Th>
              <Th>Documents</Th>
            </tr>
          </thead>
          <tbody>
            {washers.map((washer) => {
              const pending = pendingByWasher.get(washer.user_id) ?? 0;
              return (
                <tr key={washer.user_id}>
                  <Td>
                    <RowLink href={`/washers/${washer.user_id}`}>
                      {washer.profiles?.full_name ?? "Unnamed"}
                    </RowLink>
                    <div className="font-mono text-xs text-warm-500">
                      {washer.vehicle_type}
                    </div>
                  </Td>
                  <Td>
                    <Status value={washer.status} />
                  </Td>
                  <Td>
                    <Status value={washer.kyc_status} />
                  </Td>
                  <Td>{washer.supply_model}</Td>
                  <Td align="right">{washer.jobs_completed}</Td>
                  <Td align="right">
                    {washer.rating_avg === null ? (
                      <span className="text-warm-400">—</span>
                    ) : (
                      <>
                        {washer.rating_avg}
                        <span className="text-warm-400">
                          {" "}
                          ({washer.rating_count})
                        </span>
                      </>
                    )}
                  </Td>
                  <Td align="right">
                    {(washer.accepted_rate_bps / 100).toFixed(0)}%
                  </Td>
                  <Td>
                    {pending > 0 ? (
                      <span className="rounded bg-amber-100 px-1.5 py-0.5 text-xs font-medium text-amber-900 dark:bg-amber-900/40 dark:text-amber-200">
                        {pending} to review
                      </span>
                    ) : (
                      <span className="text-warm-400">—</span>
                    )}
                  </Td>
                </tr>
              );
            })}
          </tbody>
        </Table>
      )}
    </div>
  );
}
