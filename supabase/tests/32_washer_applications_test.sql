-- Washers apply in the app and ops approve them (D157).
--
-- The property that matters is the last one: a washer who applied and was
-- approved is offered jobs. Before this, approval changed a status and dispatch
-- still passed them over.

begin;
select plan(13);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('a1000000-0000-4000-8000-000000000001', 'fb_apply_washer_00000000', '+919876500977', 'New Washer', 'washer'),
  ('a1000000-0000-4000-8000-000000000002', 'fb_apply_customer_000000', '+919876500973', 'A Customer', 'customer'),
  ('a1000000-0000-4000-8000-000000000003', 'fb_apply_admin_000000000', '+919876500974', 'Ops', 'admin');
insert into zones (id, name, boundary) values
  ('a2000000-0000-4000-8000-000000000001', 'Apply Zone',
   st_geomfromtext('MULTIPOLYGON(((62.0 8.0,62.1 8.0,62.1 8.1,62.0 8.1,62.0 8.0)))', 4326)::geography),
  ('a2000000-0000-4000-8000-000000000002', 'Closed Zone',
   st_geomfromtext('MULTIPOLYGON(((63.0 9.0,63.1 9.0,63.1 9.1,63.0 9.1,63.0 9.0)))', 4326)::geography);
update zones set is_serviceable = false where id = 'a2000000-0000-4000-8000-000000000002';

select ok(not has_function_privilege('anon', 'public.apply_as_washer(washer_vehicle_type, uuid[])', 'execute'),
  'nobody signed out can apply');

-- ---- applying -----------------------------------------------------------------

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_apply_customer_000000","role":"authenticated"}';
select throws_ok($$ select public.apply_as_washer('bike') $$, '42501', null,
  'a customer account cannot apply to be a washer');

set local request.jwt.claims = '{"sub":"fb_apply_washer_00000000","role":"authenticated"}';
select is(
  (select status::text from public.apply_as_washer('scooter',
     array['a2000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002']::uuid[])),
  'applied', 'a washer applies, and the application is recorded as applied');
reset role;

select results_eq(
  $$ select vehicle_type::text, kyc_status::text from washer_profiles where user_id = 'a1000000-0000-4000-8000-000000000001' $$,
  $$ values ('scooter', 'pending') $$, 'with the vehicle they travel on, and identity not yet verified');
select results_eq(
  $$ select zone_id from washer_zones where washer_id = 'a1000000-0000-4000-8000-000000000001' $$,
  $$ values ('a2000000-0000-4000-8000-000000000001'::uuid) $$,
  'in the areas they asked for that we serve, and not one we do not');
select is(
  (select count(*)::integer from washer_availability where washer_id = 'a1000000-0000-4000-8000-000000000001'),
  7, 'available every day of the week');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_apply_washer_00000000","role":"authenticated"}';
select is(
  (select vehicle_type::text from public.apply_as_washer('van')),
  'scooter', 'applying again changes nothing: the first application stands');
select is(
  (select count(*)::integer from washer_profiles where user_id = 'a1000000-0000-4000-8000-000000000001'),
  1, 'and there is still one application');

-- ---- approving ----------------------------------------------------------------

select throws_ok(
  $$ select public.ops_approve_washer('a1000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'a washer cannot approve themselves');

set local request.jwt.claims = '{"sub":"fb_apply_admin_000000000","role":"authenticated"}';
select lives_ok(
  $$ select public.ops_approve_washer('a1000000-0000-4000-8000-000000000001') $$,
  'an admin approves them');
reset role;

select results_eq(
  $$ select status::text, kyc_status::text from washer_profiles where user_id = 'a1000000-0000-4000-8000-000000000001' $$,
  $$ values ('active', 'verified') $$, 'which makes them active and verified');
select is(
  (select count(*)::integer from audit_log where action = 'washer.approved'
      and entity_id = 'a1000000-0000-4000-8000-000000000001'),
  1, 'with who approved them on the record');

-- ---- and then they get work ----------------------------------------------------

insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('a3000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000002',
   'Flat 1', 'Mumbai', 'Maharashtra', '400064', st_point(62.05, 8.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('a4000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000002', 'Honda', 'City', 'MH02AP0001', 'sedan');
insert into service_categories (id, name, slug) values
  ('a5000000-0000-4000-8000-000000000001', 'Apply', 'apply-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('a6000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'Foam Wash', 'apply-wash', 45);
insert into bookings (
  id, customer_id, vehicle_id, address_id, zone_id, service_id,
  scheduled_start, scheduled_end, status,
  base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
) values (
  'a7000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000002',
  'a4000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000001',
  'a2000000-0000-4000-8000-000000000001', 'a6000000-0000-4000-8000-000000000001',
  ((current_date + 1)::timestamp + time '10:00') at time zone 'Asia/Kolkata',
  ((current_date + 1)::timestamp + time '10:45') at time zone 'Asia/Kolkata',
  'pending_payment', 44900, 44900, 8082, 18, 53000);

select ok(
  exists (select 1 from app.eligible_washers('a7000000-0000-4000-8000-000000000001')
           where washer_id = 'a1000000-0000-4000-8000-000000000001'),
  'an applied-then-approved washer is offered a booking in their area');

select * from finish();
rollback;
