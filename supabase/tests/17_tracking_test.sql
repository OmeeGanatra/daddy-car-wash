-- Live tracking.
--
-- The privacy properties are the point. A washer's position is visible to one
-- customer, for the duration of one job, and not a minute longer — and a
-- washer app with a stuck timer must not be able to log where its owner went
-- on their day off.

begin;
select plan(20);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('a2000000-0000-4000-8000-000000000001', 'fb_trk_cust_000000000', '+919876500401', 'Asha', 'customer'),
  ('a2000000-0000-4000-8000-000000000002', 'fb_trk_nosy_000000000', '+919876500402', 'Nosy', 'customer'),
  ('a2000000-0000-4000-8000-000000000011', 'fb_trk_w1_00000000000', '+919876500411', 'Ravi', 'washer');
insert into washer_profiles (user_id, status, kyc_status) values
  ('a2000000-0000-4000-8000-000000000011', 'active', 'verified');
insert into zones (id, name, boundary) values
  ('a2100000-0000-4000-8000-000000000001', 'Trk Zone',
   st_geomfromtext('MULTIPOLYGON(((70.0 7.0,70.1 7.0,70.1 7.1,70.0 7.1,70.0 7.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('a2200000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(70.05, 7.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('a2300000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH17AB1717', 'sedan');
insert into service_categories (id, name, slug) values
  ('a2400000-0000-4000-8000-000000000001', 'Trk', 'trk-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('a2500000-0000-4000-8000-000000000001', 'a2400000-0000-4000-8000-000000000001',
   'Trk Wash', 'trk-wash', 60);

-- Each booking gets its own window: one washer holds all of them, and the
-- exclusion constraint quite rightly refuses overlapping assignments.
create function pg_temp.mk(
  st booking_status default 'washer_en_route',
  hours_out integer default 1
)
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status, washer_id,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'a2000000-0000-4000-8000-000000000001', 'a2300000-0000-4000-8000-000000000001',
    'a2200000-0000-4000-8000-000000000001', 'a2100000-0000-4000-8000-000000000001',
    'a2500000-0000-4000-8000-000000000001',
    now() + (hours_out || ' hours')::interval,
    now() + ((hours_out + 1) || ' hours')::interval, st,
    'a2000000-0000-4000-8000-000000000011',
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  return v_id;
end $$;

create temp table live as select pg_temp.mk() as id;
grant select on live to authenticated;

-- Measured here, as superuser: addresses are owner-only, so a washer cannot
-- read the row to check the view's arithmetic against it.
create temp table expected_distance as
  select round(st_distance(
           st_point(72.89, 19.09)::geography, a.location))::integer as metres
    from addresses a
   where a.id = 'a2200000-0000-4000-8000-000000000001';
grant select on expected_distance to authenticated;

-- ===========================================================================
-- Recording
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';

select lives_ok(
  format($$select public.record_location(%L, 19.05, 72.85, 90, 8.3, 12)$$,
    (select id from live)),
  'the assigned washer can record a position');

reset role;

select is(
  (select count(*)::integer from washer_locations
    where booking_id = (select id from live)),
  1, 'and it lands');

select ok(
  (select abs(st_y(location::geometry) - 19.05) < 0.0001
     from washer_locations where booking_id = (select id from live)),
  'at the latitude given — longitude-first is a PostGIS trap that puts Mumbai '
  'in the Indian Ocean');

select ok(
  (select abs(st_x(location::geometry) - 72.85) < 0.0001
     from washer_locations where booking_id = (select id from live)),
  'and the longitude');

-- ===========================================================================
-- Downsampling
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';

select public.record_location((select id from live), 19.06, 72.86);
select public.record_location((select id from live), 19.07, 72.87);
select public.record_location((select id from live), 19.08, 72.88);

reset role;

select is(
  (select count(*)::integer from washer_locations
    where booking_id = (select id from live)),
  1, 'a burst inside the sampling window is dropped — the client is not '
  'trusted to throttle itself, and a buggy build must not be able to fill a '
  'partition');

-- Age the row past the window and the next point is kept.
update washer_locations set recorded_at = now() - interval '1 minute'
 where booking_id = (select id from live);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';
select public.record_location((select id from live), 19.09, 72.89);
reset role;

select is(
  (select count(*)::integer from washer_locations
    where booking_id = (select id from live)),
  2, 'once the window has passed, the next point is recorded');

-- ===========================================================================
-- Who may record
-- ===========================================================================

create temp table idle as select pg_temp.mk('assigned', 6) as id;
grant select on idle to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.record_location(%L, 19.05, 72.85)$$,
    (select id from idle)),
  'P0002',
  'Not found',
  'a job that has not started yet cannot be tracked — a washer is not on the '
  'clock until they set out');

reset role;

create temp table done as select pg_temp.mk('completed', 12) as id;
grant select on done to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.record_location(%L, 19.05, 72.85)$$,
    (select id from done)),
  'P0002',
  'Not found',
  'and a finished one cannot either — this is the check that stops a stuck '
  'timer logging a washer''s evening');

set local request.jwt.claims = '{"sub":"fb_trk_cust_000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.record_location(%L, 19.05, 72.85)$$,
    (select id from live)),
  'P0002',
  'Not found',
  'a customer cannot forge their washer''s position');

reset role;

-- ===========================================================================
-- Who may watch
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_cust_000000000","role":"authenticated"}';

select is(
  (select count(*)::integer from booking_washer_position_v
    where booking_id = (select id from live)),
  1, 'the customer sees their washer');

select ok(
  (select abs(latitude - 19.09) < 0.0001 from booking_washer_position_v
    where booking_id = (select id from live)),
  'at the most recent point, not the first');

-- The doorstep, so the map can draw both ends of the journey. It is the
-- customer's own address; withholding it from them would be theatre.
select ok(
  (select abs(destination_latitude - 7.05) < 0.0001
     from booking_washer_position_v where booking_id = (select id from live)),
  'the view returns the destination the washer is heading for');

select ok(
  (select abs(destination_longitude - 70.05) < 0.0001
     from booking_washer_position_v where booking_id = (select id from live)),
  'with longitude and latitude the right way round — swapped, the map draws '
  'the customer in the Indian Ocean');


set local request.jwt.claims = '{"sub":"fb_trk_nosy_000000000","role":"authenticated"}';

select is(
  (select count(*)::integer from booking_washer_position_v),
  0, 'and nobody else does');

set local request.jwt.claims = '{"sub":"fb_trk_w1_00000000000","role":"authenticated"}';

select is(
  (select count(*)::integer from booking_washer_position_v
    where booking_id = (select id from live)),
  1, 'the washer can see their own position, which is what the map they are '
  'looking at is drawn from');

-- Distance is computed where both points already are. The client has the
-- washer's coordinates and not the customer's, so working it out there would
-- mean shipping the door's location to the phone and reimplementing a formula
-- PostGIS already has.
-- Compared against the same measurement taken independently, rather than a
-- magic number: what this proves is that the view joined the booking's own
-- address and not, say, its zone.
select is(
  (select distance_metres from booking_washer_position_v
    where booking_id = (select id from live)),
  (select metres from expected_distance),
  'the view reports how far the washer is from that booking''s own door');

reset role;

-- Tracking ends with the job. Walked through arrival because the transition
-- table does not allow en_route -> in_progress, which is the point of it.
update bookings set status = 'washer_arrived' where id = (select id from live);
update bookings set status = 'in_progress' where id = (select id from live);
update bookings set status = 'completed' where id = (select id from live);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_trk_cust_000000000","role":"authenticated"}';

select is(
  (select count(*)::integer from booking_washer_position_v
    where booking_id = (select id from live)),
  0, 'once the wash is over the position stops being visible — that is when it '
  'stops being anybody''s business');

reset role;

-- ===========================================================================
-- Push dispatch
-- ===========================================================================

select is(app.dispatch_push(), null,
  'an unconfigured push URL dispatches nothing rather than failing a cron job '
  'every minute on a developer''s laptop');

select ok(
  exists (select 1 from cron.job where jobname = 'dcw-dispatch-push'),
  'the push sender is woken on a schedule');

select is(
  (select schedule from cron.job where jobname = 'dcw-dispatch-push'),
  '* * * * *',
  'every minute — an offer lapses in 45 seconds, which is also why the offer '
  'notification is inserted by a trigger rather than waiting for this');

select * from finish();
rollback;
