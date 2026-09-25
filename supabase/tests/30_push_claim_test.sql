-- Claiming push notifications (D152).
--
-- The API drains the queue after every write as well as on the scheduler's
-- knock, so several drains can run at once. What keeps a washer's phone from
-- ringing twice for one offer is that a claimed row cannot be claimed again
-- while its lease lasts; what keeps a dead drain from swallowing an offer is
-- that the lease runs out. Real contention needs separate connections, which
-- pgTAP does not have; SKIP LOCKED is Postgres's to get right, and which rows
-- it may hand out is what is tested here.

begin;
select plan(8);

-- Whatever the database already has queued is held for the length of the test,
-- so every claim below sees only the rows this file makes.
update notifications set claimed_until = now() + interval '1 hour'
 where status = 'queued' and channel = 'push';

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('c1a10000-0000-4000-8000-000000000001', 'fb_claim_customer_00000',
   '+919876500971', 'Claim Test', 'customer');
insert into notification_templates (key, channel, category, title_en, body_en) values
  ('claim_test_push', 'push', 'booking', 'Pushed', 'Pushed.'),
  ('claim_test_sms',  'sms',  'booking', 'Texted', 'Texted.');

-- Three queued pushes, oldest first. Beside them an SMS and a push already
-- sent, neither of which a push drain has any business with.
insert into notifications (id, user_id, channel, template_key, status, created_at) values
  ('c1a20000-0000-4000-8000-000000000001', 'c1a10000-0000-4000-8000-000000000001',
   'push', 'claim_test_push', 'queued', now() - interval '3 minutes'),
  ('c1a20000-0000-4000-8000-000000000002', 'c1a10000-0000-4000-8000-000000000001',
   'push', 'claim_test_push', 'queued', now() - interval '2 minutes'),
  ('c1a20000-0000-4000-8000-000000000003', 'c1a10000-0000-4000-8000-000000000001',
   'push', 'claim_test_push', 'queued', now() - interval '1 minute'),
  ('c1a20000-0000-4000-8000-000000000004', 'c1a10000-0000-4000-8000-000000000001',
   'sms', 'claim_test_sms', 'queued', now() - interval '4 minutes'),
  ('c1a20000-0000-4000-8000-000000000005', 'c1a10000-0000-4000-8000-000000000001',
   'push', 'claim_test_push', 'sent', now() - interval '5 minutes');

select ok(
  not has_function_privilege('anon', 'public.claim_push_batch(integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.claim_push_batch(integer)', 'execute'),
  'nobody signed in can claim the queue, and read everyone''s notifications '
  'through it');
select ok(
  has_function_privilege('service_role', 'public.claim_push_batch(integer)', 'execute'),
  'the push sender can');

set local role service_role;

select is_empty(
  $$ select id from claim_push_batch(0) $$,
  'a claim for nothing takes nothing');

select results_eq(
  $$ select id from claim_push_batch(2) $$,
  $$ values ('c1a20000-0000-4000-8000-000000000001'::uuid),
            ('c1a20000-0000-4000-8000-000000000002'::uuid) $$,
  'a claim takes the oldest queued pushes first, and no more than it asked for');

select results_eq(
  $$ select id from claim_push_batch(10) $$,
  $$ values ('c1a20000-0000-4000-8000-000000000003'::uuid) $$,
  'a second drain gets only what the first does not hold — and never an SMS, '
  'nor anything already sent');

select is_empty(
  $$ select id from claim_push_batch(10) $$,
  'with everything held, a third finds nothing it could send twice');

reset role;

select is(
  (select claimed_until from notifications
    where id = 'c1a20000-0000-4000-8000-000000000003'),
  now() + interval '5 minutes',
  'a claim holds its rows for five minutes');

-- The drain holding the first two dies without settling them. The second had
-- gone out anyway, and something else recorded it.
update notifications set claimed_until = now() - interval '1 second'
 where id in ('c1a20000-0000-4000-8000-000000000001',
              'c1a20000-0000-4000-8000-000000000002');
update notifications set status = 'sent', sent_at = now()
 where id = 'c1a20000-0000-4000-8000-000000000002';

set local role service_role;

select results_eq(
  $$ select id, user_id, template_key, payload from claim_push_batch(10) $$,
  $$ values ('c1a20000-0000-4000-8000-000000000001'::uuid,
             'c1a10000-0000-4000-8000-000000000001'::uuid,
             'claim_test_push', '{}'::jsonb) $$,
  'once a lease lapses, the unsent push goes to the next drain with what it '
  'needs to be sent; the settled one stays settled');

reset role;
select * from finish();
rollback;
