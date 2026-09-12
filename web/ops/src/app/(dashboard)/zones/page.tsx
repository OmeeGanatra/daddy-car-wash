import { createSessionClient } from "@/lib/supabase/session-client";
import { todayIst } from "@/lib/now";
import {
  Empty,
  Failure,
  PageHeader,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * Where we operate, and how full it is.
 *
 * Slot capacity against bookings taken, because the useful question is not
 * "what zones exist" but "which zone is about to run out of Saturday
 * morning".
 */

export const dynamic = "force-dynamic";

type Zone = {
  id: string;
  name: string;
  is_serviceable: boolean;
  surge_multiplier_bps: number;
  travel_fee_paise: number;
};

type Slot = {
  zone_id: string;
  slot_date: string;
  capacity: number;
  booked_count: number;
};

export default async function ZonesPage() {
  const supabase = await createSessionClient();

  const today = await todayIst();

  const [zonesResult, slotsResult, washersResult] = await Promise.all([
    supabase
      .from("zones")
      .select("id, name, is_serviceable, surge_multiplier_bps, travel_fee_paise")
      .order("name", { ascending: true }),
    supabase
      .from("slots")
      .select("zone_id, slot_date, capacity, booked_count")
      .gte("slot_date", today)
      .order("slot_date", { ascending: true }),
    supabase.from("washer_zones").select("zone_id"),
  ]);

  const zones = (zonesResult.data ?? []) as unknown as Zone[];
  const slots = (slotsResult.data ?? []) as unknown as Slot[];

  const washersPerZone = new Map<string, number>();
  for (const row of washersResult.data ?? []) {
    const id = (row as { zone_id: string }).zone_id;
    washersPerZone.set(id, (washersPerZone.get(id) ?? 0) + 1);
  }

  const capacityByZone = new Map<string, { capacity: number; booked: number }>();
  for (const slot of slots) {
    const existing =
      capacityByZone.get(slot.zone_id) ?? { capacity: 0, booked: 0 };
    existing.capacity += slot.capacity;
    existing.booked += slot.booked_count;
    capacityByZone.set(slot.zone_id, existing);
  }

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Zones & slots"
        subtitle="Capacity from today onwards."
      />

      {zonesResult.error ? (
        <Failure message={zonesResult.error.message} />
      ) : zones.length === 0 ? (
        <Empty>No zones defined.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Zone</Th>
              <Th align="right">Washers</Th>
              <Th align="right">Surge</Th>
              <Th align="right">Travel</Th>
              <Th align="right">Slots ahead</Th>
              <Th align="right">Taken</Th>
              <Th>Fill</Th>
            </tr>
          </thead>
          <tbody>
            {zones.map((zone) => {
              const capacity = capacityByZone.get(zone.id);
              const washers = washersPerZone.get(zone.id) ?? 0;
              const fill =
                capacity && capacity.capacity > 0
                  ? Math.round((capacity.booked / capacity.capacity) * 100)
                  : 0;
              return (
                <tr key={zone.id} className={zone.is_serviceable ? "" : "opacity-50"}>
                  <Td>
                    {zone.name}
                    {!zone.is_serviceable && (
                      <span className="text-xs text-warm-500"> · not serviceable</span>
                    )}
                  </Td>
                  <Td align="right">
                    {washers === 0 ? (
                      // A live zone with nobody in it takes bookings nobody
                      // can serve, which is worse than not offering it.
                      <span className="text-rose-600 dark:text-rose-400">
                        none
                      </span>
                    ) : (
                      washers
                    )}
                  </Td>
                  <Td align="right">
                    ×{(zone.surge_multiplier_bps / 10000).toFixed(2)}
                  </Td>
                  <Td align="right">₹{zone.travel_fee_paise / 100}</Td>
                  <Td align="right">{capacity?.capacity ?? 0}</Td>
                  <Td align="right">{capacity?.booked ?? 0}</Td>
                  <Td>
                    <div className="flex items-center gap-2">
                      <div className="h-2 w-24 overflow-hidden rounded-full bg-warm-200 dark:bg-navy-700">
                        <div
                          className={`h-full ${
                            fill >= 90
                              ? "bg-rose-500"
                              : fill >= 70
                                ? "bg-amber-500"
                                : "bg-emerald-500"
                          }`}
                          style={{ width: `${Math.min(100, fill)}%` }}
                        />
                      </div>
                      <span className="text-xs tabular-nums">{fill}%</span>
                    </div>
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
