-- Sign-up: a first sign-in becomes a profile.
--
-- This suite exists because the path it covers never worked and nothing said
-- so. Every other test inserts its people as the owner; the apps inserted them
-- as `authenticated`, which has no INSERT on profiles. What matters now is
-- that the caller cannot choose the parts of a profile that decide what they
-- are allowed to do — the phone number and the role.

begin;
select plan(15);

-- Someone else already holds this number.
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e8000000-0000-4000-8000-000000000001'::uuid, 'fb_signup_existing_0000',
   '+919876500951', 'Already Here', 'customer');

-- ---- the old way stays shut -------------------------------------------------
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_signup_new_0000000000","role":"authenticated","phone_number":"+919876500952"}';

select throws_ok(
  $$insert into profiles (firebase_uid, phone, full_name, role)
    values ('fb_signup_new_0000000000', '+919876500952', 'Direct', 'admin')$$,
  '42501', null,
  'a direct insert is still refused — otherwise the client names its own role');

-- ---- a customer ---------------------------------------------------------------
-- In FROM rather than `(f()).*`, which calls the function once per column.
create temp table made as
  select * from public.create_my_profile('  Asha Menon ', 'customer', 'asha@example.in');

reset role;

select is((select firebase_uid from made), 'fb_signup_new_0000000000',
  'the profile belongs to the token''s subject');
select is((select phone from made), '+919876500952',
  'and carries the number Firebase verified, which the request had no way to name');
select is((select role::text from made), 'customer', 'as a customer');
select is((select full_name from made), 'Asha Menon', 'with the name trimmed');
select is((select email from made), 'asha@example.in', 'and the email kept');

-- ---- asking twice -------------------------------------------------------------
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_signup_new_0000000000","role":"authenticated","phone_number":"+919876500952"}';

select is(
  (public.create_my_profile('Asha Menon', 'washer')).id,
  (select id from made),
  'a second call hands back the same profile rather than failing — a retry '
  'after a timeout that did land must not strand the user');

reset role;
select is(
  (select role::text from profiles where firebase_uid = 'fb_signup_new_0000000000'),
  'customer',
  'and the role it was created with stands; asking again as a washer changes '
  'nothing (D006)');

-- ---- a washer -----------------------------------------------------------------
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_signup_washer_00000000","role":"authenticated","phone_number":"+919876500953"}';

select is(
  (public.create_my_profile('Ravi Pawar', 'washer')).role::text,
  'washer', 'a washer can sign themselves up');

reset role;
select is(
  (select count(*)::integer from washer_profiles w
     join profiles p on p.id = w.user_id
    where p.firebase_uid = 'fb_signup_washer_00000000'),
  0,
  'but gets no washer_profiles row — being allowed to work is still ops'' call');

-- ---- what cannot be asked for -------------------------------------------------
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"fb_signup_admin_000000000","role":"authenticated","phone_number":"+919876500954"}';

select throws_ok(
  $$select public.create_my_profile('Mallory', 'admin')$$,
  '42501', null, 'nobody can sign themselves up as an admin');

set local request.jwt.claims =
  '{"sub":"fb_signup_nophone_0000000","role":"authenticated"}';
select throws_ok(
  $$select public.create_my_profile('No Phone', 'customer')$$,
  '42501', null,
  'a token without a verified phone number cannot make a profile — the number '
  'is never taken from the request instead');

set local request.jwt.claims =
  '{"sub":"fb_signup_taken_000000000","role":"authenticated","phone_number":"+919876500951"}';
select throws_ok(
  $$select public.create_my_profile('Second Account', 'customer')$$,
  '23505', null, 'a number that already belongs to someone stays theirs');

set local request.jwt.claims =
  '{"sub":"fb_signup_blank_000000000","role":"authenticated","phone_number":"+919876500955"}';
select throws_ok(
  $$select public.create_my_profile('   ', 'customer')$$,
  '23502', null, 'a blank name is refused here too, not only in the app');

reset role;
set local role anon;
select throws_ok(
  $$select public.create_my_profile('Anon', 'customer')$$,
  '42501', null, 'and without signing in there is nothing to call');

reset role;
select * from finish();
rollback;
