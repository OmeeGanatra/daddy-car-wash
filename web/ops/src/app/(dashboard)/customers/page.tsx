import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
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
 * Customers, searchable by the thing support has in hand: a phone number.
 *
 * Nobody calls quoting a uuid, and almost nobody remembers their booking code
 * when they are annoyed.
 */

export const dynamic = "force-dynamic";

type Customer = {
  id: string;
  full_name: string | null;
  phone: string;
  email: string | null;
  status: string;
  created_at: string;
};

export default async function CustomersPage({
  searchParams,
}: {
  searchParams: Promise<{ q?: string }>;
}) {
  const { q } = await searchParams;
  const supabase = await createSessionClient();

  let query = supabase
    .from("profiles")
    .select("id, full_name, phone, email, status, created_at")
    .eq("role", "customer")
    .order("created_at", { ascending: false })
    .limit(100);

  if (q?.trim()) {
    const term = q.trim();
    query = query.or(`phone.ilike.%${term}%,full_name.ilike.%${term}%`);
  }

  const { data, error } = await query;
  const customers = (data ?? []) as unknown as Customer[];

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader title="Customers" subtitle={`${customers.length} shown`} />

      <form className="mb-4 flex gap-2" role="search">
        <input
          type="search"
          name="q"
          defaultValue={q ?? ""}
          placeholder="Phone number or name"
          aria-label="Phone number or name"
          className="w-72 rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
        />
        <button
          type="submit"
          className="rounded-md bg-navy-800 px-4 py-1.5 text-sm font-semibold text-white dark:bg-cyan-500 dark:text-navy-900"
        >
          Search
        </button>
      </form>

      {error ? (
        <Failure message={error.message} />
      ) : customers.length === 0 ? (
        <Empty>Nobody matches that.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Name</Th>
              <Th>Phone</Th>
              <Th>Email</Th>
              <Th>Status</Th>
              <Th>Joined</Th>
            </tr>
          </thead>
          <tbody>
            {customers.map((customer) => (
              <tr key={customer.id}>
                <Td>
                  <RowLink href={`/customers/${customer.id}`}>
                    {customer.full_name ?? "Unnamed"}
                  </RowLink>
                </Td>
                <Td>
                  <span className="font-mono text-xs">{customer.phone}</span>
                </Td>
                <Td>{customer.email ?? "—"}</Td>
                <Td>
                  <Status value={customer.status} />
                </Td>
                <Td>
                  <Instant at={customer.created_at} />
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
      )}
    </div>
  );
}
