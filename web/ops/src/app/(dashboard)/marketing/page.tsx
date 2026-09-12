import { createSessionClient } from "@/lib/supabase/session-client";
import { requestNow } from "@/lib/now";
import {
  Empty,
  Failure,
  Instant,
  Money,
  PageHeader,
  Status,
  Table,
  Td,
  Th,
} from "@/components/ui";

/**
 * Coupons, and what they actually cost.
 *
 * Redemptions beside the discount given, because a coupon's redemption count
 * is flattering and its total discount is the truth.
 */

export const dynamic = "force-dynamic";

type Coupon = {
  id: string;
  code: string;
  type: string;
  discount_paise: number | null;
  discount_bps: number | null;
  max_discount_paise: number | null;
  min_order_paise: number;
  usage_limit_total: number | null;
  usage_limit_per_user: number;
  valid_from: string;
  valid_to: string;
  is_active: boolean;
};

export default async function MarketingPage() {
  const supabase = await createSessionClient();

  const [couponsResult, redemptionsResult, templatesResult] = await Promise.all([
    supabase
      .from("coupons")
      .select(
        `id, code, type, discount_paise, discount_bps, max_discount_paise,
         min_order_paise, usage_limit_total, usage_limit_per_user,
         valid_from, valid_to, is_active`,
      )
      .order("valid_to", { ascending: false })
      .limit(100),
    supabase
      .from("coupon_redemptions")
      .select("coupon_id, discount_paise, voided_at")
      .limit(5000),
    supabase
      .from("notification_templates")
      .select("key, category, is_transactional, is_active, title_en")
      .eq("is_transactional", false)
      .order("key", { ascending: true }),
  ]);

  const coupons = (couponsResult.data ?? []) as unknown as Coupon[];
  const now = await requestNow();

  const used = new Map<string, { count: number; discount: number; voided: number }>();
  for (const row of redemptionsResult.data ?? []) {
    const redemption = row as unknown as {
      coupon_id: string;
      discount_paise: number;
      voided_at: string | null;
    };
    const existing =
      used.get(redemption.coupon_id) ?? { count: 0, discount: 0, voided: 0 };
    if (redemption.voided_at) {
      existing.voided += 1;
    } else {
      existing.count += 1;
      existing.discount += redemption.discount_paise;
    }
    used.set(redemption.coupon_id, existing);
  }

  return (
    <div className="mx-auto max-w-6xl">
      <PageHeader
        title="Coupons & campaigns"
        subtitle="Redemption count flatters; total discount is the truth."
      />

      {couponsResult.error ? (
        <Failure message={couponsResult.error.message} />
      ) : coupons.length === 0 ? (
        <Empty>No coupons.</Empty>
      ) : (
        <Table>
          <thead>
            <tr>
              <Th>Code</Th>
              <Th>Offer</Th>
              <Th>Window</Th>
              <Th align="right">Used</Th>
              <Th align="right">Voided</Th>
              <Th align="right">Given away</Th>
              <Th>State</Th>
            </tr>
          </thead>
          <tbody>
            {coupons.map((coupon) => {
              const stats = used.get(coupon.id);
              const expired = new Date(coupon.valid_to).getTime() < now;
              return (
                <tr key={coupon.id}>
                  <Td>
                    <span className="font-mono text-xs font-semibold">
                      {coupon.code}
                    </span>
                  </Td>
                  <Td>
                    {coupon.type === "percent"
                      ? `${(coupon.discount_bps ?? 0) / 100}%`
                      : `₹${(coupon.discount_paise ?? 0) / 100}`}
                    {coupon.max_discount_paise && (
                      <span className="text-xs text-warm-500">
                        {" "}
                        up to ₹{coupon.max_discount_paise / 100}
                      </span>
                    )}
                    <div className="text-xs text-warm-500">
                      min ₹{coupon.min_order_paise / 100} ·{" "}
                      {coupon.usage_limit_per_user} per customer
                    </div>
                  </Td>
                  <Td>
                    <Instant at={coupon.valid_from} /> –{" "}
                    <Instant at={coupon.valid_to} />
                  </Td>
                  <Td align="right">
                    {stats?.count ?? 0}
                    {coupon.usage_limit_total && (
                      <span className="text-warm-400">
                        {" "}
                        / {coupon.usage_limit_total}
                      </span>
                    )}
                  </Td>
                  <Td align="right">
                    {stats?.voided ? (
                      <span className="text-warm-500">{stats.voided}</span>
                    ) : (
                      <span className="text-warm-400">—</span>
                    )}
                  </Td>
                  <Td align="right">
                    <Money paise={stats?.discount ?? 0} />
                  </Td>
                  <Td>
                    <Status
                      value={
                        !coupon.is_active
                          ? "disabled"
                          : expired
                            ? "expired"
                            : "confirmed"
                      }
                    />
                  </Td>
                </tr>
              );
            })}
          </tbody>
        </Table>
      )}

      <h2 className="mb-2 mt-8 text-sm font-semibold uppercase tracking-wide text-warm-600 dark:text-navy-200">
        Marketing messages
      </h2>
      <p className="mb-3 text-sm text-warm-600 dark:text-navy-200">
        These respect the customer&rsquo;s preference and quiet hours. Every
        other template is transactional and does not.
      </p>
      <Table>
        <thead>
          <tr>
            <Th>Key</Th>
            <Th>Title</Th>
            <Th>Active</Th>
          </tr>
        </thead>
        <tbody>
          {(templatesResult.data ?? []).map((template) => {
            const row = template as unknown as {
              key: string;
              title_en: string;
              is_active: boolean;
            };
            return (
              <tr key={row.key}>
                <Td>
                  <span className="font-mono text-xs">{row.key}</span>
                </Td>
                <Td>{row.title_en}</Td>
                <Td>{row.is_active ? "yes" : "no"}</Td>
              </tr>
            );
          })}
        </tbody>
      </Table>
    </div>
  );
}
