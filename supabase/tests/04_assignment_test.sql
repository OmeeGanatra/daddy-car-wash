-- The double-booking guard.
--
-- This asserts the constraint itself. The 50-way parallel race the spec asks
-- for lives in tools/concurrency_test.sh, because pgTAP runs in one session
-- and cannot produce genuine contention.

begin;
select plan(6);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('a1000000-0000-0000-0000-000000000001', 'fb_cust_x00000000000000', '+919876500021', 'Asha', 'customer'),
  ('b1000000-0000-0000-0000-000000000001', 'fb_wash_x00000000000000', '+919876500022', 'Ravi', 'washer');
insert into washer_profiles (user_id, status) values
  ('b1000000-0000-0000-0000-000000000001', 'active');
insert into zones (id, name, boundary) values
  ('d1000000-0000-0000-0000-000000000001', 'Z',
   st_geomfromtext('MULTIPOLYGON(((72.8 19.0,72.9 19.0,72.9 19.1,72.8 19.1,72.8 19.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('e1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(72.85, 19.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('f1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001',
   'Honda', 'City', 'MH12AB1234', 'sedan');
insert into service_categories (id, name, slug) values
  ('11100000-0000-0000-0000-000000000001', 'Exterior', 'ext');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('22200000-0000-0000-0000-000000000001', '11100000-0000-0000-0000-000000000001',
   'Foam', 'foam', 45);

-- Two bookings whose windows overlap.
insert into bookings (id, customer_id, vehicle_id, address_id, zone_id, service_id,
                      scheduled_start, scheduled_end, status) values
  ('33300000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001',
   'f1000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001',
   'd1000000-0000-0000-0000-000000000001', '22200000-0000-0000-0000-000000000001',
   '2026-10-01 09:00+05:30', '2026-10-01 10:00+05:30', 'confirmed'),
  ('33300000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001',
   'f1000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001',
   'd1000000-0000-0000-0000-000000000001', '22200000-0000-0000-0000-000000000001',
   '2026-10-01 09:30+05:30', '2026-10-01 10:30+05:30', 'confirmed'),
  -- Far enough away to be legitimate: starts 09:00 the next day.
  ('33300000-0000-0000-0000-000000000003', 'a1000000-0000-0000-0000-000000000001',
   'f1000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001',
   'd1000000-0000-0000-0000-000000000001', '22200000-0000-0000-0000-000000000001',
   '2026-10-02 09:00+05:30', '2026-10-02 10:00+05:30', 'confirmed'),
  -- Starts 10:10, within the 20-minute travel buffer after the first ends.
  ('33300000-0000-0000-0000-000000000004', 'a1000000-0000-0000-0000-000000000001',
   'f1000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001',
   'd1000000-0000-0000-0000-000000000001', '22200000-0000-0000-0000-000000000001',
   '2026-10-01 10:10+05:30', '2026-10-01 11:10+05:30', 'confirmed');

select lives_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000001' $$,
  'the first assignment succeeds'
);

select throws_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000002' $$,
  '23P01',
  null,
  'an overlapping assignment to the same washer is rejected by the database'
);

select throws_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000004' $$,
  '23P01',
  null,
  'a job starting inside the travel buffer is rejected too, not just a literal overlap'
);

select lives_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000003' $$,
  'a job on another day is unaffected'
);

-- Releasing the washer frees the window again, which is what makes reschedule
-- and reassignment work.
update bookings set status = 'confirmed', washer_id = null
 where id = '33300000-0000-0000-0000-000000000001';

select lives_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000002' $$,
  'once the first booking releases the washer, the overlapping one can be assigned'
);

-- A cancelled booking must not keep holding the slot.
update bookings set status = 'cancelled_by_ops'
 where id = '33300000-0000-0000-0000-000000000002';

select lives_ok(
  $$ update bookings set status = 'assigned',
         washer_id = 'b1000000-0000-0000-0000-000000000001'
      where id = '33300000-0000-0000-0000-000000000001' $$,
  'a cancelled booking stops reserving the washer'
);

select * from finish();
rollback;
