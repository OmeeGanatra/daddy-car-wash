-- Postgres money arithmetic must agree with dcw_core's Paise to the paisa.
-- Every expectation here is copied from packages/dcw_core/test/money/paise_test.dart.

begin;
select plan(14);

-- ---- scale_bps: half-up, matching Paise.scaleBps -------------------------
select is(app.scale_bps(68600, 1800), 12348::bigint,
  '18% GST on Rs 686.00 is Rs 123.48');
select is(app.scale_bps(5, 1000), 1::bigint,
  '0.5 paise rounds up to 1');
select is(app.scale_bps(15, 1000), 2::bigint,
  '1.5 paise rounds up to 2');
select is(app.scale_bps(25, 1000), 3::bigint,
  '2.5 paise rounds up to 3, not to even -- half-up, not bankers');
select is(app.scale_bps(24, 1000), 2::bigint,
  '2.4 paise rounds down to 2');
select is(app.scale_bps(-25, 1000), -2::bigint,
  'negative ties round toward positive infinity');
select is(app.scale_bps(49900, 12000), 59880::bigint,
  'the IEEE-754 case: 49900 x 1.2 is exactly 59880, not 59880.000000000007');
select is(app.scale_bps(100000000, 1800), 18000000::bigint,
  'large amounts stay exact');
select is(app.scale_bps(49900, 0), 0::bigint, 'zero rate yields zero');

-- ---- surge_uplift --------------------------------------------------------
select is(app.surge_uplift(64800, 12000), 12960::bigint,
  '1.2x on Rs 648 yields Rs 129.60 of uplift');
select is(app.surge_uplift(64800, 10000), 0::bigint,
  '1.0x yields no uplift');

-- ---- round_up_adjustment -------------------------------------------------
select is(app.round_up_adjustment(80948), 52::bigint,
  'Rs 809.48 needs 52 paise to reach Rs 810');
select is(app.round_up_adjustment(80900), 0::bigint,
  'a whole rupee needs no adjustment');

-- ---- the full worked example from the build spec, §4.2 -------------------
-- Surge applies to base + addons + travel, per the owner's call on D028.
select is(
  (with lines as (
     select 49900::bigint as base, 14900::bigint as addon,
            4900::bigint as travel, 15000::bigint as discount
   ),
   priced as (
     select base, addon, travel, discount,
            app.surge_uplift(base + addon + travel, 12000) as surge
       from lines
   ),
   totalled as (
     select base + addon + travel + surge - discount as subtotal from priced
   )
   select subtotal + app.scale_bps(subtotal, 1800)
        + app.round_up_adjustment(subtotal + app.scale_bps(subtotal, 1800))
     from totalled),
  81000::bigint,
  'the spec worked example totals Rs 810.00 after round-up, matching dcw_core'
);

select * from finish();
rollback;
