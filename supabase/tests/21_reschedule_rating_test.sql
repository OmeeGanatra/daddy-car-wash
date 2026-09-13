-- Rescheduling and rating.
--
-- The surge clause is the part worth testing hardest: it is the one a naive
-- implementation leaves out, and its absence is not visible until somebody
-- notices they can book off-peak and move into peak for free.

begin;
select plan(22);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('d5000000-0000-4000-8000-000000000001', 'fb_rs_cust_0000000000', '+919876500701', 'Asha',  'customer'),
  ('d5000000-0000-4000-8000-000000000002', 'fb_rs_other_000000000', '+919876500702', 'Nosy',  'customer'),
  ('d5000000-0000-4000-8000-000000000011', 'fb_rs_w1_00000000000', '+919876500711', 'Ravi',  'washer');
insert into washer_profiles (user_id, status, kyc_status, rating_avg, rating_count) values
  ('d5000000-0000-4000-8000-000000000011', 'active', 'verified', 4.00, 3);
insert into zones (id, name, boundary, surge_multiplier_bps) values
  ('d5100000-0000-4000-8000-000000000001', 'Calm',
   st_geomfromtext('MULTIPOLYGON(((10.0 1.0,10.1 1.0,10.1 1.1,10.0 1.1,10.0 1.0)))', 4326)::geography,
   10000),
  ('d5100000-0000-4000-8000-000000000002', 'Busy',
   st_geomfromtext('MULTIPOLYGON(((11.0 1.0,11.1 1.0,11.1 1.1,11.0 1.1,11.0 1.0)))', 4326)::geography,
   15000);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('d5200000-0000-4000-8000-000000000001', 'd5000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(10.05, 1.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('d5300000-0000-4000-8000-000000000001', 'd5000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH20AB2020', 'sedan');
insert into service_categories (id, name, slug) values
  ('d5400000-0000-4000-8000-000000000001', 'Rs', 'rs-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('d5500000-0000-4000-8000-000000000001', 'd5400000-0000-4000-8000-000000000001',
   'Rs Wash', 'rs-wash', 60);

insert into slots (id, zone_id, slot_date, start_time, end_time, capacity, booked_count) values
  ('d5600000-0000-4000-8000-000000000001', 'd5100000-0000-4000-8000-000000000001',
   (now() + interval '2 days')::date, '10:00', '11:00', 5, 1),
  ('d5600000-0000-4000-8000-000000000002', 'd5100000-0000-4000-8000-000000000001',
   (now() + interval '3 days')::date, '14:00', '15:00', 5, 0),
  ('d5600000-0000-4000-8000-000000000003', 'd5100000-0000-4000-8000-000000000001',
   (now() + interval '4 days')::date, '09:00', '10:00', 1, 1),
  ('d5600000-0000-4000-8000-000000000004', 'd5100000-0000-4000-8000-000000000002',
   (now() + interval '3 days')::date, '09:00', '10:00', 5, 0);

create function pg_temp.mk(
  st booking_status default 'confirmed',
  hours_out integer default 48,
  slot uuid default 'd5600000-0000-4000-8000-000000000001',
  surge integer default 10000
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id, slot_id,
    scheduled_start, scheduled_end, status, surge_multiplier_bps,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'd5000000-0000-4000-8000-000000000001', 'd5300000-0000-4000-8000-000000000001',
    'd5200000-0000-4000-8000-000000000001', 'd5100000-0000-4000-8000-000000000001',
    'd5500000-0000-4000-8000-000000000001', slot,
    now() + (hours_out || ' hours')::interval,
    now() + ((hours_out + 1) || ' hours')::interval, st, surge,
    100000, 100000, 18000, 0, 118000
  ) returning id into v_id;
  return v_id;
end $$;

create temp table b as select pg_temp.mk() as id;
grant select on b to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

-- ===========================================================================
-- Moving a booking
-- ===========================================================================

select lives_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000002')$$,
    (select id from b)),
  'a booking can be moved to another slot');

reset role;

select is(
  (select slot_id from bookings where id = (select id from b)),
  'd5600000-0000-4000-8000-000000000002'::uuid, 'the slot changes');

select is(
  (select reschedule_count from bookings where id = (select id from b)),
  1, 'and the move is counted');

select is(
  (select booked_count from slots where id = 'd5600000-0000-4000-8000-000000000001'),
  0, 'the old slot gives its place back');

select is(
  (select booked_count from slots where id = 'd5600000-0000-4000-8000-000000000002'),
  1, 'and the new one takes it');

select ok(
  (select booking_code from bookings where id = (select id from b)) is not null,
  'the booking code survives — cancel-and-rebook would have lost it, and it '
  'is what the customer reads out on the phone');

select is(
  (select total_paise from bookings where id = (select id from b)),
  118000::bigint,
  'and so does the price snapshot, which is the other thing cancel-and-rebook '
  'throws away');

select is(
  (select count(*)::integer from notifications
    where booking_id = (select id from b)
      and template_key = 'reschedule_confirmed'),
  1, 'the customer is told');

-- ===========================================================================
-- Only once
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000001')$$,
    (select id from b)),
  '23514', 'This booking has already been moved once',
  'a second move is refused — beyond one, cancellation terms are the honest '
  'answer');

-- ===========================================================================
-- The surge clause
-- ===========================================================================

reset role;
create temp table cheap as select pg_temp.mk('confirmed', 48,
  'd5600000-0000-4000-8000-000000000002', 10000) as id;
grant select on cheap to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

-- A different zone is refused before surge is even considered: the travel fee
-- and the washer pool are both zone-derived and neither is recomputed here.
-- Which means the only way to reach a different surge today is for ops to
-- change the zone's, tested immediately below — surge is a zone property, so
-- two slots in one zone cannot differ.
select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000004')$$,
    (select id from cheap)),
  '23514', 'That slot is in a different area',
  'a move to another area is refused outright');

reset role;

-- Ops raising a zone's surge must not open the same hole for anyone already
-- holding a booking in it.
update zones set surge_multiplier_bps = 12000
 where id = 'd5100000-0000-4000-8000-000000000001';

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000001')$$,
    (select id from cheap)),
  '23514', 'That time costs more than the one you booked',
  'and neither does ops raising the surge after the booking was made');

reset role;
update zones set surge_multiplier_bps = 10000
 where id = 'd5100000-0000-4000-8000-000000000001';

-- ===========================================================================
-- Other refusals
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000003')$$,
    (select id from cheap)),
  '23514', 'That time is fully booked',
  'a full slot is refused');

set local request.jwt.claims = '{"sub":"fb_rs_other_000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000001')$$,
    (select id from cheap)),
  'P0002', 'Not found',
  'somebody else''s booking cannot be moved, and is reported as missing '
  'rather than as forbidden');

reset role;

create temp table soon as select pg_temp.mk('confirmed', 1,
  'd5600000-0000-4000-8000-000000000002') as id;
grant select on soon to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reschedule_booking(%L, 'd5600000-0000-4000-8000-000000000001')$$,
    (select id from soon)),
  '23514', 'Too close to the slot to move it',
  'and a booking inside the notice window falls through to cancellation');

-- ===========================================================================
-- Rating
-- ===========================================================================

reset role;
create temp table done as select pg_temp.mk('confirmed', 100) as id;
grant select on done to authenticated;
update bookings set washer_id = 'd5000000-0000-4000-8000-000000000011',
                    status = 'assigned' where id = (select id from done);
update bookings set status = 'washer_en_route' where id = (select id from done);
update bookings set status = 'washer_arrived' where id = (select id from done);
update bookings set status = 'in_progress' where id = (select id from done);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.rate_booking(%L, 5::smallint)$$, (select id from done)),
  '23514', 'You can rate a wash once it is finished',
  'an unfinished wash cannot be rated');

reset role;
update bookings set status = 'completed' where id = (select id from done);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_rs_cust_0000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.rate_booking(%L, 6::smallint)$$, (select id from done)),
  '23514', 'A rating is between 1 and 5', 'six stars is not a rating');

select lives_ok(
  format($$select public.rate_booking(%L, 5::smallint, 'Spotless')$$,
    (select id from done)),
  'a finished wash can be rated');

select throws_ok(
  format($$select public.rate_booking(%L, 1::smallint)$$, (select id from done)),
  '23514', 'You have already rated this wash',
  'and only once — a rating that can be changed after the washer has seen it '
  'is a lever, and the argument that follows is not one support can settle');

reset role;

select is(
  (select rating from bookings where id = (select id from done)),
  5::smallint, 'the rating is stored');

select is(
  (select rating_count from washer_profiles
    where user_id = 'd5000000-0000-4000-8000-000000000011'),
  4, 'the washer''s rating count goes up');

select is(
  (select rating_avg from washer_profiles
    where user_id = 'd5000000-0000-4000-8000-000000000011'),
  4.25::numeric,
  'and the average moves by the right amount — three fours and a five is 4.25, '
  'written through rather than recomputed by scanning every job they have done');

select is(
  (select count(*)::integer from notifications
    where booking_id = (select id from done)
      and user_id = 'd5000000-0000-4000-8000-000000000011'
      and template_key = 'rating_received'),
  1, 'and the washer is told');

select * from finish();
rollback;
