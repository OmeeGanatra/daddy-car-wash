-- The pricing engine.
--
-- The spec asks for every vehicle class x service, every coupon type, coupon
-- caps, surge, GST rounding edges and a zero-total guard. This is that.

begin;
select plan(24);

-- ---- fixtures -------------------------------------------------------------
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e0000000-0000-4000-8000-000000000001'::uuid, 'fb_quote_customer_00000',
   '+919876500041', 'Quote Customer', 'customer'),
  ('e0000000-0000-4000-8000-000000000002'::uuid, 'fb_quote_repeat_000000',
   '+919876500042', 'Repeat Customer', 'customer');

-- A zone with no surge and no travel fee, so a test can isolate one variable
-- at a time instead of unpicking three at once.
insert into zones (id, name, boundary, travel_fee_paise, surge_multiplier_bps)
values
  ('e1000000-0000-4000-8000-000000000001'::uuid, 'Flat Zone',
   st_geomfromtext('MULTIPOLYGON(((70.0 10.0,70.1 10.0,70.1 10.1,70.0 10.1,70.0 10.0)))', 4326)::geography,
   0, 10000),
  ('e1000000-0000-4000-8000-000000000002'::uuid, 'Surge Zone',
   st_geomfromtext('MULTIPOLYGON(((71.0 11.0,71.1 11.0,71.1 11.1,71.0 11.1,71.0 11.0)))', 4326)::geography,
   5000, 15000);

insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('e2000000-0000-4000-8000-000000000001'::uuid,
   'e0000000-0000-4000-8000-000000000001'::uuid,
   '1 Flat Road', 'Testville', 'Maharashtra', '400001',
   st_point(70.05, 10.05)::geography),
  ('e2000000-0000-4000-8000-000000000002'::uuid,
   'e0000000-0000-4000-8000-000000000001'::uuid,
   '1 Surge Road', 'Testville', 'Maharashtra', '400002',
   st_point(71.05, 11.05)::geography),
  ('e2000000-0000-4000-8000-000000000003'::uuid,
   'e0000000-0000-4000-8000-000000000001'::uuid,
   '1 Nowhere Road', 'Testville', 'Maharashtra', '400003',
   st_point(1.0, 1.0)::geography);

insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
select
  ('e300000' || n || '-0000-4000-8000-000000000001')::uuid,
  'e0000000-0000-4000-8000-000000000001'::uuid,
  'Make', 'Model', 'MH0' || n || 'AB123' || n,
  cls
from (values (0,'hatchback'::vehicle_class), (1,'sedan'), (2,'suv'),
             (3,'luxury'), (4,'bike')) as t(n, cls);

insert into service_categories (id, name, slug) values
  ('e4000000-0000-4000-8000-000000000001'::uuid, 'Quote', 'quote-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('e5000000-0000-4000-8000-000000000001'::uuid,
   'e4000000-0000-4000-8000-000000000001'::uuid, 'Quote Wash', 'quote-wash', 45);

-- Deliberately round numbers so a wrong total is obvious by inspection.
insert into service_prices (service_id, vehicle_class, base_price_paise) values
  ('e5000000-0000-4000-8000-000000000001'::uuid, 'hatchback', 40000),
  ('e5000000-0000-4000-8000-000000000001'::uuid, 'sedan',     50000),
  ('e5000000-0000-4000-8000-000000000001'::uuid, 'suv',       60000),
  ('e5000000-0000-4000-8000-000000000001'::uuid, 'luxury',    80000);
  -- No bike price on purpose: an unpriced combination must be refused.

insert into addons (id, name, slug, price_paise, applicable_vehicle_classes) values
  ('e6000000-0000-4000-8000-000000000001'::uuid, 'Quote Addon', 'quote-addon',
   10000, '{hatchback,sedan,suv,luxury}'),
  ('e6000000-0000-4000-8000-000000000002'::uuid, 'Bike Only', 'quote-bike-addon',
   5000, '{bike}');

insert into coupons (id, code, type, discount_paise, discount_bps,
                     max_discount_paise, min_order_paise, valid_from, valid_to,
                     usage_limit_total, usage_limit_per_user, first_order_only)
values
  ('e7000000-0000-4000-8000-000000000001'::uuid, 'QFLAT', 'flat', 10000, null,
   null, 0, now() - interval '1 day', now() + interval '30 days', null, 1, false),
  ('e7000000-0000-4000-8000-000000000002'::uuid, 'QPCT', 'percent', null, 5000,
   15000, 0, now() - interval '1 day', now() + interval '30 days', null, 1, false),
  ('e7000000-0000-4000-8000-000000000003'::uuid, 'QEXPIRED', 'flat', 10000, null,
   null, 0, now() - interval '30 days', now() - interval '1 day', null, 1, false),
  ('e7000000-0000-4000-8000-000000000004'::uuid, 'QMIN', 'flat', 10000, null,
   null, 999900, now() - interval '1 day', now() + interval '30 days', null, 1, false),
  ('e7000000-0000-4000-8000-000000000005'::uuid, 'QHUGE', 'flat', 9999900, null,
   null, 0, now() - interval '1 day', now() + interval '30 days', null, 1, false);

-- A shorthand so each assertion reads as one line.
create function pg_temp.q(
  vehicle_n int,
  address uuid default 'e2000000-0000-4000-8000-000000000001'::uuid,
  addons uuid[] default '{}',
  coupon text default null
) returns jsonb language sql as $$
  select app.quote_booking(
    'e0000000-0000-4000-8000-000000000001'::uuid,
    'e5000000-0000-4000-8000-000000000001'::uuid,
    ('e300000' || vehicle_n || '-0000-4000-8000-000000000001')::uuid,
    address, addons, now() + interval '1 day', coupon
  )
$$;

-- ===========================================================================
-- Every priced vehicle class
-- ===========================================================================
-- Flat zone: no travel, no surge. total = base + 18% GST, rounded up.
select is((pg_temp.q(0) ->> 'total_paise')::bigint, 47200::bigint,
  'hatchback: Rs 400 + Rs 72 GST = Rs 472');
select is((pg_temp.q(1) ->> 'total_paise')::bigint, 59000::bigint,
  'sedan: Rs 500 + Rs 90 GST = Rs 590');
select is((pg_temp.q(2) ->> 'total_paise')::bigint, 70800::bigint,
  'suv: Rs 600 + Rs 108 GST = Rs 708');
select is((pg_temp.q(3) ->> 'total_paise')::bigint, 94400::bigint,
  'luxury: Rs 800 + Rs 144 GST = Rs 944');

select throws_ok(
  $$ select pg_temp.q(4) $$, 'P0002', null,
  'a class with no price for the service is refused, not priced at zero'
);

-- ===========================================================================
-- Add-ons
-- ===========================================================================
select is(
  (pg_temp.q(1, addons => array['e6000000-0000-4000-8000-000000000001'::uuid])
    ->> 'addons_price_paise')::bigint,
  10000::bigint,
  'an applicable add-on is charged'
);

select is(
  (pg_temp.q(1, addons => array['e6000000-0000-4000-8000-000000000002'::uuid])
    ->> 'addons_price_paise')::bigint,
  0::bigint,
  'an add-on for another vehicle class is silently omitted, never charged'
);

-- ===========================================================================
-- Travel and surge
-- ===========================================================================
select is(
  (pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000002'::uuid)
    ->> 'travel_fee_paise')::bigint,
  5000::bigint,
  'the travel fee comes from the zone the address falls in'
);

select is(
  (pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000002'::uuid)
    ->> 'surge_uplift_paise')::bigint,
  27500::bigint,
  'surge applies to base + addons + travel at 1.5x: (500+0+50) x 0.5 = Rs 275'
);

select is(
  (pg_temp.q(1) ->> 'surge_uplift_paise')::bigint, 0::bigint,
  'a 1.0x zone adds no uplift'
);

select throws_ok(
  $$ select pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000003'::uuid) $$,
  'P0002', null,
  'an address outside every serviceable zone is refused'
);

-- ===========================================================================
-- Coupons
-- ===========================================================================
select is((pg_temp.q(1, coupon => 'QFLAT') ->> 'discount_paise')::bigint,
  10000::bigint, 'a flat coupon takes its face value');

select is((pg_temp.q(1, coupon => 'QPCT') ->> 'discount_paise')::bigint,
  15000::bigint,
  'a percentage coupon is capped: 50% of Rs 500 is Rs 250, capped at Rs 150');

select is((pg_temp.q(1, coupon => 'qflat') ->> 'discount_paise')::bigint,
  10000::bigint, 'codes are case-insensitive, because people type them');

select is((pg_temp.q(1, coupon => 'QNOPE') ->> 'discount_paise')::bigint,
  0::bigint, 'an unknown code discounts nothing');
select is(pg_temp.q(1, coupon => 'QNOPE') ->> 'coupon_error',
  'That code is not valid.',
  'and says why, rather than failing silently');

select is(pg_temp.q(1, coupon => 'QEXPIRED') ->> 'coupon_error',
  'That code has expired.', 'an expired code says so');

select ok(
  (pg_temp.q(1, coupon => 'QMIN') ->> 'coupon_error') like 'Spend at least%',
  'a minimum-order code names the shortfall'
);

-- The zero-total guard: a discount larger than the bill must floor at zero,
-- never invert it into a refund.
select is((pg_temp.q(1, coupon => 'QHUGE') ->> 'discount_paise')::bigint,
  50000::bigint, 'an oversized coupon is clamped to the discountable amount');
select is((pg_temp.q(1, coupon => 'QHUGE') ->> 'subtotal_paise')::bigint,
  0::bigint, 'which floors the subtotal at zero');
select is((pg_temp.q(1, coupon => 'QHUGE') ->> 'total_paise')::bigint,
  0::bigint, 'and the total at zero, never negative');

-- ===========================================================================
-- GST and rounding
-- ===========================================================================
select is((pg_temp.q(1) ->> 'gst_paise')::bigint, 9000::bigint,
  '18% of Rs 500 is Rs 90 exactly');

select is(
  (pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000002'::uuid)
    ->> 'round_off_paise')::bigint,
  (select 100 - ((
     (pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000002'::uuid)
       ->> 'subtotal_paise')::bigint
   + (pg_temp.q(1, address => 'e2000000-0000-4000-8000-000000000002'::uuid)
       ->> 'gst_paise')::bigint) % 100)),
  'round-off is exactly what is needed to reach the next whole rupee'
);

-- The invariant the whole engine exists to hold.
select ok(
  (select
     (q ->> 'total_paise')::bigint =
     (q ->> 'subtotal_paise')::bigint + (q ->> 'gst_paise')::bigint
                                      + (q ->> 'round_off_paise')::bigint
   and (q ->> 'subtotal_paise')::bigint =
     (q ->> 'base_price_paise')::bigint + (q ->> 'addons_price_paise')::bigint
   + (q ->> 'travel_fee_paise')::bigint + (q ->> 'surge_uplift_paise')::bigint
   - (q ->> 'discount_paise')::bigint
   from (select pg_temp.q(1,
           address => 'e2000000-0000-4000-8000-000000000002'::uuid,
           addons => array['e6000000-0000-4000-8000-000000000001'::uuid],
           coupon => 'QPCT') as q) s),
  'every total reconciles against its own lines, with travel, surge and a capped coupon all in play'
);

select * from finish();
rollback;
