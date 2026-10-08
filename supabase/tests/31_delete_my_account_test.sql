-- Deleting your own account (D155).
--
-- What the App Store and the DPDP Act ask for: the person can do it from the
-- app, and afterwards nothing identifies them except what tax law makes us
-- keep. And what the business needs: nobody is left with a washer on the way
-- to a customer who no longer exists.

begin;
select plan(17);

insert into profiles (id, firebase_uid, phone, full_name, email, role) values
  ('d1000000-0000-4000-8000-000000000001', 'fb_del_customer_00000000', '+919876500975', 'Leaving Customer', 'leaving@example.com', 'customer'),
  ('d1000000-0000-4000-8000-000000000002', 'fb_del_busy_000000000000', '+919876500972', 'Busy Customer', null, 'customer'),
  ('d1000000-0000-4000-8000-000000000011', 'fb_del_washer_0000000000', '+919876500979', 'Leaving Washer', null, 'washer');
insert into washer_profiles (user_id, status, kyc_status) values
  ('d1000000-0000-4000-8000-000000000011', 'active', 'verified');
insert into zones (id, name, boundary) values
  ('d2000000-0000-4000-8000-000000000001', 'Delete Zone',
   st_geomfromtext('MULTIPOLYGON(((61.0 7.0,61.1 7.0,61.1 7.1,61.0 7.1,61.0 7.0)))', 4326)::geography);
insert into washer_zones (washer_id, zone_id) values
  ('d1000000-0000-4000-8000-000000000011', 'd2000000-0000-4000-8000-000000000001');
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('d3000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001',
   'Flat 9', 'Mumbai', 'Maharashtra', '400064', st_point(61.05, 7.05)::geography),
  ('d3000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000001',
   'Office', 'Mumbai', 'Maharashtra', '400064', st_point(61.05, 7.05)::geography),
  ('d3000000-0000-4000-8000-000000000003', 'd1000000-0000-4000-8000-000000000002',
   'Flat 3', 'Mumbai', 'Maharashtra', '400064', st_point(61.05, 7.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('d4000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 'Honda', 'City', 'MH02DE0001', 'sedan'),
  ('d4000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000001', 'Maruti', 'Swift', 'MH02DE0002', 'hatchback'),
  ('d4000000-0000-4000-8000-000000000003', 'd1000000-0000-4000-8000-000000000002', 'Kia', 'Seltos', 'MH02DE0003', 'suv');
insert into service_categories (id, name, slug) values
  ('d5000000-0000-4000-8000-000000000001', 'Del', 'del-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('d6000000-0000-4000-8000-000000000001', 'd5000000-0000-4000-8000-000000000001',
   'Foam Wash', 'del-wash', 45);
insert into device_tokens (user_id, token, platform, app) values
  ('d1000000-0000-4000-8000-000000000001', 'del-test-token', 'ios', 'customer');

create function pg_temp.book(customer uuid, vehicle uuid, address uuid, st booking_status, washer uuid default null)
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id, washer_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    customer, vehicle, address, 'd2000000-0000-4000-8000-000000000001',
    'd6000000-0000-4000-8000-000000000001', washer,
    now() + interval '1 day', now() + interval '1 day 1 hour', st,
    44900, 44900, 8082, 18, 53000
  ) returning id into v_id;
  return v_id;
end $$;

create temp table upcoming as select pg_temp.book(
  'd1000000-0000-4000-8000-000000000001', 'd4000000-0000-4000-8000-000000000001',
  'd3000000-0000-4000-8000-000000000001', 'confirmed') as id;
create temp table under_way as select pg_temp.book(
  'd1000000-0000-4000-8000-000000000002', 'd4000000-0000-4000-8000-000000000003',
  'd3000000-0000-4000-8000-000000000003', 'assigned',
  'd1000000-0000-4000-8000-000000000011') as id;
grant select on upcoming, under_way to authenticated;

select ok(
  not has_function_privilege('anon', 'public.delete_my_account()', 'execute'),
  'nobody signed out can call it');
select ok(
  has_function_privilege('authenticated', 'public.delete_my_account()', 'execute'),
  'everyone signed in can delete their own account');

-- ---- a customer with a wash booked for tomorrow -------------------------------

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_del_customer_00000000","role":"authenticated"}';
select lives_ok($$ select public.delete_my_account() $$, 'a customer deletes their account');
select is(app.current_user_id(), null, 'and their sign-in no longer resolves to anyone');
reset role;

select is(
  (select status::text from bookings where id = (select id from upcoming)),
  'cancelled_by_customer',
  'the booking they had coming up is cancelled, so no washer goes to it');
select results_eq(
  $$ select status::text, full_name, email from profiles where id = 'd1000000-0000-4000-8000-000000000001' $$,
  $$ values ('deleted', null::text, null::text) $$,
  'the profile is marked deleted and their name and email are gone');
select isnt(
  (select deleted_at from profiles where id = 'd1000000-0000-4000-8000-000000000001'),
  null, 'with the time it happened');
select is(
  (select count(*)::integer from device_tokens where user_id = 'd1000000-0000-4000-8000-000000000001'),
  0, 'their phones get no more notifications');
select is(
  (select count(*)::integer from vehicles where id = 'd4000000-0000-4000-8000-000000000002'),
  0, 'a car no booking used is removed outright');
select isnt(
  (select deleted_at from vehicles where id = 'd4000000-0000-4000-8000-000000000001'),
  null, 'a car a booking used is kept for that booking''s record, but deleted');
select is(
  (select count(*)::integer from addresses where id = 'd3000000-0000-4000-8000-000000000002'),
  0, 'so is an address no booking used');
select is(
  (select count(*)::integer from audit_log where action = 'account.deleted'
      and entity_id = 'd1000000-0000-4000-8000-000000000001'),
  1, 'and the deletion is on the record');
select lives_ok(
  $$ insert into profiles (firebase_uid, phone, full_name, role)
     values ('fb_del_returning_0000000', '+919876500975', 'Back Again', 'customer') $$,
  'the phone number is free for a new account');

-- ---- a customer whose washer is on the way ------------------------------------

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_del_busy_000000000000","role":"authenticated"}';
select throws_ok(
  $$ select public.delete_my_account() $$, 'P0001', null,
  'deleting is refused while a wash is under way');
reset role;
select is(
  (select status::text from profiles where id = 'd1000000-0000-4000-8000-000000000002'),
  'active', 'and nothing about the account changed');

-- ---- a washer -----------------------------------------------------------------

update bookings set status = 'cancelled_by_ops', washer_id = null
 where id = (select id from under_way);
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_del_washer_0000000000","role":"authenticated"}';
select lives_ok($$ select public.delete_my_account() $$, 'a washer with nothing under way deletes theirs');
reset role;
select results_eq(
  $$ select wp.status::text, (select count(*)::integer from washer_zones wz where wz.washer_id = wp.user_id)
       from washer_profiles wp where wp.user_id = 'd1000000-0000-4000-8000-000000000011' $$,
  $$ values ('blocked', 0) $$,
  'and is never offered another job');

select * from finish();
rollback;
