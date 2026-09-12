-- What ops can do.
--
-- These functions run as definer and so bypass RLS entirely. What is tested
-- hardest is therefore the explicit admin check, because without it
-- SECURITY DEFINER is SECURITY DISABLED — and the refusals that stop an
-- operator doing something they will regret.

begin;
select plan(25);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('b3000000-0000-4000-8000-000000000001', 'fb_ops_cust_000000000', '+919876500501', 'Asha',  'customer'),
  ('b3000000-0000-4000-8000-000000000009', 'fb_ops_admin_00000000', '+919876500509', 'Admin', 'admin'),
  ('b3000000-0000-4000-8000-000000000011', 'fb_ops_w1_00000000000', '+919876500511', 'Ravi',  'washer'),
  ('b3000000-0000-4000-8000-000000000012', 'fb_ops_w2_00000000000', '+919876500512', 'Iqbal', 'washer');
insert into washer_profiles (user_id, status, kyc_status) values
  ('b3000000-0000-4000-8000-000000000011', 'active', 'verified'),
  ('b3000000-0000-4000-8000-000000000012', 'applied', 'pending');
insert into zones (id, name, boundary) values
  ('b3100000-0000-4000-8000-000000000001', 'Ops Zone',
   st_geomfromtext('MULTIPOLYGON(((80.0 8.0,80.1 8.0,80.1 8.1,80.0 8.1,80.0 8.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('b3200000-0000-4000-8000-000000000001', 'b3000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(80.05, 8.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('b3300000-0000-4000-8000-000000000001', 'b3000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH18AB1818', 'sedan');
insert into service_categories (id, name, slug) values
  ('b3400000-0000-4000-8000-000000000001', 'Ops', 'ops-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('b3500000-0000-4000-8000-000000000001', 'b3400000-0000-4000-8000-000000000001',
   'Ops Wash', 'ops-wash', 60);
insert into washer_documents (id, washer_id, doc_type, storage_path) values
  ('b3600000-0000-4000-8000-000000000001',
   'b3000000-0000-4000-8000-000000000012', 'driving_licence', 'docs/dl.jpg');

create function pg_temp.mk(
  st booking_status default 'confirmed',
  hours_out integer default 3
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'b3000000-0000-4000-8000-000000000001', 'b3300000-0000-4000-8000-000000000001',
    'b3200000-0000-4000-8000-000000000001', 'b3100000-0000-4000-8000-000000000001',
    'b3500000-0000-4000-8000-000000000001',
    now() + (hours_out || ' hours')::interval,
    now() + ((hours_out + 1) || ' hours')::interval, st,
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  return v_id;
end $$;

create temp table b as select pg_temp.mk() as id;
grant select on b to authenticated;

-- ===========================================================================
-- Only admins
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ops_cust_000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.ops_assign_washer(%L, 'b3000000-0000-4000-8000-000000000011')$$,
    (select id from b)),
  '42501', 'Admins only',
  'a customer cannot assign a washer — these functions bypass RLS, so the '
  'check has to be explicit or SECURITY DEFINER is SECURITY DISABLED');

set local request.jwt.claims = '{"sub":"fb_ops_w1_00000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.ops_unassign_washer(%L, 'nope')$$, (select id from b)),
  '42501', 'Admins only', 'and neither can a washer');

select throws_ok(
  $$select public.ops_set_config('gst_rate_bps', '500'::jsonb)$$,
  '42501', 'Admins only', 'nor change what everybody is charged');

select throws_ok(
  $$select public.ops_set_washer_status(
      'b3000000-0000-4000-8000-000000000011', 'blocked')$$,
  '42501', 'Admins only', 'nor block a rival');

-- ===========================================================================
-- Assignment
-- ===========================================================================

set local request.jwt.claims = '{"sub":"fb_ops_admin_00000000","role":"authenticated"}';

select lives_ok(
  format($$select public.ops_assign_washer(%L, 'b3000000-0000-4000-8000-000000000011', 'chain ran out')$$,
    (select id from b)),
  'an admin can assign by hand');

reset role;

select is(
  (select washer_id from bookings where id = (select id from b)),
  'b3000000-0000-4000-8000-000000000011'::uuid, 'the washer is on the job');

select is(
  (select status::text from bookings where id = (select id from b)),
  'assigned', 'and the booking is assigned');

select is(
  (select count(*)::integer from audit_log
    where action = 'booking.assign' and entity_id = (select id from b)),
  1, 'the action is audited without the caller having to remember');

select is(
  (select after ->> 'reason' from audit_log
    where action = 'booking.assign' and entity_id = (select id from b)),
  'chain ran out', 'with the reason they gave');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ops_admin_00000000","role":"authenticated"}';

select throws_ok(
  format($$select public.ops_assign_washer(%L, 'b3000000-0000-4000-8000-000000000012')$$,
    (select id from b)),
  '23514', 'That washer is not active',
  'an applicant who has not been approved cannot be sent to a customer');

select throws_ok(
  format($$select public.ops_unassign_washer(%L, '  ')$$, (select id from b)),
  '23514', 'A reason is required',
  'unassigning needs a reason — a blank one is the row somebody stares at '
  'three weeks later during a dispute');

select lives_ok(
  format($$select public.ops_unassign_washer(%L, 'washer called in sick')$$,
    (select id from b)),
  'with a reason, it works');

reset role;

select is(
  (select washer_id from bookings where id = (select id from b)),
  null, 'the washer comes off');

select is(
  (select status::text from bookings where id = (select id from b)),
  'confirmed', 'and the booking goes back into dispatch');

-- ===========================================================================
-- Blocking
-- ===========================================================================

create temp table live as select pg_temp.mk('confirmed', 20) as id;
grant select on live to authenticated;
update bookings set washer_id = 'b3000000-0000-4000-8000-000000000011',
                    status = 'assigned'
 where id = (select id from live);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ops_admin_00000000","role":"authenticated"}';

select throws_like(
  $$select public.ops_set_washer_status(
      'b3000000-0000-4000-8000-000000000011', 'blocked', 'complaint')$$,
  '%live job%',
  'a washer cannot be blocked mid-wash — it would leave a customer with a '
  'half-washed car and nobody coming back');

reset role;

update bookings set status = 'cancelled_by_ops', washer_id = null
 where id = (select id from live);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ops_admin_00000000","role":"authenticated"}';

select lives_ok(
  $$select public.ops_set_washer_status(
      'b3000000-0000-4000-8000-000000000011', 'blocked', 'complaint')$$,
  'once their jobs are moved, they can be');

-- ===========================================================================
-- Documents
-- ===========================================================================

select throws_ok(
  $$select public.ops_review_document(
      'b3600000-0000-4000-8000-000000000001', false)$$,
  '23514',
  'A rejection needs a reason the washer can act on',
  'a rejection with no reason tells the washer nothing they can fix');

select lives_ok(
  $$select public.ops_review_document(
      'b3600000-0000-4000-8000-000000000001', false, 'Photo is blurred')$$,
  'with a reason, it is rejected');

reset role;

select is(
  (select status::text from washer_documents
    where id = 'b3600000-0000-4000-8000-000000000001'),
  'rejected', 'the document is rejected');

select is(
  (select reject_reason from washer_documents
    where id = 'b3600000-0000-4000-8000-000000000001'),
  'Photo is blurred', 'with the reason stored against it');

select is(
  (select count(*)::integer from notifications
    where user_id = 'b3000000-0000-4000-8000-000000000012'
      and template_key = 'document_rejected'),
  1, 'and the washer is told, rather than left refreshing');

-- ===========================================================================
-- Configuration
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ops_admin_00000000","role":"authenticated"}';

select throws_ok(
  $$select public.ops_set_config('gst_rate_bpz', '500'::jsonb)$$,
  'P0002', 'No such setting: gst_rate_bpz',
  'a typo does not quietly create a setting nothing reads');

select lives_ok(
  $$select public.ops_set_config('cancellation_free_hours', '3'::jsonb)$$,
  'a real setting can be changed');

reset role;

select is(
  (select (value #>> '{}')::integer from app_config
    where key = 'cancellation_free_hours'),
  3, 'the new value is stored');

select is(
  (select before ->> 'value' from audit_log
    where action = 'config.set'
      and after ->> 'key' = 'cancellation_free_hours'),
  '2', 'and the old one is kept — "what was it before" is the first question '
  'asked when a policy value turns out to be wrong');

select * from finish();
rollback;
