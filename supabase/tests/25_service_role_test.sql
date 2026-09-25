-- service_role: the backend's own workers.
--
-- Nothing else in the suite acts as service_role, which is how a database
-- where it could do nothing at all passed every test here. The webhooks and
-- the push sender depend on two things Supabase gives it without being asked —
-- it ignores row-level security, and it holds every privilege in `public` —
-- and on the append-only revokes still binding it. All three, on any host.

begin;
select plan(7);

select ok(
  (select rolbypassrls from pg_roles where rolname = 'service_role'),
  'service_role ignores row-level security, which is what the migrations '
  'assume when they say RLS does not apply to it');

select ok(has_table_privilege('service_role', 'public.notifications', 'select'),
  'the push sender can read what it has to send');
select ok(has_table_privilege('service_role', 'public.device_tokens', 'update'),
  'and retire a token FCM has rejected');
select ok(has_table_privilege('service_role', 'public.payment_orders', 'insert'),
  'the payment starter can record the order it asked Razorpay for');

select ok(
  not has_table_privilege('service_role', 'public.booking_events', 'update')
  and not has_table_privilege('service_role', 'public.booking_events', 'delete'),
  'yet history stays append-only for it too: the revoke lands on top of the '
  'default grant, not instead of it');

-- Behaviour, not only the catalogue.
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e9000000-0000-4000-8000-000000000001'::uuid, 'fb_svc_customer_0000000',
   '+919876500961', 'Service Test', 'customer');
insert into device_tokens (user_id, token, platform, app) values
  ('e9000000-0000-4000-8000-000000000001'::uuid, 'svc-role-test-token', 'ios',
   'customer');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_svc_someone_else_000","role":"authenticated"}';
select is(
  (select count(*)::integer from device_tokens where token = 'svc-role-test-token'),
  0, 'a signed-in stranger cannot see someone else''s push token');

reset role;
set local role service_role;
select is(
  (select count(*)::integer from device_tokens where token = 'svc-role-test-token'),
  1, 'the push sender can, with no policy naming it');

reset role;
select * from finish();
rollback;
