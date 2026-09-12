import { createSessionClient } from "@/lib/supabase/session-client";
import { Empty, Failure, PageHeader, Table, Td, Th } from "@/components/ui";
import { requestNow } from "@/lib/now";

/**
 * Who is working, against what has been booked.
 *
 * Seven days of shifts beside seven days of demand. A roster that does not
 * show demand is a calendar, and the only question worth asking of a roster is
 * whether it covers Saturday.
 */

export const dynamic = "force-dynamic";

type Shift = {
  washer_id: string;
  shift_date: string;
  start_time: string;
  end_time: string;
  status: string;
  // Two hops: washer_shifts references washer_profiles, which references
  // profiles. PostgREST will not shortcut it.
  washer_profiles: { profiles: { full_name: string | null } | null } | null;
};

export default async function RosterPage() {
  const supabase = await createSessionClient();

  const now = await requestNow();
  const dates = Array.from({ length: 7 }, (_, offset) =>
    new Date(now + offset * 86400000).toLocaleDateString("en-CA", {
      timeZone: "Asia/Kolkata",
    }),
  );

  const [shiftsResult, bookingsResult] = await Promise.all([
    supabase
      .from("washer_shifts")
      .select(
        "washer_id, shift_date, start_time, end_time, status, washer_profiles(profiles(full_name))",
      )
      .gte("shift_date", dates[0])
      .lte("shift_date", dates[6])
      .order("shift_date", { ascending: true }),
    supabase
      .from("bookings")
      .select("scheduled_start, status")
      .gte("scheduled_start", new Date(`${dates[0]}T00:00:00+05:30`).toISOString())
      .lte("scheduled_start", new Date(`${dates[6]}T23:59:59+05:30`).toISOString())
      .in("status", ["confirmed", "assigned", "washer_en_route", "washer_arrived", "in_progress"])
      .limit(2000),
  ]);

  const shifts = (shiftsResult.data ?? []) as unknown as Shift[];

  const demand = new Map<string, number>();
  for (const row of bookingsResult.data ?? []) {
    const date = new Date(
      (row as { scheduled_start: string }).scheduled_start,
    ).toLocaleDateString("en-CA", { timeZone: "Asia/Kolkata" });
    demand.set(date, (demand.get(date) ?? 0) + 1);
  }

  const shiftsByDate = new Map<string, Shift[]>();
  for (const shift of shifts) {
    const list = shiftsByDate.get(shift.shift_date) ?? [];
    list.push(shift);
    shiftsByDate.set(shift.shift_date, list);
  }

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader title="Roster" subtitle="Next seven days." />

      {shiftsResult.error ? (
        <Failure message={shiftsResult.error.message} />
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Day</Th>
              <Th align="right">Shifts</Th>
              <Th align="right">Jobs booked</Th>
              <Th>Cover</Th>
              <Th>Who</Th>
            </tr>
          </thead>
          <tbody>
            {dates.map((date) => {
              const onShift = (shiftsByDate.get(date) ?? []).filter((shift) =>
                ["scheduled", "started"].includes(shift.status),
              );
              const jobs = demand.get(date) ?? 0;
              // Four jobs a washer a day is the planning assumption. It is a
              // rule of thumb and labelled as one, not a computed truth.
              const covered = onShift.length * 4;
              const short = jobs > covered;

              return (
                <tr key={date} className={short ? "bg-amber-50/60 dark:bg-amber-950/20" : ""}>
                  <Td>{date}</Td>
                  <Td align="right">{onShift.length}</Td>
                  <Td align="right">{jobs}</Td>
                  <Td>
                    {onShift.length === 0 && jobs > 0 ? (
                      <span className="text-rose-600 dark:text-rose-400">
                        nobody rostered
                      </span>
                    ) : short ? (
                      <span className="text-amber-700 dark:text-amber-400">
                        tight — {jobs} jobs, about {covered} covered
                      </span>
                    ) : (
                      <span className="text-warm-500">comfortable</span>
                    )}
                  </Td>
                  <Td>
                    {onShift.length === 0 ? (
                      <span className="text-warm-400">—</span>
                    ) : (
                      <span className="text-xs text-warm-600 dark:text-navy-200">
                        {onShift
                          .map((shift) => shift.washer_profiles?.profiles?.full_name ?? "?")
                          .join(", ")}
                      </span>
                    )}
                  </Td>
                </tr>
              );
            })}
          </tbody>
        </Table>
      )}

      {shifts.length === 0 && (
        <Empty>
          No shifts are rostered. Washers fall back to their weekly
          availability, which dispatch uses when no shift exists for a day.
        </Empty>
      )}
    </div>
  );
}
