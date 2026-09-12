import { createSessionClient } from "@/lib/supabase/session-client";
import { requestNow } from "@/lib/now";
import { dispatchBooking } from "@/lib/actions/ops";
import { ActionButton } from "@/components/action-form";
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
 * Bookings that are paid for and have nobody coming.
 *
 * The single most urgent screen in the console. Everything here represents a
 * customer who has been charged and is waiting, so the ordering is by how soon
 * their slot is — not by when the booking was made.
 */

export const dynamic = "force-dynamic";

type Pending = {
  id: string;
  booking_code: string;
  status: string;
  scheduled_start: string;
  zones: { name: string } | null;
  services: { name: string } | null;
  booking_offers: {
    id: string;
    rank: number;
    status: string;
    expires_at: string;
    // Two hops: booking_offers.washer_id references washer_profiles, which
    // references profiles. PostgREST will not shortcut it.
    washer_profiles: { profiles: { full_name: string | null } | null } | null;
  }[];
};

export default async function DispatchPage() {
  const supabase = await createSessionClient();

  const { data, error } = await supabase
    .from("bookings")
    .select(
      `id, booking_code, status, scheduled_start,
       zones(name), services(name),
       booking_offers(id, rank, status, expires_at,
                      washer_profiles(profiles(full_name)))`,
    )
    .eq("status", "confirmed")
    .is("washer_id", null)
    .order("scheduled_start", { ascending: true })
    .limit(100);

  const rows = (data ?? []) as unknown as Pending[];
  const now = await requestNow();

  return (
    <div className="mx-auto max-w-6xl">
      <PageHeader
        title="Dispatch"
        subtitle="Paid for, and nobody assigned. Soonest slot first."
      />

      {error ? (
        <Failure message={error.message} />
      ) : rows.length === 0 ? (
        <Empty>Every confirmed booking has a washer. Nothing to do.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Booking</Th>
              <Th>Slot</Th>
              <Th>Zone</Th>
              <Th>Chain</Th>
              <Th>Live offer</Th>
              <Th />
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => {
              const live = row.booking_offers.find(
                (offer) =>
                  offer.status === "offered" &&
                  new Date(offer.expires_at).getTime() > now,
              );
              const asked = row.booking_offers.length;
              const refused = row.booking_offers.filter((offer) =>
                ["declined", "expired"].includes(offer.status),
              ).length;

              return (
                <tr key={row.id}>
                  <Td>
                    <RowLink href={`/bookings/${row.id}`}>
                      {row.booking_code}
                    </RowLink>
                    <div className="text-xs text-warm-500">
                      {row.services?.name}
                    </div>
                  </Td>
                  <Td>
                    <Instant at={row.scheduled_start} />
                  </Td>
                  <Td>{row.zones?.name ?? "—"}</Td>
                  <Td>
                    {asked === 0 ? (
                      <span className="text-warm-400">nobody asked yet</span>
                    ) : (
                      <>
                        {asked} asked, {refused} refused
                      </>
                    )}
                  </Td>
                  <Td>
                    {live ? (
                      <>
                        <div>{live.washer_profiles?.profiles?.full_name ?? "—"}</div>
                        <div className="text-xs text-warm-500">
                          until <Instant at={live.expires_at} withDate={false} />
                        </div>
                      </>
                    ) : (
                      <Status value="no offer" />
                    )}
                  </Td>
                  <Td>
                    {/* Offered again, not force-assigned. The chain knows who is
                        free and who is capable; an operator picking by hand
                        from a list of names does not. */}
                    <ActionButton
                      label={live ? "Skip to next" : "Offer now"}
                      action={async () => {
                        "use server";
                        return dispatchBooking(row.id);
                      }}
                    />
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
