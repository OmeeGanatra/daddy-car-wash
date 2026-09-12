-- The booking state machine, enforced by trigger.

begin;
select plan(12);

-- ---- fixtures -------------------------------------------------------------
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('11111111-1111-1111-1111-111111111111', 'fb_customer_aaaaaaaaaaaaaaaa',
   '+919876500001', 'Asha', 'customer'),
  ('22222222-2222-2222-2222-222222222222', 'fb_washer_bbbbbbbbbbbbbbbbbb',
   '+919876500002', 'Ravi', 'washer');

insert into zones (id, name, boundary) values
  ('33333333-3333-3333-3333-333333333333', 'Test Zone',
   st_geomfromtext('MULTIPOLYGON(((72.8 19.0,72.9 19.0,72.9 19.1,72.8 19.1,72.8 19.0)))', 4326)::geography);

insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('44444444-4444-4444-4444-444444444444',
   '11111111-1111-1111-1111-111111111111',
   '12 Hill Road', 'Mumbai', 'Maharashtra', '400050',
   st_point(72.85, 19.05)::geography);

insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('55555555-5555-5555-5555-555555555555',
   '11111111-1111-1111-1111-111111111111',
   'Honda', 'City', 'MH12AB1234', 'sedan');

insert into service_categories (id, name, slug) values
  ('66666666-6666-6666-6666-666666666666', 'Exterior (test)', 'test-exterior');

insert into services (id, category_id, name, slug, duration_minutes) values
  ('77777777-7777-7777-7777-777777777777',
   '66666666-6666-6666-6666-666666666666', 'Foam Wash (test)', 'test-foam-wash', 45);

insert into washer_profiles (user_id, status) values
  ('22222222-2222-2222-2222-222222222222', 'active');

insert into bookings (
  id, customer_id, vehicle_id, address_id, zone_id, service_id,
  scheduled_start, scheduled_end, status
) values (
  '88888888-8888-8888-8888-888888888888',
  '11111111-1111-1111-1111-111111111111',
  '55555555-5555-5555-5555-555555555555',
  '44444444-4444-4444-4444-444444444444',
  '33333333-3333-3333-3333-333333333333',
  '77777777-7777-7777-7777-777777777777',
  now() + interval '2 hours', now() + interval '3 hours', 'draft'
);

-- ---- legal transitions ----------------------------------------------------

select lives_ok(
  $$ update bookings set status = 'pending_payment'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  'draft -> pending_payment is allowed'
);

select lives_ok(
  $$ update bookings set status = 'confirmed'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  'pending_payment -> confirmed is allowed'
);

select lives_ok(
  $$ update bookings
        set status = 'assigned',
            washer_id = '22222222-2222-2222-2222-222222222222'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  'confirmed -> assigned is allowed'
);

select lives_ok(
  $$ update bookings set status = 'confirmed', washer_id = null
      where id = '88888888-8888-8888-8888-888888888888' $$,
  'assigned -> confirmed is allowed, which is how reschedule releases a washer (D008)'
);

-- ---- illegal transitions --------------------------------------------------

select throws_ok(
  $$ update bookings set status = 'completed'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  '23514',
  null,
  'confirmed -> completed is rejected: a wash cannot finish before it starts'
);

select throws_ok(
  $$ update bookings set status = 'draft'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  '23514',
  null,
  'confirmed -> draft is rejected: a booking cannot go back to being composed'
);

-- Walk it to a terminal state and prove terminal means terminal.
update bookings set status = 'cancelled_by_customer'
 where id = '88888888-8888-8888-8888-888888888888';

select throws_ok(
  $$ update bookings set status = 'confirmed'
      where id = '88888888-8888-8888-8888-888888888888' $$,
  '23514',
  null,
  'a cancelled booking cannot be revived'
);

-- ---- the event log --------------------------------------------------------

select ok(
  (select count(*) from booking_events
    where booking_id = '88888888-8888-8888-8888-888888888888') = 5,
  'every successful transition wrote exactly one booking_events row'
);

select is(
  (select to_status from booking_events
    where booking_id = '88888888-8888-8888-8888-888888888888'
    order by seq desc limit 1),
  'cancelled_by_customer'::booking_status,
  'the last event records the final status'
);

-- ---- parity with the Dart state machine -----------------------------------

select is(
  (select count(*)::int from booking_transitions),
  32,
  'the transition table holds exactly the 32 edges BookingStateMachine declares'
);

select is_empty(
  $$ select from_status::text from booking_transitions
      where from_status in ('closed','cancelled_by_customer','cancelled_by_ops',
                            'no_show_customer','no_show_washer') $$,
  'terminal states have no outgoing transitions'
);

select is_empty(
  $$ select from_status::text from booking_transitions
      where from_status = to_status $$,
  'no status transitions to itself'
);

select * from finish();
rollback;
