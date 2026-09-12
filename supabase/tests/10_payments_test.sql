-- Recording payments.
--
-- The webhook is the source of truth, so everything here must survive being
-- delivered twice, out of order, and after the client has already reported
-- the same payment.

begin;
select plan(14);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('bb000000-0000-4000-8000-000000000001'::uuid, 'fb_pay_customer_00000',
   '+919876500071', 'Pay Customer', 'customer');
insert into zones (id, name, boundary) values
  ('bb100000-0000-4000-8000-000000000001'::uuid, 'Pay Zone',
   st_geomfromtext('MULTIPOLYGON(((40.0 4.0,40.1 4.0,40.1 4.1,40.0 4.1,40.0 4.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location)
values ('bb200000-0000-4000-8000-000000000001'::uuid,
  'bb000000-0000-4000-8000-000000000001'::uuid, '1 Road', 'T', 'MH', '400001',
  st_point(40.05, 4.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
values ('bb300000-0000-4000-8000-000000000001'::uuid,
  'bb000000-0000-4000-8000-000000000001'::uuid, 'H', 'C', 'MH66AB6666', 'sedan');
insert into service_categories (id, name, slug) values
  ('bb400000-0000-4000-8000-000000000001'::uuid, 'Pay', 'pay-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('bb500000-0000-4000-8000-000000000001'::uuid,
   'bb400000-0000-4000-8000-000000000001'::uuid, 'Pay Wash', 'pay-wash', 45);
insert into slots (id, zone_id, slot_date, start_time, end_time, capacity, booked_count)
values ('bb800000-0000-4000-8000-000000000001'::uuid,
  'bb100000-0000-4000-8000-000000000001'::uuid,
  (now() at time zone 'Asia/Kolkata')::date + 2, '10:00', '11:00', 4, 1),
  ('bb800000-0000-4000-8000-000000000002'::uuid,
  'bb100000-0000-4000-8000-000000000001'::uuid,
  (now() at time zone 'Asia/Kolkata')::date + 2, '12:00', '13:00', 4, 1);

create function pg_temp.mk(slot uuid, created timestamptz default now())
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id, slot_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise,
    created_at
  ) values (
    'bb000000-0000-4000-8000-000000000001'::uuid,
    'bb300000-0000-4000-8000-000000000001'::uuid,
    'bb200000-0000-4000-8000-000000000001'::uuid,
    'bb100000-0000-4000-8000-000000000001'::uuid,
    'bb500000-0000-4000-8000-000000000001'::uuid,
    slot, now() + interval '2 days', now() + interval '2 days 1 hour',
    'pending_payment', 104700, 104700, 18846, 54, 123600, created
  ) returning id into v_id;
  return v_id;
end $$;

create temp table b as select pg_temp.mk('bb800000-0000-4000-8000-000000000001'::uuid) as id;

-- ===========================================================================
-- The happy path
-- ===========================================================================
select is(
  (app.record_payment((select id from b), 'order_1', 'pay_1', 123600, 'paid',
                      'upi') ->> 'was_new')::boolean,
  true, 'a first webhook records the payment');

select is(
  (select status::text from bookings where id = (select id from b)),
  'confirmed', 'and confirms the booking');

select is(
  (select payment_status::text from bookings where id = (select id from b)),
  'paid', 'marking it paid');

select is(
  (select count(*)::int from booking_events
    where booking_id = (select id from b)),
  1, 'through the transition trigger, so it is recorded');

-- ===========================================================================
-- Delivered twice
-- ===========================================================================
select is(
  (app.record_payment((select id from b), 'order_1', 'pay_1', 123600, 'paid',
                      'upi') ->> 'was_new')::boolean,
  false, 'a retried webhook is recognised as a replay');

select is(
  (select count(*)::int from payments
    where razorpay_payment_id = 'pay_1'),
  1, 'and does not create a second payment row');

select is(
  (select count(*)::int from booking_events
    where booking_id = (select id from b)),
  1, 'nor a second transition');

-- ===========================================================================
-- Out of order
-- ===========================================================================
create temp table b2 as select pg_temp.mk('bb800000-0000-4000-8000-000000000002'::uuid) as id;

-- authorized arrives first, then captured.
select lives_ok(
  $$ select app.record_payment((select id from b2), 'order_2', 'pay_2', 123600,
                               'authorized') $$,
  'an authorized event is accepted'
);
select is(
  (select status::text from bookings where id = (select id from b2)),
  'pending_payment', 'and does not confirm on its own');

select lives_ok(
  $$ select app.record_payment((select id from b2), 'order_2', 'pay_2', 123600,
                               'paid', 'card') $$,
  'the captured event follows'
);
select is(
  (select status::text from bookings where id = (select id from b2)),
  'confirmed', 'and confirms the booking');

-- A late duplicate of the EARLIER event must not undo the capture.
select lives_ok(
  $$ select app.record_payment((select id from b2), 'order_2', 'pay_2', 123600,
                               'authorized') $$,
  'a late authorized replay is accepted'
);
select is(
  (select status::text from payments where razorpay_payment_id = 'pay_2'),
  'paid', 'without moving the payment backwards from paid'
);

-- ===========================================================================
-- Reconciliation
-- ===========================================================================
reset role;
create temp table stale as
select pg_temp.mk('bb800000-0000-4000-8000-000000000001'::uuid,
                  now() - interval '30 minutes') as id;

select ok(
  exists(select 1 from app.stale_pending_payments()
          where booking_id = (select id from stale)),
  'a booking left in pending_payment past the window is picked up for '
  'reconciliation — a phone dying in a basement is not an edge case'
);

select * from finish();
rollback;
