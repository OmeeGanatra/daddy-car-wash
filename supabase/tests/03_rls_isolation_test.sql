-- Row Level Security, exercised as real users rather than asserted from the
-- catalogue. Every policy the spec names gets a positive and a negative case.

begin;
select plan(28);

-- ---- fixtures (inserted as superuser, before any role switch) -------------
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('a0000000-0000-0000-0000-000000000001', 'fb_asha_0000000000000000',
   '+919876500011', 'Asha',  'customer'),
  ('a0000000-0000-0000-0000-000000000002', 'fb_vikram_00000000000000',
   '+919876500012', 'Vikram','customer'),
  ('b0000000-0000-0000-0000-000000000001', 'fb_ravi_0000000000000000',
   '+919876500013', 'Ravi',  'washer'),
  ('b0000000-0000-0000-0000-000000000002', 'fb_sunil_000000000000000',
   '+919876500014', 'Sunil', 'washer'),
  ('c0000000-0000-0000-0000-000000000001', 'fb_admin_000000000000000',
   '+919876500015', 'Admin', 'admin');

insert into washer_profiles (user_id, status) values
  ('b0000000-0000-0000-0000-000000000001', 'active'),
  ('b0000000-0000-0000-0000-000000000002', 'active');

insert into zones (id, name, boundary) values
  ('d0000000-0000-0000-0000-000000000001', 'Bandra',
   st_geomfromtext('MULTIPOLYGON(((72.8 19.0,72.9 19.0,72.9 19.1,72.8 19.1,72.8 19.0)))', 4326)::geography);

insert into addresses (id, user_id, line1, landmark, city, state, pincode, location,
                       parking_notes) values
  ('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001',
   '12 Hill Road', 'Near Mehboob Studio', 'Mumbai', 'Maharashtra', '400050',
   st_point(72.85, 19.05)::geography, 'Basement 2, pillar 14');

insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('f0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001',
   'Honda', 'City', 'MH12AB1234', 'sedan');

insert into service_categories (id, name, slug) values
  ('11110000-0000-0000-0000-000000000001', 'Exterior (test)', 'test-exterior');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('22220000-0000-0000-0000-000000000001',
   '11110000-0000-0000-0000-000000000001', 'Foam Wash (test)', 'test-foam-wash', 45);

-- A coherent price snapshot: Rs 499 base, 18% GST of Rs 89.82, rounded up to
-- Rs 589 with an 18 paise round-off. The bookings_total_reconciles CHECK
-- rejects anything that does not add up, so fixtures cannot cheat either.
insert into bookings (id, customer_id, vehicle_id, address_id, zone_id, service_id,
                      scheduled_start, scheduled_end, status,
                      base_price_paise, subtotal_paise, gst_paise,
                      round_off_paise, total_paise) values
  ('33330000-0000-0000-0000-000000000001',
   'a0000000-0000-0000-0000-000000000001',
   'f0000000-0000-0000-0000-000000000001',
   'e0000000-0000-0000-0000-000000000001',
   'd0000000-0000-0000-0000-000000000001',
   '22220000-0000-0000-0000-000000000001',
   now() + interval '2 hours', now() + interval '3 hours', 'confirmed',
   49900, 49900, 8982, 18, 58900);

-- =========================================================================
-- Asha, the owner
-- =========================================================================
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_asha_0000000000000000","role":"authenticated"}';

select is(
  (select count(*)::int from bookings), 1,
  'a customer sees their own booking'
);

select is(
  (select count(*)::int from profiles), 1,
  'a customer sees only their own profile row'
);

select throws_ok(
  $$ update profiles set role = 'admin'
      where id = 'a0000000-0000-0000-0000-000000000001' $$,
  '42501',
  null,
  'a customer cannot promote themselves to admin'
);

select throws_ok(
  $$ update bookings set total_paise = 1
      where id = '33330000-0000-0000-0000-000000000001' $$,
  '42501',
  null,
  'a customer cannot rewrite their own booking total'
);

select throws_ok(
  $$ update bookings set status = 'completed'
      where id = '33330000-0000-0000-0000-000000000001' $$,
  '42501',
  null,
  'a customer cannot move their booking to completed'
);

select throws_ok(
  $$ select start_code_hash from private.booking_secrets $$,
  '42501',
  null,
  'a customer cannot reach the verification code hashes'
);

-- =========================================================================
-- Vikram, a different customer
-- =========================================================================
set local request.jwt.claims = '{"sub":"fb_vikram_00000000000000","role":"authenticated"}';

select is(
  (select count(*)::int from bookings), 0,
  'a customer cannot see another customer''s booking'
);

select is(
  (select count(*)::int from addresses), 0,
  'a customer cannot see another customer''s address'
);

select is(
  (select count(*)::int from vehicles), 0,
  'a customer cannot see another customer''s vehicle'
);

-- =========================================================================
-- Ravi, an unassigned washer
-- =========================================================================
set local request.jwt.claims = '{"sub":"fb_ravi_0000000000000000","role":"authenticated"}';

select is(
  (select count(*)::int from bookings), 0,
  'a washer with no offer and no assignment sees no bookings'
);

select is(
  (select count(*)::int from washer_job_v), 0,
  'and nothing through the job view either'
);

-- =========================================================================
-- Ravi holds a live offer: he may judge it, but not find the door
-- =========================================================================
reset role;
insert into booking_offers (booking_id, washer_id, rank, expires_at) values
  ('33330000-0000-0000-0000-000000000001',
   'b0000000-0000-0000-0000-000000000001', 1, now() + interval '45 seconds');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ravi_0000000000000000","role":"authenticated"}';

select is(
  (select count(*)::int from washer_job_v), 1,
  'a washer holding a live offer can see the job'
);

select is(
  (select line1 from washer_job_v), null,
  'but the street address is redacted before assignment (D013)'
);

select is(
  (select landmark from washer_job_v), 'Near Mehboob Studio',
  'while the landmark stays visible, so distance can be judged'
);

-- =========================================================================
-- Ravi accepts: now he needs the door
-- =========================================================================
reset role;
update bookings
   set status = 'assigned', washer_id = 'b0000000-0000-0000-0000-000000000001'
 where id = '33330000-0000-0000-0000-000000000001';

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ravi_0000000000000000","role":"authenticated"}';

select is(
  (select line1 from washer_job_v), '12 Hill Road',
  'once assigned, the washer gets the full street address'
);

-- The point has to arrive as GeoJSON, not as the raw geography column.
-- PostgREST serialises a geography as WKB hex, `LatLng.fromGeoJson` expects
-- an object, and `WasherJob.fromJson` threw on every row where the address
-- had been revealed — which is every job a washer is actually on. A
-- cancelled booking has a null location and parsed fine, so the list came
-- back holding only the jobs nobody could do and the screen sat on its
-- loading skeleton. Nothing caught it: the fake repository builds
-- `WasherJob` objects directly, so no test had ever fed the model a row
-- shaped the way the server shapes one. See DECISIONS.md D140.
select is(
  (select jsonb_typeof(location) from washer_job_v),
  'object',
  'and the point as a GeoJSON object rather than WKB hex'
);

select is(
  (select location ->> 'type' from washer_job_v),
  'Point',
  'which is a Point, the shape LatLng.fromGeoJson parses'
);

select is(
  (select jsonb_array_length(location -> 'coordinates') from washer_job_v),
  2,
  'with two coordinates in it, longitude first'
);

-- =========================================================================
-- Admin
-- =========================================================================
set local request.jwt.claims = '{"sub":"fb_admin_000000000000000","role":"authenticated"}';

-- Asserted against the fixture booking rather than a total count, so the
-- test says the same thing whether or not the seed has run.
select is(
  (select count(*)::int from bookings
    where id = '33330000-0000-0000-0000-000000000001'), 1,
  'an admin sees a booking belonging to someone else'
);

reset role;
-- ===========================================================================
-- What each party may learn about the other
-- ===========================================================================

-- profiles is self-only, which is right and which means a customer joining to
-- their washer's row gets nothing. Every screen that said "Ravi is on the way"
-- would have said "null is on the way". booking_washer_v is the projection
-- that fixes it, and these assert its edges.

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_asha_0000000000000000","role":"authenticated"}';

select ok(
  not exists (
    select 1 from profiles p
     join bookings b on b.washer_id = p.id
    where b.customer_id = app.current_user_id()
  ),
  'a customer cannot read their washer''s profile row directly — which is why '
  'a plain join renders every washer''s name as null');

select ok(
  not exists (
    select 1 from information_schema.columns
     where table_name = 'booking_washer_v' and column_name like '%phone%'
  ),
  'and the view that replaces it exposes no phone number at all — not masked, '
  'absent');

select ok(
  exists (
    select 1 from information_schema.columns
     where table_name = 'booking_washer_v'
       and column_name = 'washer_first_name'
  ),
  'only a first name, because the surname is somebody''s and recognising a '
  'stranger at your gate does not need it');

-- =========================================================================
-- Removing an address or a vehicle
-- =========================================================================
-- Soft deletes, so nothing referential breaks — the row stays and the booking
-- still resolves it. What would break is the person: deleting the address a
-- washer is driving to, and then asking that washer to deliver to it, reads
-- as a bug from every side at once.
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_asha_0000000000000000","role":"authenticated"}';

select throws_ok(
  $$ update addresses set deleted_at = now()
      where id = 'e0000000-0000-0000-0000-000000000001' $$,
  '55006',
  null,
  'an address a live booking needs cannot be removed'
);

select throws_ok(
  $$ update vehicles set deleted_at = now()
      where id = 'f0000000-0000-0000-0000-000000000001' $$,
  '55006',
  null,
  'nor the car that is about to be washed'
);

-- Renaming is not removing.
select lives_ok(
  $$ update addresses set label = 'Home again'
      where id = 'e0000000-0000-0000-0000-000000000001' $$,
  'but the address can still be edited while it is in use'
);

reset role;
-- Cancelled rather than completed: an earlier case in this file assigns this
-- booking, and assigned -> completed is not a legal move. Terminal is what
-- matters here, not which terminal.
update bookings set status = 'cancelled_by_ops'
 where id = '33330000-0000-0000-0000-000000000001';

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_asha_0000000000000000","role":"authenticated"}';

select lives_ok(
  $$ update addresses set deleted_at = now()
      where id = 'e0000000-0000-0000-0000-000000000001' $$,
  'once the booking is over the address can go — history keeps pointing at '
  'the row it always did'
);

select lives_ok(
  $$ update vehicles set deleted_at = now()
      where id = 'f0000000-0000-0000-0000-000000000001' $$,
  'and so can the car'
);

-- Soft, not hard: the row has to survive or the completed booking that points
-- at it loses its address.
select is(
  (select count(*)::int from addresses
    where id = 'e0000000-0000-0000-0000-000000000001'),
  1, 'a removed address is still there for the bookings that used it');

reset role;

select * from finish();
rollback;
