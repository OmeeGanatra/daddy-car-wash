-- Who may upload a job photograph, decided before any bytes move.
--
-- 15_storage_test checks the policies on storage.objects exist; nothing ever
-- exercised them, because on Supabase the upload itself did. Now the API
-- gateway writes to Cloud Storage under its own account and asks
-- authorize_photo_upload first, as the washer, so the policy's behaviour is
-- the whole of the protection — and is tested here, as each caller would hit
-- it.

begin;
select plan(8);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('ed000000-0000-4000-8000-000000000001', 'fb_photo_customer_00000', '+919876500993', 'Photo Customer', 'customer'),
  ('ed000000-0000-4000-8000-000000000011', 'fb_photo_washer_0000000', '+919876500994', 'Photo Washer', 'washer'),
  ('ed000000-0000-4000-8000-000000000012', 'fb_photo_stranger_00000', '+919876500995', 'Other Washer', 'washer');
insert into washer_profiles (user_id, status, kyc_status) values
  ('ed000000-0000-4000-8000-000000000011', 'active', 'verified'),
  ('ed000000-0000-4000-8000-000000000012', 'active', 'verified');
insert into zones (id, name, boundary) values
  ('ed100000-0000-4000-8000-000000000001', 'Photo Zone',
   st_geomfromtext('MULTIPOLYGON(((66 5,66.1 5,66.1 5.1,66 5.1,66 5)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('ed200000-0000-4000-8000-000000000001', 'ed000000-0000-4000-8000-000000000001',
   '1 Photo Road', 'Mumbai', 'Maharashtra', '400050', st_point(66.05, 5.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('ed300000-0000-4000-8000-000000000001', 'ed000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH02PH0001', 'sedan');
insert into service_categories (id, name, slug) values
  ('ed400000-0000-4000-8000-000000000001', 'Photo', 'photo-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('ed500000-0000-4000-8000-000000000001', 'ed400000-0000-4000-8000-000000000001',
   'Photo Wash', 'photo-wash', 60);

insert into bookings (
  id, customer_id, vehicle_id, address_id, zone_id, service_id,
  scheduled_start, scheduled_end, status,
  base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
) values (
  'ed600000-0000-4000-8000-000000000001', 'ed000000-0000-4000-8000-000000000001',
  'ed300000-0000-4000-8000-000000000001', 'ed200000-0000-4000-8000-000000000001',
  'ed100000-0000-4000-8000-000000000001', 'ed500000-0000-4000-8000-000000000001',
  now() + interval '1 hour', now() + interval '2 hours', 'confirmed',
  104700, 104700, 18846, 54, 123600
);
update bookings set washer_id = 'ed000000-0000-4000-8000-000000000011', status = 'assigned'
 where id = 'ed600000-0000-4000-8000-000000000001';
update bookings set status = 'washer_en_route'
 where id = 'ed600000-0000-4000-8000-000000000001';

-- ---- before the washer is at the door --------------------------------------
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_photo_washer_0000000","role":"authenticated"}';

select throws_ok(
  $$ select public.authorize_photo_upload(
       'bookings/ed600000-0000-4000-8000-000000000001/before/front_1.jpg') $$,
  '42501', null,
  'not before the washer has arrived — a photograph is evidence of the job, not of the drive');

-- ---- at the door -------------------------------------------------------------
reset role;
update bookings set status = 'washer_arrived'
 where id = 'ed600000-0000-4000-8000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_photo_washer_0000000","role":"authenticated"}';

select isnt(
  public.authorize_photo_upload(
    'bookings/ed600000-0000-4000-8000-000000000001/before/front_1.jpg'),
  null, 'the assigned washer, once arrived, may upload into their booking''s folder');

select throws_ok(
  $$ select public.authorize_photo_upload(
       'bookings/ed600000-0000-4000-8000-000000000002/before/front_1.jpg') $$,
  '42501', null, 'but not into another booking''s');

select throws_ok(
  $$ select public.authorize_photo_upload('bookings/not-a-uuid/before/x.jpg') $$,
  '42501', null, 'and a malformed path is refused, not errored on');

reset role;
select is(
  (select owner from storage.objects
    where name = 'bookings/ed600000-0000-4000-8000-000000000001/before/front_1.jpg'),
  'ed000000-0000-4000-8000-000000000011'::uuid,
  'the record names who uploaded it');

-- ---- anyone else ---------------------------------------------------------------
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_photo_stranger_00000","role":"authenticated"}';
select throws_ok(
  $$ select public.authorize_photo_upload(
       'bookings/ed600000-0000-4000-8000-000000000001/before/front_2.jpg') $$,
  '42501', null, 'another washer cannot add to a job that is not theirs');

set local request.jwt.claims = '{"sub":"fb_photo_customer_00000","role":"authenticated"}';
select throws_ok(
  $$ select public.authorize_photo_upload(
       'bookings/ed600000-0000-4000-8000-000000000001/before/front_3.jpg') $$,
  '42501', null, 'nor can the customer, even of their own car');

reset role;
set local role anon;
select throws_ok(
  $$ select public.authorize_photo_upload(
       'bookings/ed600000-0000-4000-8000-000000000001/before/front_4.jpg') $$,
  '42501', null, 'and without signing in there is nothing to call');

reset role;
select * from finish();
rollback;
