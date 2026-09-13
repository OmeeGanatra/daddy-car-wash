-- Notification delivery.
--
-- Two things matter most and are tested hardest: that a transition can never
-- happen without the people involved being told, and that the transactional /
-- marketing distinction actually holds — because under the DPDP Act it is a
-- consent question, not a courtesy.

begin;
select plan(29);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('f1000000-0000-4000-8000-000000000001', 'fb_ntf_cust_000000000', '+919876500301', 'Asha', 'customer'),
  ('f1000000-0000-4000-8000-000000000011', 'fb_ntf_w1_00000000000', '+919876500311', 'Ravi', 'washer');
insert into washer_profiles (user_id, status, kyc_status, rating_avg) values
  ('f1000000-0000-4000-8000-000000000011', 'active', 'verified', 4.8);
insert into zones (id, name, boundary) values
  ('f2000000-0000-4000-8000-000000000001', 'Ntf Zone',
   st_geomfromtext('MULTIPOLYGON(((60.0 6.0,60.1 6.0,60.1 6.1,60.0 6.1,60.0 6.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, landmark, city, state, pincode, location) values
  ('f3000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
   'Flat 4B', 'Near Shivaji Park', 'Mumbai', 'Maharashtra', '400050',
   st_point(60.05, 6.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('f4000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH16AB1616', 'sedan');
insert into service_categories (id, name, slug) values
  ('f5000000-0000-4000-8000-000000000001', 'Ntf', 'ntf-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('f6000000-0000-4000-8000-000000000001', 'f5000000-0000-4000-8000-000000000001',
   'Premium Wash', 'ntf-wash', 60);

create function pg_temp.mk(st booking_status default 'pending_payment')
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'f1000000-0000-4000-8000-000000000001', 'f4000000-0000-4000-8000-000000000001',
    'f3000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
    'f6000000-0000-4000-8000-000000000001',
    now() + interval '3 hours', now() + interval '4 hours', st,
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  return v_id;
end $$;

-- ===========================================================================
-- The payload
-- ===========================================================================

create temp table b as select pg_temp.mk() as id;

select is(
  app.booking_notification_payload((select id from b)) ->> 'service',
  'Premium Wash', 'the payload carries the service name');

select is(
  app.booking_notification_payload((select id from b)) ->> 'vehicle',
  'Honda City', 'and the vehicle');

select is(
  app.booking_notification_payload((select id from b)) ->> 'amount',
  '₹1236', 'and the amount in rupees, because nobody reads paise');

select ok(
  not (app.booking_notification_payload((select id from b)) ? 'washer_name'),
  'an unassigned booking omits the washer rather than saying "null" — a '
  'message reading "null is on the way" is worse than no message');

select is(
  app.booking_notification_payload((select id from b)) ->> 'address_label',
  'Near Shivaji Park',
  'the address is the landmark, not the door, because this goes to a lock '
  'screen anyone can read');

-- ===========================================================================
-- Transitions notify
-- ===========================================================================

update bookings set status = 'confirmed' where id = (select id from b);

select is(
  (select template_key from notifications
    where booking_id = (select id from b)
      and user_id = 'f1000000-0000-4000-8000-000000000001'),
  'booking_confirmed', 'confirming tells the customer');

select is(
  (select payload ->> 'booking_code' from notifications
    where booking_id = (select id from b) limit 1),
  (select booking_code from bookings where id = (select id from b)),
  'with the payload filled in at send time');

-- Dispatch has already offered the job to Ravi, who is the only eligible
-- washer; that offer is itself a notification.
insert into washer_zones (washer_id, zone_id) values
  ('f1000000-0000-4000-8000-000000000011', 'f2000000-0000-4000-8000-000000000001');
insert into washer_availability (washer_id, day_of_week, start_time, end_time)
select 'f1000000-0000-4000-8000-000000000011', d, '00:00', '23:59'
  from generate_series(0, 6) d;

create temp table b2 as select pg_temp.mk('confirmed') as id;
select app.offer_next((select id from b2));

select is(
  (select count(*)::integer from notifications
    where booking_id = (select id from b2)
      and user_id = 'f1000000-0000-4000-8000-000000000011'
      and template_key = 'offer_new'),
  1, 'an offer notifies the washer immediately — they have 45 seconds and '
  'cannot be waiting on a poll');

select ok(
  (select payload ? 'expires_at' from notifications
    where booking_id = (select id from b2) and template_key = 'offer_new'),
  'and tells the app when it lapses');

-- Walk the job through and count what the customer heard.
update bookings set washer_id = 'f1000000-0000-4000-8000-000000000011',
                    status = 'assigned' where id = (select id from b2);
update bookings set status = 'washer_en_route' where id = (select id from b2);
update bookings set status = 'washer_arrived' where id = (select id from b2);
update bookings set status = 'in_progress' where id = (select id from b2);
update bookings set status = 'completed' where id = (select id from b2);

select set_eq(
  format($$select template_key::text from notifications
            where booking_id = %L
              and user_id = 'f1000000-0000-4000-8000-000000000001'$$,
    (select id from b2)),
  array['washer_assigned','washer_en_route','washer_arrived',
        'job_started','job_completed'],
  'every step of the job reaches the customer, and none twice');

select is(
  (select payload ->> 'washer_name' from notifications
    where booking_id = (select id from b2) and template_key = 'washer_assigned'),
  'Ravi', 'the assignment names the washer');

select ok(
  not exists (
    select 1 from notifications
     where booking_id = (select id from b2)
       and user_id = 'f1000000-0000-4000-8000-000000000011'
       and template_key in ('washer_en_route','washer_arrived')
  ), 'the washer is not told what they just did themselves');

-- ===========================================================================
-- Cancellation reaches the washer
-- ===========================================================================

-- Washer and status set together: bookings_assigned_has_washer refuses an
-- assigned booking with nobody on it, which is exactly the point of it.
create temp table b3 as select pg_temp.mk('confirmed') as id;
update bookings set washer_id = 'f1000000-0000-4000-8000-000000000011',
                    status = 'assigned'
 where id = (select id from b3);

update bookings set status = 'cancelled_by_customer', washer_id = null
 where id = (select id from b3);

select is(
  (select count(*)::integer from notifications
    where booking_id = (select id from b3)
      and user_id = 'f1000000-0000-4000-8000-000000000011'
      and template_key = 'job_cancelled_by_customer'),
  1, 'a washer whose job was cancelled is told — read from old.washer_id, '
  'because the same statement already released them');

-- ===========================================================================
-- Transactional versus marketing
-- ===========================================================================

select isnt(
  app.notify('f1000000-0000-4000-8000-000000000001', 'booking_confirmed',
             (select id from b)),
  null, 'a transactional message is queued');

select is(
  (select is_transactional from notification_templates where key = 'promo_campaign'),
  false, 'the promo template is marketing');

-- As the user, because the preference is keyed to the caller.
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ntf_cust_000000000","role":"authenticated"}';
select lives_ok(
  $$select public.set_notification_preference('marketing', false)$$,
  'by the person it belongs to');

select throws_ok(
  $$select public.set_notification_preference('booking', false)$$,
  '23514',
  'That category cannot be turned off',
  'but a transactional category cannot be silenced — otherwise a crafted '
  'request mutes "your washer has arrived" and then disputes the visit');
reset role;

select is(
  app.notify('f1000000-0000-4000-8000-000000000001', 'promo_campaign'),
  null, 'and marketing to that user is then suppressed');

select isnt(
  app.notify('f1000000-0000-4000-8000-000000000001', 'washer_arrived',
             (select id from b)),
  null, 'while transactional messages still get through');

select is(
  app.notify('f1000000-0000-4000-8000-000000000001', 'no_such_template'),
  null, 'an unknown template is suppressed rather than raising — a typo in a '
  'trigger must not roll back the transition it describes');

-- ===========================================================================
-- Quiet hours
-- ===========================================================================

select is(app.inside_quiet_hours('2026-09-13T06:30:00Z'::timestamptz), false,
  'noon IST is not quiet hours');

select is(app.inside_quiet_hours('2026-09-13T18:30:00Z'::timestamptz), true,
  'midnight IST is — and 18:30 UTC being midnight IST is exactly the sort of '
  'arithmetic that makes a UTC-based window wrong for Mumbai');

select is(app.inside_quiet_hours('2026-09-13T02:00:00Z'::timestamptz), true,
  '7:30am IST is still inside it');

select is(app.inside_quiet_hours('2026-09-13T03:00:00Z'::timestamptz), false,
  'and 8:30am is not — the window opens at eight');

-- ===========================================================================
-- Device tokens
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ntf_cust_000000000","role":"authenticated"}';
select public.register_device_token('tok-abc', 'ios', 'customer', 'en');
set local request.jwt.claims = '{"sub":"fb_ntf_w1_00000000000","role":"authenticated"}';
select public.register_device_token('tok-abc', 'ios', 'washer', 'en');
reset role;

select is(
  (select user_id from device_tokens where token = 'tok-abc'),
  'f1000000-0000-4000-8000-000000000011'::uuid,
  'a handset signed into a second account moves with it — keying on the user '
  'would leave the previous owner receiving this device''s notifications');

-- ===========================================================================
-- Language
-- ===========================================================================

select is(
  (select count(*)::integer from notification_templates
    where is_transactional and category <> 'admin' and title_hi is null),
  0, 'every message a customer or washer can receive has Hindi copy — an '
  'English push to a Hindi phone is a message that does not arrive');

-- Title AND body. The first version of this test checked only the title and
-- passed while eight bodies used entirely different variables — which would
-- have shipped as Hindi notifications with blanks where the amount should be.
select is(
  (select count(*)::integer from notification_templates
    where title_hi is not null
      and coalesce((select string_agg(m[1], ',' order by m[1])
                      from regexp_matches(title_en || ' ' || body_en,
                                          '\{\{(\w+)\}\}', 'g') m), '-')
        is distinct from
          coalesce((select string_agg(m[1], ',' order by m[1])
                      from regexp_matches(title_hi || ' ' || body_hi,
                                          '\{\{(\w+)\}\}', 'g') m), '-')),
  0,
  'and both languages use exactly the same placeholders — the sender '
  'substitutes before it knows which language it is sending, so a variable '
  'named differently in one renders as an empty gap in the other');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ntf_cust_000000000","role":"authenticated"}';
select public.register_device_token('tok-hi', 'android', 'customer', 'hi');
reset role;

select is(
  (select locale from device_tokens where token = 'tok-hi'),
  'hi', 'a device registers the language it is being read in');

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_ntf_cust_000000000","role":"authenticated"}';
select public.register_device_token('tok-odd', 'android', 'customer', 'ta');
reset role;

select is(
  (select locale from device_tokens where token = 'tok-odd'),
  'en', 'and a language we do not have falls back rather than refusing the '
  'registration, which would cost the device every notification');

select * from finish();
rollback;
