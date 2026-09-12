import { createSessionClient } from "@/lib/supabase/session-client";
import {
  Empty,
  Failure,
  Money,
  PageHeader,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * The price matrix.
 *
 * A grid rather than a list, because the question is never "what does a sedan
 * cost" — it is "is the SUV price right relative to the sedan", and that is
 * only visible when they are on the same row.
 *
 * Read-only for now. Editing prices needs its own function with a
 * grandfathering rule for bookings already taken, and doing it badly is worse
 * than not doing it.
 */

export const dynamic = "force-dynamic";

const CLASSES = ["hatchback", "sedan", "suv", "luxury", "bike"] as const;

type Service = {
  id: string;
  name: string;
  slug: string;
  duration_minutes: number;
  is_active: boolean;
  service_categories: { name: string } | null;
};

export default async function ServicesPage() {
  const supabase = await createSessionClient();

  const [servicesResult, pricesResult, addonsResult] = await Promise.all([
    supabase
      .from("services")
      .select(
        "id, name, slug, duration_minutes, is_active, service_categories(name)",
      )
      .order("sort_order", { ascending: true }),
    supabase
      .from("service_prices")
      .select("service_id, vehicle_class, base_price_paise"),
    supabase
      .from("addons")
      .select("id, name, price_paise, duration_minutes, is_active")
      .order("name", { ascending: true }),
  ]);

  const services = (servicesResult.data ?? []) as unknown as Service[];
  const prices = new Map<string, number>();
  for (const row of pricesResult.data ?? []) {
    const price = row as unknown as {
      service_id: string;
      vehicle_class: string;
      base_price_paise: number;
    };
    prices.set(`${price.service_id}:${price.vehicle_class}`, price.base_price_paise);
  }

  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title="Services & pricing"
        subtitle="Base price before add-ons, travel, surge and GST."
      />

      {servicesResult.error ? (
        <Failure message={servicesResult.error.message} />
      ) : services.length === 0 ? (
        <Empty>No services defined.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Service</Th>
              <Th align="right">Minutes</Th>
              {CLASSES.map((vehicleClass) => (
                <Th key={vehicleClass} align="right">
                  {vehicleClass}
                </Th>
              ))}
            </tr>
          </thead>
          <tbody>
            {services.map((service) => (
              <tr key={service.id} className={service.is_active ? "" : "opacity-50"}>
                <Td>
                  {service.name}
                  <div className="text-xs text-warm-500">
                    {service.service_categories?.name}
                    {!service.is_active && " · inactive"}
                  </div>
                </Td>
                <Td align="right">{service.duration_minutes}</Td>
                {CLASSES.map((vehicleClass) => {
                  const paise = prices.get(`${service.id}:${vehicleClass}`);
                  return (
                    <Td key={vehicleClass} align="right">
                      {paise === undefined ? (
                        // Not a zero. A class with no row is a class this
                        // service is not offered for, and the funnel will not
                        // show it — which is different from being free.
                        <span className="text-warm-400">not offered</span>
                      ) : (
                        <Money paise={paise} />
                      )}
                    </Td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </Table>
      )}

      <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
        Add-ons
      </h2>
      <Table>
        <thead>
          <tr>
            <Th>Add-on</Th>
            <Th align="right">Minutes</Th>
            <Th align="right">Price</Th>
          </tr>
        </thead>
        <tbody>
          {(addonsResult.data ?? []).map((addon) => {
            const row = addon as unknown as {
              id: string;
              name: string;
              price_paise: number;
              duration_minutes: number;
              is_active: boolean;
            };
            return (
              <tr key={row.id} className={row.is_active ? "" : "opacity-50"}>
                <Td>
                  {row.name}
                  {!row.is_active && (
                    <span className="text-xs text-warm-500"> · inactive</span>
                  )}
                </Td>
                <Td align="right">{row.duration_minutes}</Td>
                <Td align="right">
                  <Money paise={row.price_paise} />
                </Td>
              </tr>
            );
          })}
        </tbody>
      </Table>
    </div>
  );
}
