-- Support tickets.
--
-- A ticket system's whole job is that nothing gets lost. What is tested is
-- the two ways that happens: a ticket with no message in it, and a reply that
-- arrives after somebody has clicked resolve.

begin;
select plan(18);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e6000000-0000-4000-8000-000000000001', 'fb_sup_cust_000000000', '+919876500801', 'Asha',  'customer'),
  ('e6000000-0000-4000-8000-000000000002', 'fb_sup_other_00000000', '+919876500802', 'Nosy',  'customer'),
  ('e6000000-0000-4000-8000-000000000009', 'fb_sup_admin_00000000', '+919876500809', 'Admin', 'admin');
insert into zones (id, name, boundary) values
  ('e6100000-0000-4000-8000-000000000001', 'Sup Zone',
   st_geomfromtext('MULTIPOLYGON(((20.0 2.0,20.1 2.0,20.1 2.1,20.0 2.1,20.0 2.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('e6200000-0000-4000-8000-000000000001', 'e6000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(20.05, 2.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('e6300000-0000-4000-8000-000000000001', 'e6000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH21AB2121', 'sedan');
insert into service_categories (id, name, slug) values
  ('e6400000-0000-4000-8000-000000000001', 'Sup', 'sup-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('e6500000-0000-4000-8000-000000000001', 'e6400000-0000-4000-8000-000000000001',
   'Sup Wash', 'sup-wash', 60);

create function pg_temp.mk(st booking_status default 'confirmed')
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'e6000000-0000-4000-8000-000000000001', 'e6300000-0000-4000-8000-000000000001',
    'e6200000-0000-4000-8000-000000000001', 'e6100000-0000-4000-8000-000000000001',
    'e6500000-0000-4000-8000-000000000001',
    now() + interval '3 hours', now() + interval '4 hours', st,
    100000, 100000, 18000, 0, 118000
  ) returning id into v_id;
  return v_id;
end $$;

create temp table b as select pg_temp.mk() as id;
grant select on b to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_sup_cust_000000000","role":"authenticated"}';

-- ===========================================================================
-- Opening
-- ===========================================================================

create temp table t1 as select (public.open_ticket(
  'billing', 'Charged twice', 'My card shows two charges for one wash.'
) ->> 'ticket_id')::uuid as id;
grant select on t1 to authenticated;

reset role;

select is(
  (select subject from support_tickets where id = (select id from t1)),
  'Charged twice', 'a ticket is opened');

select is(
  (select count(*)::integer from ticket_messages
    where ticket_id = (select id from t1)),
  1, 'with its first message in the same transaction — a ticket with nothing '
  'in it is a row nobody can answer');

select is(
  (select status::text from support_tickets where id = (select id from t1)),
  'open', 'and it starts open');

select is(
  (select priority::text from support_tickets where id = (select id from t1)),
  'normal', 'at normal priority when it is not about a live job');

-- A ticket raised mid-wash is urgent by definition.
reset role;
create temp table live as select pg_temp.mk('confirmed') as id;
grant select on live to authenticated;
update bookings set washer_id = 'e6000000-0000-4000-8000-000000000009',
                    status = 'assigned' where id = (select id from live);
update bookings set status = 'washer_en_route' where id = (select id from live);

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_sup_cust_000000000","role":"authenticated"}';

select is(
  public.open_ticket('job', 'Washer at wrong address',
                     'They are outside the wrong building.',
                     (select id from live)) ->> 'priority',
  'urgent',
  'a ticket about a job happening right now is urgent without anyone triaging '
  'it — somebody is standing next to a car, and triage loses the hour that '
  'matters');

-- ===========================================================================
-- Refusals
-- ===========================================================================

select throws_ok(
  $$select public.open_ticket('billing', '   ', 'Body')$$,
  '23514', 'A ticket needs a subject and a message',
  'a blank subject is refused');

select throws_ok(
  $$select public.open_ticket('billing', 'Subject', '  ')$$,
  '23514', 'A ticket needs a subject and a message',
  'and so is a blank message');

set local request.jwt.claims = '{"sub":"fb_sup_other_00000000","role":"authenticated"}';

select throws_ok(
  format($$select public.open_ticket('job', 'Nosy', 'What is this', %L)$$,
    (select id from b)),
  'P0002', 'Not found',
  'a ticket about somebody else''s booking is refused, and reported as '
  'missing so it is not an oracle');

set local request.jwt.claims = '{"sub":"fb_sup_cust_000000000","role":"authenticated"}';

-- Three more takes this customer to five open.
select public.open_ticket('other', 'Three', 'Body');
select public.open_ticket('other', 'Four', 'Body');
select public.open_ticket('other', 'Five', 'Body');

select throws_ok(
  $$select public.open_ticket('other', 'Six', 'Body')$$,
  '23514', 'You already have several open tickets',
  'a sixth open ticket is refused — five is somebody hammering the button, '
  'not somebody with five problems');

-- ===========================================================================
-- Replying
-- ===========================================================================

select lives_ok(
  format($$select public.reply_to_ticket(%L, 'Any update?')$$,
    (select id from t1)),
  'the customer can reply');

reset role;

select is(
  (select count(*)::integer from ticket_messages
    where ticket_id = (select id from t1)),
  2, 'and the message lands');

-- Ops resolves it.
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_sup_admin_00000000","role":"authenticated"}';

select lives_ok(
  format($$select public.ops_resolve_ticket(%L, 'resolved')$$,
    (select id from t1)),
  'an admin can resolve it');

reset role;
select is(
  (select status::text from support_tickets where id = (select id from t1)),
  'resolved', 'and it is resolved');

-- The customer replies again.
set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_sup_cust_000000000","role":"authenticated"}';
select public.reply_to_ticket((select id from t1), 'Still not fixed.');
reset role;

select is(
  (select status::text from support_tickets where id = (select id from t1)),
  'open',
  'a customer replying reopens it — leaving it resolved because somebody '
  'clicked resolve first is how a complaint gets lost');

-- ===========================================================================
-- Closed stays closed
-- ===========================================================================

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_sup_admin_00000000","role":"authenticated"}';
select public.ops_resolve_ticket((select id from t1), 'closed');
set local request.jwt.claims = '{"sub":"fb_sup_cust_000000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reply_to_ticket(%L, 'Hello?')$$, (select id from t1)),
  '23514', 'This ticket is closed',
  'a closed ticket does not accept replies');

set local request.jwt.claims = '{"sub":"fb_sup_other_00000000","role":"authenticated"}';

select throws_ok(
  format($$select public.reply_to_ticket(%L, 'Butting in')$$,
    (select id from t1)),
  'P0002', 'Not found',
  'and somebody else cannot reply on a ticket that is not theirs');

select throws_ok(
  format($$select public.ops_resolve_ticket(%L, 'closed')$$,
    (select id from t1)),
  '42501', 'Admins only',
  'nor resolve one');

reset role;

select is(
  (select count(*)::integer from audit_log
    where action = 'ticket.status' and entity_id = (select id from t1)),
  2, 'every status change an admin made is audited');

select * from finish();
rollback;
