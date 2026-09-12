-- Booking creation.
--
-- M2's acceptance criterion: a booking lands in pending_payment with a price
-- snapshot matching the quote to the paisa.

begin;
select plan(20);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('ab000000-0000-4000-8000-000000000001'::uuid, 'fb_create_customer_0000',
   '+919876500051', 'Create Customer', 'customer');

insert into zones (id, name, boundary, travel_fee_paise, surge_multiplier_bps)
values ('ab100000-0000-4000-8000-000000000001'::uuid, 'Create Zone',
  st_geomfromtext('MULTIPOLYGON(((60.0 5.0,60.1 5.0,60.1 5.1,60.0 5.1,60.0 5.0)))', 4326)::geography,
  4000, 12000);

insert into addresses (id, user_id, line1, city, state, pincode, location)
values ('ab200000-0000-4000-8000-000000000001'::uuid,
  'ab000000-0000-4000-8000-000000000001'::uuid,
  '1 Create Road', 'Testville', 'Maharashtra', '400001',
  st_point(60.05, 5.05)::geography);

insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
values ('ab300000-0000-4000-8000-000000000001'::uuid,
  'ab000000-0000-4000-8000-000000000001'::uuid,
  'Honda', 'City', 'MH77AB7777', 'sedan');

insert into service_categories (id, name, slug) values
  ('ab400000-0000-4000-8000-000000000001'::uuid, 'Create', 'create-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('ab500000-0000-4000-8000-000000000001'::uuid,
   'ab400000-0000-4000-8000-000000000001'::uuid, 'Create Wash', 'create-wash', 45);
insert into service_prices (service_id, vehicle_class, base_price_paise) values
  ('ab500000-0000-4000-8000-000000000001'::uuid, 'sedan', 50000);
insert into checklist_items (service_id, label, sort_order) values
  ('ab500000-0000-4000-8000-000000000001'::uuid, 'Wash it', 1),
  ('ab500000-0000-4000-8000-000000000001'::uuid, 'Dry it', 2);
insert into addons (id, name, slug, price_paise, applicable_vehicle_classes)
values ('ab600000-0000-4000-8000-000000000001'::uuid, 'Create Addon',
  'create-addon', 10000, '{sedan}');
insert into coupons (id, code, type, discount_paise, min_order_paise,
                     valid_from, valid_to, usage_limit_per_user)
values ('ab700000-0000-4000-8000-000000000001'::uuid, 'CFLAT', 'flat', 10000, 0,
  now() - interval '1 day', now() + interval '30 days', 1);

-- Slots: one with room, one already full, one in the past, one too soon.
insert into slots (id, zone_id, slot_date, start_time, end_time, capacity,
                   booked_count) values
  ('ab800000-0000-4000-8000-000000000001'::uuid,
   'ab100000-0000-4000-8000-000000000001'::uuid,
   (now() at time zone 'Asia/Kolkata')::date + 2, '10:00', '11:00', 4, 0),
  ('ab800000-0000-4000-8000-000000000002'::uuid,
   'ab100000-0000-4000-8000-000000000001'::uuid,
   (now() at time zone 'Asia/Kolkata')::date + 2, '12:00', '13:00', 1, 1),
  ('ab800000-0000-4000-8000-000000000003'::uuid,
   'ab100000-0000-4000-8000-000000000001'::uuid,
   (now() at time zone 'Asia/Kolkata')::date - 1, '10:00', '11:00', 4, 0),
  ('ab800000-0000-4000-8000-000000000004'::uuid,
   'ab100000-0000-4000-8000-000000000001'::uuid,
   (now() at time zone 'Asia/Kolkata')::date + 2, '14:00', '15:00', 4, 0);

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_create_customer_0000","role":"authenticated"}';

-- ===========================================================================
-- The happy path
-- ===========================================================================
create temp table result as
select public.create_booking(
  'ab500000-0000-4000-8000-000000000001'::uuid,
  'ab300000-0000-4000-8000-000000000001'::uuid,
  'ab200000-0000-4000-8000-000000000001'::uuid,
  array['ab600000-0000-4000-8000-000000000001'::uuid],
  'ab800000-0000-4000-8000-000000000001'::uuid,
  'online', 'CFLAT', 'Please ring the bell'
) as r;

select ok((select r ->> 'booking_id' from result) is not null,
  'a booking is created');
select ok((select r ->> 'booking_code' from result) like 'DCW-%',
  'with a human-readable code');
select is((select r ->> 'status' from result), 'pending_payment',
  'an online booking lands in pending_payment');

-- ---- the snapshot matches the quote, line by line -------------------------
select is(
  (select b.base_price_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  50000::bigint, 'base is the catalogue price for the vehicle class');

select is(
  (select b.addons_price_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  10000::bigint, 'add-ons are summed');

select is(
  (select b.travel_fee_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  4000::bigint, 'travel comes from the zone');

select is(
  (select b.surge_uplift_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  12800::bigint,
  'surge is 20% of base + addons + travel: (500+100+40) x 0.2 = Rs 128');

select is(
  (select b.discount_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  10000::bigint, 'the coupon is applied');

select is(
  (select b.total_paise from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  (select (r -> 'quote' ->> 'total_paise')::bigint from result),
  'the stored total equals the quoted total, to the paisa'
);

select ok(
  (select b.subtotal_paise = b.base_price_paise + b.addons_price_paise
                           + b.travel_fee_paise + b.surge_uplift_paise
                           - b.discount_paise
      and b.total_paise = b.subtotal_paise + b.gst_paise + b.round_off_paise
     from bookings b
    where b.id = (select (r ->> 'booking_id')::uuid from result)),
  'and reconciles against its own lines'
);

-- ---- everything else the transaction is responsible for -------------------
select is(
  (select count(*)::int from booking_addons
    where booking_id = (select (r ->> 'booking_id')::uuid from result)),
  1, 'the add-on is recorded as a line item with its price snapshotted');

select is(
  (select count(*)::int from booking_checklist
    where booking_id = (select (r ->> 'booking_id')::uuid from result)),
  2, 'the service checklist is copied onto the booking');

select is(
  (select count(*)::int from coupon_redemptions
    where booking_id = (select (r ->> 'booking_id')::uuid from result)
      and voided_at is null),
  1, 'the coupon redemption is recorded, which is what enforces its limits');

select is(
  (select booked_count from slots
    where id = 'ab800000-0000-4000-8000-000000000001'::uuid),
  1, 'the slot is claimed');

select is(
  (select count(*)::int from booking_events
    where booking_id = (select (r ->> 'booking_id')::uuid from result)),
  1, 'the transition out of draft is recorded');

reset role;
select is(
  (select count(*)::int from private.booking_secrets
    where booking_id = (select (r ->> 'booking_id')::uuid from result)),
  1, 'verification codes are issued at creation, not at dispatch');
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_create_customer_0000","role":"authenticated"}';

-- ===========================================================================
-- What must be refused
-- ===========================================================================
select throws_ok(
  $$ select public.create_booking(
       'ab500000-0000-4000-8000-000000000001'::uuid,
       'ab300000-0000-4000-8000-000000000001'::uuid,
       'ab200000-0000-4000-8000-000000000001'::uuid,
       '{}', 'ab800000-0000-4000-8000-000000000002'::uuid, 'online') $$,
  '23514', null, 'a full slot is refused'
);

select throws_ok(
  $$ select public.create_booking(
       'ab500000-0000-4000-8000-000000000001'::uuid,
       'ab300000-0000-4000-8000-000000000001'::uuid,
       'ab200000-0000-4000-8000-000000000001'::uuid,
       '{}', 'ab800000-0000-4000-8000-000000000003'::uuid, 'online') $$,
  '23514', null, 'a slot in the past is refused'
);

-- A second use of a single-use coupon is dropped rather than failing the
-- booking: the customer still gets their wash, just at full price.
select lives_ok(
  $$ select public.create_booking(
       'ab500000-0000-4000-8000-000000000001'::uuid,
       'ab300000-0000-4000-8000-000000000001'::uuid,
       'ab200000-0000-4000-8000-000000000001'::uuid,
       '{}', 'ab800000-0000-4000-8000-000000000004'::uuid,
       'online', 'CFLAT') $$,
  'a spent coupon does not fail the booking'
);

select is(
  (select b.discount_paise from bookings b
    where b.slot_id = 'ab800000-0000-4000-8000-000000000004'::uuid),
  0::bigint, 'it is simply not applied'
);

select * from finish();
rollback;
