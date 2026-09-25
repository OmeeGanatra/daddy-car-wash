-- Dispatch: the ranked offer chain.
--
-- The properties that matter are exclusivity (one live offer per booking),
-- terminality (a declined washer is never asked twice), and that acceptance
-- is decided by the row's own expiry rather than by whether a cron happened
-- to run.

begin;
select plan(31);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('d1000000-0000-4000-8000-000000000001', 'fb_disp_cust_00000000', '+919876500101', 'Asha',  'customer'),
  ('d1000000-0000-4000-8000-000000000011', 'fb_disp_w1_0000000000', '+919876500111', 'Ravi',  'washer'),
  ('d1000000-0000-4000-8000-000000000012', 'fb_disp_w2_0000000000', '+919876500112', 'Iqbal', 'washer'),
  ('d1000000-0000-4000-8000-000000000013', 'fb_disp_w3_0000000000', '+919876500113', 'Meera', 'washer'),
  -- Out of zone, so never a candidate however good their numbers.
  ('d1000000-0000-4000-8000-000000000014', 'fb_disp_w4_0000000000', '+919876500114', 'Sunil', 'washer');

insert into washer_profiles (user_id, status, kyc_status, capabilities, accepted_rate_bps, rating_avg) values
  ('d1000000-0000-4000-8000-000000000011', 'active', 'verified', '{sedan}', 9500, 4.8),
  ('d1000000-0000-4000-8000-000000000012', 'active', 'verified', '{sedan}', 9000, 4.9),
  ('d1000000-0000-4000-8000-000000000013', 'active', 'verified', '{sedan}', 8000, 5.0),
  ('d1000000-0000-4000-8000-000000000014', 'active', 'verified', '{sedan}', 10000, 5.0);

insert into zones (id, name, boundary) values
  ('d2000000-0000-4000-8000-000000000001', 'Dispatch Zone',
   st_geomfromtext('MULTIPOLYGON(((40.0 4.0,40.1 4.0,40.1 4.1,40.0 4.1,40.0 4.0)))', 4326)::geography),
  ('d2000000-0000-4000-8000-000000000002', 'Other Zone',
   st_geomfromtext('MULTIPOLYGON(((41.0 4.0,41.1 4.0,41.1 4.1,41.0 4.1,41.0 4.0)))', 4326)::geography);

insert into washer_zones (washer_id, zone_id) values
  ('d1000000-0000-4000-8000-000000000011', 'd2000000-0000-4000-8000-000000000001'),
  ('d1000000-0000-4000-8000-000000000012', 'd2000000-0000-4000-8000-000000000001'),
  ('d1000000-0000-4000-8000-000000000013', 'd2000000-0000-4000-8000-000000000001'),
  ('d1000000-0000-4000-8000-000000000014', 'd2000000-0000-4000-8000-000000000002');

-- Every washer works every day, all day, so the window filter is satisfied
-- and the tests below isolate the behaviour they actually name. All day ends
-- at 24:00, not 23:59: bookings here start three hours from now, so a run
-- between 19:59 and 20:00 IST made one that ended inside the day's last
-- minute, outside a 23:59 window — and every test needing a washer failed for
-- that one minute a day.
insert into washer_availability (washer_id, day_of_week, start_time, end_time)
select w.user_id, d, '00:00', '24:00'
  from washer_profiles w, generate_series(0, 6) d;

insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('d3000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(40.05, 4.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('d4000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH14AB1414', 'sedan');
insert into service_categories (id, name, slug) values
  ('d5000000-0000-4000-8000-000000000001', 'Disp', 'disp-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('d6000000-0000-4000-8000-000000000001', 'd5000000-0000-4000-8000-000000000001',
   'Disp Wash', 'disp-wash', 60);

create function pg_temp.mk(
  st booking_status default 'confirmed',
  starts timestamptz default now() + interval '3 hours'
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'd1000000-0000-4000-8000-000000000001', 'd4000000-0000-4000-8000-000000000001',
    'd3000000-0000-4000-8000-000000000001', 'd2000000-0000-4000-8000-000000000001',
    'd6000000-0000-4000-8000-000000000001',
    starts, starts + interval '1 hour', st,
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  return v_id;
end $$;

-- ===========================================================================
-- Candidate selection
-- ===========================================================================

create temp table b1 as select pg_temp.mk() as id;
grant select on b1 to authenticated;

select is(
  (select count(*)::integer from app.eligible_washers((select id from b1))),
  3, 'only the three in-zone washers are candidates');

select is(
  (select washer_id from app.eligible_washers((select id from b1)) where rank = 1),
  'd1000000-0000-4000-8000-000000000011'::uuid,
  'acceptance rate outranks a better star rating — a washer who says yes is '
  'worth more to a waiting customer than one who is marginally better and '
  'usually declines');

select ok(
  not exists (
    select 1 from app.eligible_washers((select id from b1))
     where washer_id = 'd1000000-0000-4000-8000-000000000014'
  ), 'an out-of-zone washer is never a candidate');

-- A washer whose capabilities exclude the vehicle class.
update washer_profiles set capabilities = '{bike}'
 where user_id = 'd1000000-0000-4000-8000-000000000013';
select is(
  (select count(*)::integer from app.eligible_washers((select id from b1))),
  2, 'a washer not equipped for the vehicle class drops out');
update washer_profiles set capabilities = '{sedan}'
 where user_id = 'd1000000-0000-4000-8000-000000000013';

-- Unverified KYC.
update washer_profiles set kyc_status = 'pending'
 where user_id = 'd1000000-0000-4000-8000-000000000013';
select is(
  (select count(*)::integer from app.eligible_washers((select id from b1))),
  2, 'an unverified washer is not dispatchable, whatever their status says');
update washer_profiles set kyc_status = 'verified'
 where user_id = 'd1000000-0000-4000-8000-000000000013';

-- ===========================================================================
-- The chain
-- ===========================================================================

select isnt(app.offer_next((select id from b1)), null,
  'the first offer goes out');

select is(
  (select washer_id from booking_offers where booking_id = (select id from b1)),
  'd1000000-0000-4000-8000-000000000011'::uuid,
  'to rank 1');

select is(app.offer_next((select id from b1)), null,
  'a second call while an offer is live does nothing — a sweeper racing a '
  'decline must not produce two simultaneous offers');

select is(
  (select count(*)::integer from booking_offers where booking_id = (select id from b1)),
  1, 'and creates no second row');

-- ===========================================================================
-- Decline
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_disp_w1_0000000000","role":"authenticated"}';

select lives_ok(
  format($$select public.decline_offer(%L)$$,
    (select id from booking_offers where booking_id = (select id from b1))),
  'the washer declines');

reset role;

select is(
  (select status::text from booking_offers
    where booking_id = (select id from b1)
      and washer_id = 'd1000000-0000-4000-8000-000000000011'),
  'declined', 'their offer is declined');

select is(
  (select washer_id from booking_offers
    where booking_id = (select id from b1) and status = 'offered'),
  'd1000000-0000-4000-8000-000000000012'::uuid,
  'and the chain has advanced to rank 2 by itself');

select ok(
  (select accepted_rate_bps from washer_profiles
    where user_id = 'd1000000-0000-4000-8000-000000000011') < 9500,
  'declining costs the washer acceptance rate — the ranking has to learn from '
  'behaviour or rank 1 stays rank 1 forever');

select ok(
  not exists (
    select 1 from app.eligible_washers((select id from b1))
     where washer_id = 'd1000000-0000-4000-8000-000000000011'
  ), 'a washer who declined is never offered the same booking again');

-- ===========================================================================
-- Accept
-- ===========================================================================

-- Captured before the role switch: RLS already stops a washer from reading
-- another's offer, so a test that looked the id up as the impostor would pass
-- for the wrong reason. Handing them the id is the stronger test — it asks
-- whether the check holds when secrecy has already failed.
create temp table live_offer as
  select id from booking_offers
   where booking_id = (select id from b1) and status = 'offered';
grant select on live_offer to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_disp_w3_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.accept_offer(%L)$$, (select id from live_offer)),
  '42501',
  'That offer was not made to you',
  'a washer handed someone else''s offer id still cannot accept it');

set local request.jwt.claims = '{"sub":"fb_disp_w2_0000000000","role":"authenticated"}';

select lives_ok(
  format($$select public.accept_offer(%L)$$, (select id from live_offer)),
  'the washer it was offered to accepts');

reset role;

select is(
  (select status::text from bookings where id = (select id from b1)),
  'assigned', 'the booking is assigned');

select is(
  (select washer_id from bookings where id = (select id from b1)),
  'd1000000-0000-4000-8000-000000000012'::uuid,
  'to the accepting washer');

select is(
  (select count(*)::integer from booking_offers
    where booking_id = (select id from b1) and status = 'offered'),
  0, 'no offer is left live');

-- ===========================================================================
-- Expiry
-- ===========================================================================

create temp table b2 as select pg_temp.mk() as id;
grant select on b2 to authenticated;
select app.offer_next((select id from b2));

-- Backdate the offer rather than waiting 45 seconds.
update booking_offers
   set offered_at  = now() - interval '2 minutes',
       expires_at  = now() - interval '1 second'
 where booking_id = (select id from b2);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_disp_w1_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.accept_offer(%L)$$,
    (select id from booking_offers where booking_id = (select id from b2))),
  'P0002',
  'That job is no longer available',
  'a lapsed offer cannot be accepted, and no cron had to run for that to be '
  'true');

reset role;

-- The refusal is all accept_offer can do: RAISE rolls its own writes back, so
-- retirement is the sweeper's job, not a side effect of being refused.
select is(
  (select status::text from booking_offers where booking_id = (select id from b2)
     and washer_id = 'd1000000-0000-4000-8000-000000000011'),
  'offered', 'a refused accept leaves the row alone rather than pretending to '
  'have retired it');

select is(app.expire_stale_offers(), 1, 'the sweeper picks up the lapsed chain');

select is(
  (select status::text from booking_offers where booking_id = (select id from b2)
     and washer_id = 'd1000000-0000-4000-8000-000000000011'),
  'expired', 'and retires the lapsed offer');

select is(
  (select count(*)::integer from booking_offers
    where booking_id = (select id from b2) and status = 'offered'),
  1, 'and the chain has moved on to the next washer');

-- ===========================================================================
-- Not dispatchable
-- ===========================================================================

create temp table b3 as select pg_temp.mk('cancelled_by_customer') as id;
select is(app.offer_next((select id from b3)), null,
  'a cancelled booking is not dispatched');

-- ===========================================================================
-- Dispatch on confirmation
-- ===========================================================================

-- A customer who has just paid should not wait on a two-minute cron.
create temp table b4 as select pg_temp.mk('pending_payment') as id;

select is(
  (select count(*)::integer from booking_offers where booking_id = (select id from b4)),
  0, 'an unpaid booking is not dispatched');

update bookings set status = 'confirmed', payment_status = 'paid'
 where id = (select id from b4);

select is(
  (select count(*)::integer from booking_offers
    where booking_id = (select id from b4) and status = 'offered'),
  1, 'confirming it offers the job immediately');

-- The trigger fires inside the transaction that recorded the payment. If it
-- could raise, a dispatch problem would roll back money that has already moved.
create temp table b5 as select pg_temp.mk('pending_payment') as id;

-- Nothing in the zone can take it, which is the closest thing to a dispatch
-- failure that can be provoked without breaking the schema.
update washer_profiles set status = 'blocked'
 where user_id in ('d1000000-0000-4000-8000-000000000011',
                   'd1000000-0000-4000-8000-000000000012',
                   'd1000000-0000-4000-8000-000000000013');

select lives_ok(
  format($$update bookings set status = 'confirmed', payment_status = 'paid'
            where id = %L$$, (select id from b5)),
  'a booking nobody can take still confirms — the payment is not held hostage '
  'to finding a washer');

select is(
  (select payment_status::text from bookings where id = (select id from b5)),
  'paid', 'and stays paid');

-- The note goes to the audit log, not the timeline. booking_events is what a
-- customer's history and an ops dispute are read from, and every row in it
-- must be a transition — a test in 02_transitions depends on exactly that.
select is(
  (select count(*)::integer from audit_log
    where entity_id = (select id from b5) and action = 'dispatch.exhausted'),
  1, 'an exhausted chain is recorded in the audit log');

select is(
  (select count(*)::integer from booking_events
    where booking_id = (select id from b5) and from_status = to_status),
  0, 'and leaves no non-transition row in the timeline');

select * from finish();
rollback;
