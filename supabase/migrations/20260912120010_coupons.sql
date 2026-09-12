-- Discounts.
--
-- Flat coupons carry paise, percentage coupons carry basis points. Two columns
-- rather than one polymorphic `value`, with a check that exactly the right one
-- is populated — a single column would need casting at every read and would
-- let a 50%-off coupon be stored as "50 paise" without complaint.

create table coupons (
  id                  uuid primary key default gen_random_uuid(),
  code                text not null,
  type                coupon_type not null,
  discount_paise      bigint,
  discount_bps        integer,
  max_discount_paise  bigint,
  min_order_paise     bigint not null default 0,
  valid_from          timestamptz not null default now(),
  valid_to            timestamptz not null,
  usage_limit_total   integer,
  usage_limit_per_user integer not null default 1,
  first_order_only    boolean not null default false,
  applicable_service_ids uuid[],
  is_active           boolean not null default true,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),

  constraint coupons_flat_has_paise check (
    type <> 'flat' or (discount_paise is not null and discount_paise > 0
                       and discount_bps is null)
  ),
  constraint coupons_percent_has_bps check (
    type <> 'percent' or (discount_bps is not null
                          and discount_bps between 1 and 10000
                          and discount_paise is null)
  ),
  -- An uncapped percentage coupon is how a marketplace gives away a ₹40,000
  -- detail for free.
  constraint coupons_percent_is_capped check (
    type <> 'percent' or max_discount_paise is not null
  ),
  constraint coupons_window_ordered check (valid_to > valid_from),
  constraint coupons_limits_positive check (
    (usage_limit_total is null or usage_limit_total > 0)
    and usage_limit_per_user > 0
  )
);

create unique index coupons_code_key on coupons (upper(code));
create index coupons_active_idx on coupons (is_active, valid_to)
  where is_active;
-- GIN so `applicable_service_ids @> array[...]` uses an index.
create index coupons_services_idx on coupons using gin (applicable_service_ids);
select app.attach_updated_at('coupons');

-- ---------------------------------------------------------------------------

-- One row per use. Voided rather than deleted when a booking is cancelled
-- before dispatch, so redemption analytics stay honest. See D009.
create table coupon_redemptions (
  id             uuid primary key default gen_random_uuid(),
  coupon_id      uuid not null references coupons(id) on delete restrict,
  user_id        uuid not null references profiles(id) on delete restrict,
  booking_id     uuid not null,
  discount_paise bigint not null,
  voided_at      timestamptz,
  void_reason    text,
  created_at     timestamptz not null default now(),

  constraint coupon_redemptions_non_negative check (discount_paise >= 0)
);

-- A booking can hold at most one live redemption.
create unique index coupon_redemptions_booking_key
  on coupon_redemptions (booking_id) where voided_at is null;
create index coupon_redemptions_user_idx
  on coupon_redemptions (coupon_id, user_id) where voided_at is null;
