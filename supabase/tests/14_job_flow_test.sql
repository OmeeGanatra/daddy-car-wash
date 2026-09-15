-- The washer's job, from assigned to completed.
--
-- The two OTPs and the photo/checklist gates are the entire evidence trail a
-- dispute is settled from, so what is tested here is mostly that they cannot
-- be skipped, reordered, or satisfied with another booking's material.

begin;
select plan(30);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e1000000-0000-4000-8000-000000000001', 'fb_job_cust_000000000', '+919876500201', 'Asha', 'customer'),
  ('e1000000-0000-4000-8000-000000000011', 'fb_job_w1_00000000000', '+919876500211', 'Ravi', 'washer'),
  ('e1000000-0000-4000-8000-000000000012', 'fb_job_w2_00000000000', '+919876500212', 'Iqbal', 'washer');
insert into washer_profiles (user_id, status, kyc_status) values
  ('e1000000-0000-4000-8000-000000000011', 'active', 'verified'),
  ('e1000000-0000-4000-8000-000000000012', 'active', 'verified');
insert into zones (id, name, boundary) values
  ('e2000000-0000-4000-8000-000000000001', 'Job Zone',
   st_geomfromtext('MULTIPOLYGON(((50.0 5.0,50.1 5.0,50.1 5.1,50.0 5.1,50.0 5.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('e3000000-0000-4000-8000-000000000001', 'e1000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(50.05, 5.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('e4000000-0000-4000-8000-000000000001', 'e1000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH15AB1515', 'sedan');
insert into service_categories (id, name, slug) values
  ('e5000000-0000-4000-8000-000000000001', 'Job', 'job-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('e6000000-0000-4000-8000-000000000001', 'e5000000-0000-4000-8000-000000000001',
   'Job Wash', 'job-wash', 60);
insert into checklist_items (id, service_id, label, sort_order, is_mandatory) values
  ('e7000000-0000-4000-8000-000000000001', 'e6000000-0000-4000-8000-000000000001',
   'Wheels and arches', 1, true),
  ('e7000000-0000-4000-8000-000000000002', 'e6000000-0000-4000-8000-000000000001',
   'Interior vacuum', 2, true),
  ('e7000000-0000-4000-8000-000000000003', 'e6000000-0000-4000-8000-000000000001',
   'Tyre dressing', 3, false);

-- A booking already assigned to Ravi, with its codes issued.
create function pg_temp.mk(
  p_washer uuid default 'e1000000-0000-4000-8000-000000000011',
  p_mode payment_mode default 'online',
  p_start timestamptz default now() + interval '2 hours'
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status, washer_id, payment_mode,
    payment_status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'e1000000-0000-4000-8000-000000000001', 'e4000000-0000-4000-8000-000000000001',
    'e3000000-0000-4000-8000-000000000001', 'e2000000-0000-4000-8000-000000000001',
    'e6000000-0000-4000-8000-000000000001',
    p_start, p_start + interval '1 hour', 'assigned', p_washer, p_mode,
    case when p_mode = 'online' then 'paid'::payment_status else 'pending'::payment_status end,
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  perform app.issue_booking_codes(v_id);
  insert into public.booking_checklist (
    booking_id, checklist_item_id, label_snapshot, is_mandatory
  )
  select v_id, ci.id, ci.label, ci.is_mandatory
    from public.checklist_items ci
   where ci.service_id = 'e6000000-0000-4000-8000-000000000001';
  return v_id;
end $$;

-- Photographs, without the storage round trip.
create function pg_temp.photos(p_booking uuid, p_phase photo_phase, n integer)
returns void language plpgsql as $$
declare i integer;
begin
  for i in 1..n loop
    insert into public.booking_photos (booking_id, phase, angle, storage_path)
    values (p_booking, p_phase,
            (array['front','rear','left','right']::photo_angle[])[i],
            'bookings/' || p_booking::text || '/' || p_phase || '/' || i || '.jpg');
  end loop;
end $$;

create temp table j as select pg_temp.mk() as id;
grant select on j to authenticated;

-- The codes are fetched AS THE CUSTOMER, because that is the only role allowed
-- to read them — the washer must ask for the code out loud, which is the whole
-- mechanism. Superuser cannot shortcut this either: the function checks
-- customer_id against the caller, not against a privilege level.
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_cust_000000000","role":"authenticated"}';
create temp table codes as
  select app.rotate_and_get_booking_code((select id from j), 'start')    as start_code,
         app.rotate_and_get_booking_code((select id from j), 'complete') as complete_code;
grant select on codes to authenticated;

set local request.jwt.claims = '{"sub":"fb_job_w1_00000000000","role":"authenticated"}';

-- ===========================================================================
-- Order of operations
-- ===========================================================================

select throws_ok(
  format($$select public.washer_arrive(%L)$$, (select id from j)),
  '23514',
  'Mark yourself en route first',
  'a washer cannot arrive somewhere they never left for');

select throws_ok(
  format($$select public.start_job(%L, %L)$$,
    (select id from j), (select start_code from codes)),
  '23514',
  'Mark yourself arrived first',
  'nor start a job they have not arrived at — even with the right code');

select lives_ok(
  format($$select public.washer_depart(%L, 19.05, 72.85)$$, (select id from j)),
  'departing works');

select is(
  (select status::text from bookings where id = (select id from j)),
  'washer_en_route', 'and moves the booking');

select lives_ok(
  format($$select public.washer_arrive(%L, 19.06, 72.86)$$, (select id from j)),
  'arriving works');

-- ===========================================================================
-- Photos gate the start
-- ===========================================================================

select throws_ok(
  format($$select public.start_job(%L, %L)$$,
    (select id from j), (select start_code from codes)),
  '23514',
  'Take 4 photos of the car before starting (0 so far)',
  'a "before" photo taken after the wash began proves nothing, so the count '
  'is enforced at the only moment it can be');

select throws_ok(
  format($$select public.record_photo(%L, 'before', 'front', 'bookings/%s/x.jpg')$$,
    (select id from j), gen_random_uuid()),
  '23514',
  'That file does not belong to this job',
  'a path under another booking is refused — otherwise one job''s photos '
  'could be laundered into another');

reset role;
select pg_temp.photos((select id from j), 'before', 4);
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_w1_00000000000","role":"authenticated"}';

-- ===========================================================================
-- The start code
-- ===========================================================================

select throws_ok(
  format($$select public.start_job(%L, '000000')$$, (select id from j)),
  '28P01',
  'That code is not right',
  'a wrong start code is refused');

select lives_ok(
  format($$select public.start_job(%L, %L)$$,
    (select id from j), (select start_code from codes)),
  'the customer''s code starts the job');

select is(
  (select status::text from bookings where id = (select id from j)),
  'in_progress', 'the booking is in progress');

-- ===========================================================================
-- Completion gates
-- ===========================================================================

select throws_ok(
  format($$select public.complete_job(%L, %L)$$,
    (select id from j), (select complete_code from codes)),
  '23514',
  '2 checklist item(s) still to do',
  'mandatory checklist items block completion, with the right code in hand');

reset role;
update booking_checklist set is_done = true, done_at = now()
 where booking_id = (select id from j) and is_mandatory;
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_w1_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.complete_job(%L, %L)$$,
    (select id from j), (select complete_code from codes)),
  '23514',
  'Take 4 photos of the finished car (0 so far)',
  'and so do the "after" photos');

reset role;
select pg_temp.photos((select id from j), 'after', 4);
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_w1_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.complete_job(%L, '000000')$$, (select id from j)),
  '28P01',
  'That code is not right',
  'and the completion code itself');

select lives_ok(
  format($$select public.complete_job(%L, %L)$$,
    (select id from j), (select complete_code from codes)),
  'with all three satisfied, the job completes');

reset role;

select is(
  (select status::text from bookings where id = (select id from j)),
  'completed', 'the booking is complete');

select is(
  (select jobs_completed from washer_profiles
    where user_id = 'e1000000-0000-4000-8000-000000000011'),
  1, 'the washer is credited with the job');

select isnt(
  (select id from invoices where booking_id = (select id from j)), null,
  'the invoice is issued at completion, not by a nightly sweep the customer '
  'has to wait for');

-- ===========================================================================
-- Identity
-- ===========================================================================

create temp table j2 as select pg_temp.mk(
  'e1000000-0000-4000-8000-000000000011', 'online',
  now() + interval '12 hours') as id;
grant select on j2 to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_w2_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.washer_depart(%L)$$, (select id from j2)),
  'P0002',
  'Not found',
  'another washer cannot drive someone else''s job, and is told "not found" '
  'rather than "not yours" — the difference is a booking-id oracle');

select throws_ok(
  format($$select public.record_photo(%L, 'before', 'front', 'bookings/x/1.jpg')$$,
    (select id from j2)),
  'P0002',
  'Not found',
  'nor attach photographs to it');

reset role;

-- ===========================================================================
-- Cash
-- ===========================================================================

create temp table j3 as select pg_temp.mk(
  'e1000000-0000-4000-8000-000000000012', 'cod',
  now() + interval '6 hours') as id;
grant select on j3 to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_cust_000000000","role":"authenticated"}';
create temp table codes3 as
  select app.rotate_and_get_booking_code((select id from j3), 'start')    as start_code,
         app.rotate_and_get_booking_code((select id from j3), 'complete') as complete_code;
grant select on codes3 to authenticated;
reset role;

select pg_temp.photos((select id from j3), 'before', 4);
select pg_temp.photos((select id from j3), 'after', 4);
update booking_checklist set is_done = true, done_at = now()
 where booking_id = (select id from j3) and is_mandatory;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_w2_00000000000","role":"authenticated"}';
select public.washer_depart((select id from j3));
select public.washer_arrive((select id from j3));
select public.start_job((select id from j3), (select start_code from codes3));
select public.complete_job((select id from j3), (select complete_code from codes3));
reset role;

select is(
  (select payment_status::text from bookings where id = (select id from j3)),
  'paid', 'a cash job is paid the moment it is done — no webhook is coming');

select is(
  (select provider::text from payments where booking_id = (select id from j3)),
  'cash', 'and leaves a payment row rather than only a flag');

select is(
  (select collected_by from payments where booking_id = (select id from j3)),
  'e1000000-0000-4000-8000-000000000012'::uuid,
  'naming who is holding the money, which is what ops reconciles against');

select is(
  (select amount_paise from payments where booking_id = (select id from j3)),
  123600::bigint, 'for the booking total');

-- ===========================================================================
-- The timeline
-- ===========================================================================

select isnt(
  (select completed_at from booking_timeline_v where booking_id = (select id from j)),
  null, 'the timeline view reports completion');

select ok(
  (select en_route_at < arrived_at and arrived_at < started_at
     from booking_timeline_v where booking_id = (select id from j)),
  'in the order the milestones happened — which is why booking_events carries '
  'a sequence rather than trusting now()');

select is(
  (select count(*)::integer from booking_timeline_v
    where booking_id = (select id from j2) and completed_at is not null),
  0, 'and says nothing about a job that has not finished');

-- ===========================================================================
-- The customer's way to read their own code
-- ===========================================================================
--
-- app.rotate_and_get_booking_code had been reachable only from this file:
-- PostgREST exposes `public`, and nobody had written the wrapper. Both apps
-- told their user about a code neither app could show. See D139.

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_job_cust_000000000","role":"authenticated"}';

select matches(
  public.booking_verification_code((select id from j2), 'start'),
  '^[0-9]{6}$',
  'the customer can read a six-digit start code for their own booking');

select isnt(
  public.booking_verification_code((select id from j2), 'start'),
  public.booking_verification_code((select id from j2), 'start'),
  'and a second read mints a different one, so a misheard code is re-readable');

select throws_ok(
  $$ select public.booking_verification_code(
       (select id from j2), 'sideways') $$,
  'phase must be start or complete',
  'an invented phase is refused rather than guessed at');

-- The washer is the one person who must never be able to read it: the whole
-- mechanism is that they have to ask out loud.
set local request.jwt.claims = '{"sub":"fb_job_w1_00000000000","role":"authenticated"}';

select throws_ok(
  $$ select public.booking_verification_code((select id from j2), 'start') $$,
  '42501',
  null,
  'and the washer assigned to it cannot read it for themselves');

select * from finish();
rollback;
