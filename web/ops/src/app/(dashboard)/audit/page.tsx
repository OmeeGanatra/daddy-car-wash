import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  Instant,
  PageHeader,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * Who changed what.
 *
 * Shows the before and after side by side rather than a diff: these payloads
 * are small, and a diff of two JSON blobs is harder to read at a glance than
 * both of them. What matters is answering "it used to be 2, who made it 3"
 * without anyone opening a SQL client.
 */

export const dynamic = "force-dynamic";

type Entry = {
  id: string;
  action: string;
  entity_type: string;
  entity_id: string | null;
  before: unknown;
  after: unknown;
  created_at: string;
  actor_role: string | null;
  profiles: { full_name: string | null } | null;
};

export default async function AuditPage({
  searchParams,
}: {
  searchParams: Promise<{ action?: string }>;
}) {
  const filters = await searchParams;
  const supabase = await createSessionClient();

  let query = supabase
    .from("audit_log")
    .select(
      "id, action, entity_type, entity_id, before, after, created_at, actor_role, profiles(full_name)",
    )
    .order("created_at", { ascending: false })
    .limit(200);

  if (filters.action) query = query.like("action", `${filters.action}%`);

  const { data, error } = await query;
  const entries = (data ?? []) as unknown as Entry[];

  return (
    <div className="mx-auto max-w-6xl">
      <PageHeader
        title="Audit log"
        subtitle="Every privileged action, newest first."
      />

      <form className="mb-4 flex gap-2">
        <input
          type="search"
          name="action"
          defaultValue={filters.action ?? ""}
          placeholder="booking., washer., config., dispatch."
          aria-label="Action prefix"
          className="w-72 rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        />
        <button
          type="submit"
          className="rounded-md bg-navy-800 px-4 py-1.5 text-sm font-semibold text-white dark:bg-cyan-500 dark:text-navy-900"
        >
          Filter
        </button>
      </form>

      {error ? (
        <Failure message={error.message} />
      ) : entries.length === 0 ? (
        <Empty>Nothing recorded yet.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>When</Th>
              <Th>Who</Th>
              <Th>Action</Th>
              <Th>Before</Th>
              <Th>After</Th>
            </tr>
          </thead>
          <tbody>
            {entries.map((entry) => (
              <tr key={entry.id}>
                <Td>
                  <Instant at={entry.created_at} />
                </Td>
                <Td>
                  {entry.profiles?.full_name ?? (
                    <span className="text-warm-400">system</span>
                  )}
                  {entry.actor_role && (
                    <div className="text-xs text-warm-500">
                      {entry.actor_role}
                    </div>
                  )}
                </Td>
                <Td>
                  <span className="font-mono text-xs">{entry.action}</span>
                  <div className="text-xs text-warm-500">
                    {entry.entity_type}
                  </div>
                </Td>
                <Td>
                  <Json value={entry.before} />
                </Td>
                <Td>
                  <Json value={entry.after} />
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      )}
    </div>
  );
}

function Json({ value }: { value: unknown }) {
  if (value === null || value === undefined) {
    return <span className="text-warm-400">—</span>;
  }
  return (
    <pre className="max-w-64 overflow-x-auto whitespace-pre-wrap break-all font-mono text-[11px] leading-tight text-warm-600 dark:text-navy-200">
      {JSON.stringify(value, null, 1)}
    </pre>
  );
}
