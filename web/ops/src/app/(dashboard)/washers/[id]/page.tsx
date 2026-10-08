import { notFound } from "next/navigation";
import { createSessionClient } from "@/lib/supabase/session-client";
import { approveWasher, reviewDocument, setWasherStatus } from "@/lib/actions/ops";
import { ActionButton, ReasonAction } from "@/components/action-form";
import {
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
 * One washer: who they are, what they have done, and the decisions ops owes
 * them.
 *
 * Deliberately no Aadhaar number anywhere, because the schema does not store
 * one — only the fact that an offline check passed. See the comment on
 * washer_profiles in 20260912120013.
 */

export const dynamic = "force-dynamic";

type Washer = {
  user_id: string;
  status: string;
  kyc_status: string;
  supply_model: string;
  vehicle_type: string;
  capabilities: string[];
  rating_avg: number | null;
  rating_count: number;
  jobs_completed: number;
  accepted_rate_bps: number;
  pan_last4: string | null;
  dl_number_last4: string | null;
  gstin: string | null;
  bank_account_last4: string | null;
  aadhaar_verified_at: string | null;
  created_at: string;
  profiles: { full_name: string | null; phone: string; email: string | null } | null;
};

type Doc = {
  id: string;
  doc_type: string;
  status: string;
  reject_reason: string | null;
  created_at: string;
  reviewed_at: string | null;
};

const NEXT_STATUS: Record<string, { to: string; label: string; tone: "default" | "danger" }[]> = {
  // "approve" is not a status: it verifies the washer and gives them areas and
  // hours as well, which is what makes them dispatchable (D157).
  applied: [
    { to: "approve", label: "Verify and approve", tone: "default" },
    { to: "under_review", label: "Start review", tone: "default" },
    { to: "blocked", label: "Reject", tone: "danger" },
  ],
  under_review: [
    { to: "approve", label: "Verify and approve", tone: "default" },
    { to: "blocked", label: "Reject", tone: "danger" },
  ],
  active: [
    { to: "paused", label: "Pause", tone: "default" },
    { to: "blocked", label: "Block", tone: "danger" },
  ],
  paused: [
    { to: "active", label: "Reinstate", tone: "default" },
    { to: "blocked", label: "Block", tone: "danger" },
  ],
  blocked: [{ to: "active", label: "Unblock", tone: "default" }],
};

export default async function WasherPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const supabase = await createSessionClient();

  const [washerResult, docsResult, jobsResult] = await Promise.all([
    supabase
      .from("washer_profiles")
      .select("*, profiles(full_name, phone, email)")
      .eq("user_id", id)
      .maybeSingle(),
    supabase
      .from("washer_documents")
      .select("id, doc_type, status, reject_reason, created_at, reviewed_at")
      .eq("washer_id", id)
      .order("created_at", { ascending: true }),
    supabase
      .from("bookings")
      .select("id, booking_code, status, scheduled_start, total_paise")
      .eq("washer_id", id)
      .order("scheduled_start", { ascending: false })
      .limit(20),
  ]);

  if (washerResult.error) return <Failure message={washerResult.error.message} />;
  if (!washerResult.data) notFound();

  const washer = washerResult.data as unknown as Washer;
  const docs = (docsResult.data ?? []) as unknown as Doc[];

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title={washer.profiles?.full_name ?? "Unnamed washer"}
        subtitle={`${washer.supply_model} · ${washer.vehicle_type} · joined ${new Date(
          washer.created_at,
        ).toLocaleDateString("en-IN", { timeZone: "Asia/Kolkata" })}`}
        action={<Status value={washer.status} />}
      />

      <section className="mb-8 rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
        <h2 className="mb-3 text-xs font-semibold uppercase tracking-wide text-warm-500">
          Standing
        </h2>
        <div className="flex flex-wrap items-center gap-3">
          {(NEXT_STATUS[washer.status] ?? []).map((option) =>
            option.tone === "danger" ? (
              <div key={option.to} className="w-full max-w-md">
                <ReasonAction
                  label={option.label}
                  placeholder="Why? The washer is told, and this is kept."
                  tone="danger"
                  action={async (reason) => {
                    "use server";
                    return setWasherStatus(id, option.to, reason);
                  }}
                />
              </div>
            ) : (
              <ActionButton
                key={option.to}
                label={option.label}
                action={async () => {
                  "use server";
                  return option.to === "approve"
                    ? approveWasher(id)
                    : setWasherStatus(id, option.to, "");
                }}
              />
            ),
          )}
        </div>
        <p className="mt-3 text-xs text-warm-500">
          A washer with live jobs cannot be blocked or paused. Reassign their
          work first.
        </p>
      </section>

      <div className="grid gap-6 lg:grid-cols-3">
        <section className="lg:col-span-2">
          <h2 className="mb-2 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Documents
          </h2>
          {docs.length === 0 ? (
            <p className="text-sm text-warm-500">Nothing uploaded.</p>
          ) : (
            <ul className="space-y-3">
              {docs.map((doc) => (
                <li
                  key={doc.id}
                  className="rounded-lg border border-warm-200 bg-white p-3 dark:border-navy-700 dark:bg-navy-800"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <p className="text-sm font-medium">
                        {doc.doc_type.replaceAll("_", " ")}
                      </p>
                      <p className="text-xs text-warm-500">
                        Uploaded <Instant at={doc.created_at} />
                        {doc.reviewed_at && (
                          <>
                            {" · reviewed "}
                            <Instant at={doc.reviewed_at} />
                          </>
                        )}
                      </p>
                    </div>
                    <Status value={doc.status} />
                  </div>

                  {doc.reject_reason && (
                    <p className="mt-2 text-xs text-rose-700 dark:text-rose-300">
                      {doc.reject_reason}
                    </p>
                  )}

                  {doc.status === "pending" && (
                    <div className="mt-3 space-y-2">
                      <ActionButton
                        label="Approve"
                        action={async () => {
                          "use server";
                          return reviewDocument(doc.id, true, "");
                        }}
                      />
                      <ReasonAction
                        label="Reject"
                        placeholder="What is wrong with it? The washer sees this."
                        tone="danger"
                        action={async (reason) => {
                          "use server";
                          return reviewDocument(doc.id, false, reason);
                        }}
                      />
                    </div>
                  )}
                </li>
              ))}
            </ul>
          )}

          <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
            Recent jobs
          </h2>
          {(jobsResult.data ?? []).length === 0 ? (
            <p className="text-sm text-warm-500">None yet.</p>
          ) : (
            <Table>
              <thead>
                <tr>
                  <Th>Booking</Th>
                  <Th>Slot</Th>
                  <Th>Status</Th>
                </tr>
              </thead>
              <tbody>
                {(jobsResult.data ?? []).map((job) => {
                  const row = job as unknown as {
                    id: string;
                    booking_code: string;
                    status: string;
                    scheduled_start: string;
                  };
                  return (
                    <tr key={row.id}>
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
                    </tr>
                  );
                })}
              </tbody>
            </Table>
          )}
        </section>

        <aside className="space-y-6">
          <Panel title="Performance">
            <Row
              label="Jobs completed"
              value={String(washer.jobs_completed)}
            />
            <Row
              label="Rating"
              value={
                washer.rating_avg === null
                  ? "no ratings yet"
                  : `${washer.rating_avg} from ${washer.rating_count}`
              }
            />
            <Row
              label="Accepts"
              value={`${(washer.accepted_rate_bps / 100).toFixed(0)}%`}
            />
            <Row label="Works on" value={washer.capabilities.join(", ")} />
          </Panel>

          <Panel title="Verification">
            <Row label="KYC" value={washer.kyc_status} />
            <Row
              label="Aadhaar"
              value={
                washer.aadhaar_verified_at
                  ? "offline check passed"
                  : "not verified"
              }
            />
            <Row
              label="PAN"
              value={washer.pan_last4 ? `•••• ${washer.pan_last4}` : "—"}
            />
            <Row
              label="Licence"
              value={
                washer.dl_number_last4 ? `•••• ${washer.dl_number_last4}` : "—"
              }
            />
            <Row label="GSTIN" value={washer.gstin ?? "not registered"} />
            <Row
              label="Bank"
              value={
                washer.bank_account_last4
                  ? `•••• ${washer.bank_account_last4}`
                  : "not set up"
              }
            />
            <p className="pt-1 text-xs text-warm-400">
              Only the last four digits are stored. The full numbers are never
              held.
            </p>
          </Panel>

          <Panel title="Contact">
            <Row label="Phone" value={washer.profiles?.phone ?? "—"} />
            <Row label="Email" value={washer.profiles?.email ?? "—"} />
          </Panel>
        </aside>
      </div>
    </div>
  );
}

function Panel({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="rounded-lg border border-warm-200 bg-white p-4 dark:border-navy-700 dark:bg-navy-800">
      <h2 className="mb-3 text-xs font-semibold uppercase tracking-wide text-warm-500">
        {title}
      </h2>
      <dl className="space-y-2">{children}</dl>
    </section>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex justify-between gap-4 text-sm">
      <dt className="text-warm-600 dark:text-navy-200">{label}</dt>
      <dd className="text-right">{value}</dd>
    </div>
  );
}
