-- Adding a car or an address, the way the apps actually do it.
--
-- Every other suite inserts these as the owner with user_id spelled out, which
-- is how "add a car" went years in a test suite without working once: the app
-- sends no user_id at all. These insert exactly what the app sends, as the
-- signed-in customer.

begin;
select plan(6);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('eb000000-0000-4000-8000-000000000001', 'fb_owner_customer_000000', '+919876500981', 'Owner', 'customer'),
  ('eb000000-0000-4000-8000-000000000002', 'fb_owner_other_000000000', '+919876500982', 'Other', 'customer');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_owner_customer_000000","role":"authenticated"}';

-- The columns the vehicle repository's _toRow sends, and nothing else.
select lives_ok(
  $$ insert into vehicles (make, model, registration_no, vehicle_class)
     values ('Honda', 'City', 'MH02OW0001', 'sedan') $$,
  'a customer can add a car without naming themselves');

-- Likewise for the address repository.
select lives_ok(
  $$ insert into addresses (line1, city, state, pincode, location)
     values ('1 Owner Road', 'Mumbai', 'Maharashtra', '400050',
             'SRID=4326;POINT(72.83 19.06)') $$,
  'and an address');

reset role;
select is(
  (select user_id from vehicles where registration_no = 'MH02OW0001'),
  'eb000000-0000-4000-8000-000000000001'::uuid,
  'the car belongs to whoever added it');
select is(
  (select user_id from addresses where line1 = '1 Owner Road'),
  'eb000000-0000-4000-8000-000000000001'::uuid,
  'and so does the address');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_owner_customer_000000","role":"authenticated"}';
select throws_ok(
  $$ insert into vehicles (user_id, make, model, registration_no, vehicle_class)
     values ('eb000000-0000-4000-8000-000000000002', 'Tata', 'Nexon', 'MH02OW0002', 'suv') $$,
  '42501', null,
  'naming someone else as the owner is still refused');

reset role;
set local role anon;
select throws_ok(
  $$ insert into vehicles (make, model, registration_no, vehicle_class)
     values ('Maruti', 'Swift', 'MH02OW0003', 'hatchback') $$,
  '42501', null,
  'and without signing in there is no owner to default to');

reset role;
select * from finish();
rollback;
