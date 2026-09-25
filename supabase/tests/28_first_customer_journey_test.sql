-- A brand-new customer, start to finish, doing only what the app does.
--
-- Every other suite builds its people as the owner — a profile inserted with
-- its id, a car and an address with user_id spelled out — and then tests one
-- step. That is how the three steps only a first-time customer takes went
-- untested: signing up (D145), adding a car and an address (D148), each
-- broken, each found by the first real phone number rather than by this
-- suite. Here the catalogue is reference data, as it is on the hosted
-- database; everything after that is the phone's own calls, as the phone
-- makes them, in order.

begin;
select plan(9);

-- ---- reference data, as the hosted database has it ------------------------
insert into zones (id, name, boundary, travel_fee_paise) values
  ('ec000000-0000-4000-8000-000000000001', 'Journey Zone',
   st_geomfromtext('MULTIPOLYGON(((65 5,65.1 5,65.1 5.1,65 5.1,65 5)))', 4326)::geography,
   4900);
insert into service_categories (id, name, slug) values
  ('ec100000-0000-4000-8000-000000000001', 'Journey', 'journey-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('ec200000-0000-4000-8000-000000000001', 'ec100000-0000-4000-8000-000000000001',
   'Journey Wash', 'journey-wash', 45);
insert into service_prices (service_id, vehicle_class, base_price_paise) values
  ('ec200000-0000-4000-8000-000000000001', 'sedan', 49900);
select app.ensure_slots();

-- ---- from here, only what a phone does -------------------------------------
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_journey_customer_00000","role":"authenticated","phone_number":"+919876500991"}';

select lives_ok(
  $$ select public.create_my_profile('New Customer', 'customer') $$,
  'signs up');

select lives_ok(
  $$ insert into vehicles (make, model, registration_no, vehicle_class)
     values ('Honda', 'City', 'MH02JN0001', 'sedan') $$,
  'adds a car, sending what the vehicle repository sends');

select lives_ok(
  $$ insert into addresses (line1, city, state, pincode, location)
     values ('1 Journey Road', 'Mumbai', 'Maharashtra', '400050',
             'SRID=4326;POINT(65.05 5.05)') $$,
  'adds an address, sending what the address repository sends');

select is(
  (select zone_name from public.zone_for_point(65.05, 5.05)),
  'Journey Zone', 'the address is found to be serviceable');

select isnt_empty(
  $$ select 1 from slots
      where zone_id = 'ec000000-0000-4000-8000-000000000001'
        and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1 $$,
  'there are times to choose from tomorrow');

create temp table journey_quote as
select public.quote_booking(
  'ec200000-0000-4000-8000-000000000001',
  (select id from vehicles where registration_no = 'MH02JN0001'),
  (select id from addresses where line1 = '1 Journey Road'),
  '{}',
  ((now() at time zone 'Asia/Kolkata')::date + 1 + time '10:00')
    at time zone 'Asia/Kolkata'
) as quote;

select ok(
  (select (quote ->> 'total_paise')::bigint > 49900 from journey_quote),
  'gets a price: the wash, the travel fee and GST');

create temp table journey_booking as
select public.create_booking(
  'ec200000-0000-4000-8000-000000000001',
  (select id from vehicles where registration_no = 'MH02JN0001'),
  (select id from addresses where line1 = '1 Journey Road'),
  '{}',
  (select id from slots
    where zone_id = 'ec000000-0000-4000-8000-000000000001'
      and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1
      and start_time = '10:00'),
  'cod'
) as booking;

select is(
  (select booking ->> 'status' from journey_booking),
  'confirmed', 'books it, to pay in cash on completion');

select is(
  (select count(*)::integer from bookings), 1,
  'and sees exactly that one booking in their list');

reset role;
select is(
  (select b.customer_id from bookings b
    where b.id = (select (booking ->> 'booking_id')::uuid from journey_booking)),
  (select id from profiles where firebase_uid = 'fb_journey_customer_00000'),
  'which belongs to them');

select * from finish();
rollback;
