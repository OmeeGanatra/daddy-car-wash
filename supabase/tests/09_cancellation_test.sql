-- Cancellation and refunds.
--
-- The tiers must agree with CancellationPolicy in dcw_core, which is tested
-- independently against the same figures.

begin;
select plan(23);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('ba000000-0000-4000-8000-000000000001'::uuid, 'fb_cancel_customer_000',
   '+919876500061', 'Cancel Customer', 'customer'),
  ('ba000000-0000-4000-8000-000000000002'::uuid, 'fb_cancel_admin_00000',
   '+919876500062', 'Cancel Admin', 'admin'),
  ('ba000000-0000-4000-8000-000000000003'::uuid, 'fb_cancel_washer_0000',
   '+919876500063', 'Cancel Washer', 'washer'),
  -- A second washer: the exclusion constraint refuses one washer on two
  -- overlapping jobs, which is exactly what it is for — so the fixtures that
  -- need a washer each get their own.
  ('ba000000-0000-4000-8000-000000000004'::uuid, 'fb_cancel_washer_0001',
   '+919876500064', 'Other Washer', 'washer');
insert into washer_profiles (user_id, status) values
  ('ba000000-0000-4000-8000-000000000003'::uuid, 'active'),
  ('ba000000-0000-4000-8000-000000000004'::uuid, 'active');

insert into zones (id, name, boundary, travel_fee_paise, surge_multiplier_bps)
values ('ba100000-0000-4000-8000-000000000001'::uuid, 'Cancel Zone',
  st_geomfromtext('MULTIPOLYGON(((50.0 5.0,50.1 5.0,50.1 5.1,50.0 5.1,50.0 5.0)))', 4326)::geography,
  0, 10000);
insert into addresses (id, user_id, line1, city, state, pincode, location)
values ('ba200000-0000-4000-8000-000000000001'::uuid,
  'ba000000-0000-4000-8000-000000000001'::uuid, '1 Road', 'T', 'MH', '400001',
  st_point(50.05, 5.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
values ('ba300000-0000-4000-8000-000000000001'::uuid,
  'ba000000-0000-4000-8000-000000000001'::uuid, 'H', 'C', 'MH55AB5555', 'sedan');
insert into service_categories (id, name, slug) values
  ('ba400000-0000-4000-8000-000000000001'::uuid, 'Cancel', 'cancel-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('ba500000-0000-4000-8000-000000000001'::uuid,
   'ba400000-0000-4000-8000-000000000001'::uuid, 'Cancel Wash', 'cancel-wash', 45);
insert into coupons (id, code, type, discount_paise, min_order_paise,
                     valid_from, valid_to, usage_limit_per_user)
values ('ba700000-0000-4000-8000-000000000001'::uuid, 'CANCELCO', 'flat', 5000,
  0, now() - interval '1 day', now() + interval '30 days', 1);

-- Bookings at Rs 1,236.00 — the figure verified on device — at several stages.
insert into slots (id, zone_id, slot_date, start_time, end_time, capacity, booked_count)
select ('ba800000-0000-4000-8000-00000000000' || n)::uuid,
       'ba100000-0000-4000-8000-000000000001'::uuid,
       (now() at time zone 'Asia/Kolkata')::date + 2,
       (time '08:00' + (n || ' hours')::interval)::time,
       (time '09:00' + (n || ' hours')::interval)::time, 4, 1
from generate_series(1, 5) n;

create function pg_temp.mk(
  suffix text, st booking_status, starts timestamptz, slot_n int
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id, slot_id,
    scheduled_start, scheduled_end, status, washer_id,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise,
    payment_status
  ) values (
    'ba000000-0000-4000-8000-000000000001'::uuid,
    'ba300000-0000-4000-8000-000000000001'::uuid,
    'ba200000-0000-4000-8000-000000000001'::uuid,
    'ba100000-0000-4000-8000-000000000001'::uuid,
    'ba500000-0000-4000-8000-000000000001'::uuid,
    ('ba800000-0000-4000-8000-00000000000' || slot_n)::uuid,
    starts, starts + interval '1 hour', st,
    case when st in ('assigned','washer_en_route','washer_arrived','in_progress')
         then ('ba000000-0000-4000-8000-00000000000'
               || (3 + (slot_n % 2)))::uuid end,
    104700, 104700, 18846, 54, 123600, 'paid'
  ) returning id into v_id;
  return v_id;
end $$;

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_cancel_customer_000","role":"authenticated"}';

-- ===========================================================================
-- The four customer tiers
-- ===========================================================================
reset role;
create temp table ids as select
  pg_temp.mk('free',  'confirmed',       now() + interval '3 hours',  1) as free_id,
  pg_temp.mk('late',  'confirmed',       now() + interval '90 minutes', 2) as late_id,
  pg_temp.mk('route', 'washer_en_route', now() + interval '30 minutes', 3) as route_id,
  pg_temp.mk('there', 'washer_arrived',  now() + interval '10 minutes', 4) as there_id,
  pg_temp.mk('ops',   'confirmed',       now() + interval '30 minutes', 5) as ops_id;

-- Created as superuser, so the role the tests actually run as needs reading
-- rights on it.
grant select on ids to authenticated;

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_cancel_customer_000","role":"authenticated"}';

select is(
  (public.quote_cancellation((select free_id from ids)) ->> 'refund_paise')::bigint,
  123600::bigint, 'outside the window: refunded in full');

select is(
  (public.quote_cancellation((select late_id from ids)) ->> 'refund_paise')::bigint,
  92700::bigint, 'inside the window: 75% of Rs 1,236 is Rs 927');

select is(
  (public.quote_cancellation((select route_id from ids)) ->> 'refund_paise')::bigint,
  61800::bigint, 'washer en route: half');

select is(
  (public.quote_cancellation((select there_id from ids)) ->> 'refund_paise')::bigint,
  0::bigint, 'washer arrived: nothing');

select ok(
  (select (q ->> 'refund_paise')::bigint + (q ->> 'fee_paise')::bigint = 123600
     from (select public.quote_cancellation((select late_id from ids)) as q) s),
  'refund plus fee always equals the total'
);

select ok(
  (public.quote_cancellation((select there_id from ids)) ->> 'reason')
    like '%already arrived%',
  'and the customer is told why before confirming'
);

-- The app switches on the CODE, not the sentence: Postgres has no string
-- catalogue and everything it writes is English. These four values are the
-- contract with CancellationReason in dcw_core, which has a Dart test
-- asserting the same spellings from its side.
select is(
  public.quote_cancellation((select free_id from ids)) ->> 'reason_code',
  'free_window', 'outside the window is coded free_window');

select is(
  public.quote_cancellation((select late_id from ids)) ->> 'reason_code',
  'inside_window', 'inside the window is coded inside_window');

select is(
  public.quote_cancellation((select route_id from ids)) ->> 'reason_code',
  'en_route', 'a travelling washer is coded en_route');

select is(
  public.quote_cancellation((select there_id from ids)) ->> 'reason_code',
  'arrived', 'a washer at the door is coded arrived');

-- The en-route wording used to say "half the amount", hardcoded beside a rate
-- app_config can change. Set cancellation_refund_en_route_bps to 6000 and the
-- sentence became a lie.
select ok(
  (public.quote_cancellation((select route_id from ids)) ->> 'reason')
    not like '%half%',
  'and no sentence states a rate that config can change'
);

-- ===========================================================================
-- Actually cancelling
-- ===========================================================================
select is(
  (public.cancel_booking((select late_id from ids), 'changed my mind')
    ->> 'refund_paise')::bigint,
  92700::bigint, 'cancelling refunds the quoted amount'
);

select is(
  (select status::text from bookings where id = (select late_id from ids)),
  'cancelled_by_customer', 'and moves the booking to cancelled');

select is(
  (select payment_status::text from bookings where id = (select late_id from ids)),
  'partially_refunded', 'a partial refund is recorded as partial');

select is(
  (select cancellation_fee_paise from bookings where id = (select late_id from ids)),
  30900::bigint, 'the retained fee is stored on the booking');

select is(
  (select booked_count from slots
    where id = 'ba800000-0000-4000-8000-000000000002'::uuid),
  0, 'the slot is released back to the pool');

select is(
  (select count(*)::int from booking_events
    where booking_id = (select late_id from ids)),
  1, 'the transition is recorded');

-- ===========================================================================
-- When we cancel
-- ===========================================================================
reset role;
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_cancel_admin_00000","role":"authenticated"}';

create temp table opsresult as
select public.cancel_booking((select ops_id from ids), 'washer unavailable') as r;
grant select on opsresult to authenticated;

select is((select (r ->> 'refund_paise')::bigint from opsresult), 123600::bigint,
  'we refund in full regardless of timing');
select is((select (r ->> 'fee_paise')::bigint from opsresult), 0::bigint,
  'and retain nothing');
select is((select (r ->> 'wallet_credit_paise')::bigint from opsresult),
  10000::bigint, 'plus goodwill credit');
select is(
  (select status::text from bookings where id = (select ops_id from ids)),
  'cancelled_by_ops', 'recorded as our cancellation, not the customer''s');
select is(
  (select balance_after_paise from wallet_ledger
    where booking_id = (select ops_id from ids)),
  10000::bigint, 'the credit lands in the wallet ledger');

-- ===========================================================================
-- What cannot be cancelled
-- ===========================================================================
reset role;
update bookings set status = 'assigned',
       washer_id = 'ba000000-0000-4000-8000-000000000004'::uuid
 where id = (select free_id from ids);
update bookings set status = 'washer_en_route' where id = (select free_id from ids);
update bookings set status = 'washer_arrived' where id = (select free_id from ids);
update bookings set status = 'in_progress' where id = (select free_id from ids);
update bookings set status = 'completed' where id = (select free_id from ids);

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_cancel_customer_000","role":"authenticated"}';

select throws_ok(
  format($$ select public.quote_cancellation(%L) $$, (select free_id from ids)),
  '23514', null,
  'a completed booking can no longer be cancelled'
);

select * from finish();
rollback;
