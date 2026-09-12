-- Earnings and payouts.
--
-- The two supply models are different transactions, not a flag on one, and the
-- withholding only applies to one of them. Getting that wrong is not a bug
-- that shows up in testing — it shows up in an assessment.

begin;
select plan(24);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('c4000000-0000-4000-8000-000000000001', 'fb_ern_cust_000000000', '+919876500601', 'Asha',  'customer'),
  ('c4000000-0000-4000-8000-000000000011', 'fb_ern_emp_000000000', '+919876500611', 'Ravi',  'washer'),
  ('c4000000-0000-4000-8000-000000000012', 'fb_ern_par_000000000', '+919876500612', 'Iqbal', 'washer');
insert into washer_profiles (user_id, status, kyc_status, supply_model) values
  ('c4000000-0000-4000-8000-000000000011', 'active', 'verified', 'employee'),
  ('c4000000-0000-4000-8000-000000000012', 'active', 'verified', 'partner');
insert into zones (id, name, boundary) values
  ('c4100000-0000-4000-8000-000000000001', 'Ern Zone',
   st_geomfromtext('MULTIPOLYGON(((90.0 9.0,90.1 9.0,90.1 9.1,90.0 9.1,90.0 9.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location) values
  ('c4200000-0000-4000-8000-000000000001', 'c4000000-0000-4000-8000-000000000001',
   '1 Road', 'Mumbai', 'Maharashtra', '400050', st_point(90.05, 9.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class) values
  ('c4300000-0000-4000-8000-000000000001', 'c4000000-0000-4000-8000-000000000001',
   'Honda', 'City', 'MH19AB1919', 'sedan');
insert into service_categories (id, name, slug) values
  ('c4400000-0000-4000-8000-000000000001', 'Ern', 'ern-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('c4500000-0000-4000-8000-000000000001', 'c4400000-0000-4000-8000-000000000001',
   'Ern Wash', 'ern-wash', 60);

-- A booking whose taxable value is exactly ₹1000, so every rate below is
-- checkable by hand.
create function pg_temp.mk(
  p_washer uuid,
  p_mode payment_mode default 'online',
  hours_out integer default 3
) returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status, washer_id,
    payment_mode, payment_status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'c4000000-0000-4000-8000-000000000001', 'c4300000-0000-4000-8000-000000000001',
    'c4200000-0000-4000-8000-000000000001', 'c4100000-0000-4000-8000-000000000001',
    'c4500000-0000-4000-8000-000000000001',
    now() + (hours_out || ' hours')::interval,
    now() + ((hours_out + 1) || ' hours')::interval,
    'completed', p_washer, p_mode, 'paid',
    100000, 100000, 18000, 0, 118000
  ) returning id into v_id;
  return v_id;
end $$;

create function pg_temp.mk_confirmed() returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'c4000000-0000-4000-8000-000000000001', 'c4300000-0000-4000-8000-000000000001',
    'c4200000-0000-4000-8000-000000000001', 'c4100000-0000-4000-8000-000000000001',
    'c4500000-0000-4000-8000-000000000001',
    now() + interval '40 hours', now() + interval '41 hours', 'confirmed',
    100000, 100000, 18000, 0, 118000
  ) returning id into v_id;
  return v_id;
end $$;

-- ===========================================================================
-- An employee
-- ===========================================================================

create temp table emp as
  select pg_temp.mk('c4000000-0000-4000-8000-000000000011') as id;
select app.record_earning((select id from emp));

select is(
  (select gross_paise from washer_earnings where booking_id = (select id from emp)),
  40000::bigint,
  'an employee is paid the configured share of the taxable value — 40% of '
  '₹1000');

select is(
  (select net_paise from washer_earnings where booking_id = (select id from emp)),
  40000::bigint, 'and keeps all of it');

select is(
  (select tcs_paise + tds_194o_paise + commission_paise
     from washer_earnings where booking_id = (select id from emp)),
  0::bigint,
  'nothing is withheld from an employee — §52 and §194-O apply to an '
  'e-commerce operator collecting for a supplier, which an employer is not');

-- ===========================================================================
-- A partner
-- ===========================================================================

create temp table par as
  select pg_temp.mk('c4000000-0000-4000-8000-000000000012',
                    'online', 20) as id;
select app.record_earning((select id from par));

select is(
  (select gross_paise from washer_earnings where booking_id = (select id from par)),
  100000::bigint,
  'a partner''s gross is the whole taxable value — they supplied the wash');

select is(
  (select commission_paise from washer_earnings where booking_id = (select id from par)),
  25000::bigint, '25% commission on ₹1000');

select is(
  (select gst_on_commission_paise from washer_earnings
    where booking_id = (select id from par)),
  4500::bigint,
  '18% GST on that commission — the platform is supplying a service to the '
  'washer, and that supply is itself taxable');

select is(
  (select tcs_paise from washer_earnings where booking_id = (select id from par)),
  500::bigint, 'TCS at 0.5% of the taxable value');

select is(
  (select tds_194o_paise from washer_earnings where booking_id = (select id from par)),
  100::bigint, 'TDS §194-O at 0.1% of the gross');

select is(
  (select net_paise from washer_earnings where booking_id = (select id from par)),
  69900::bigint,
  '₹1000 less ₹250 commission, ₹45 GST on it, ₹5 TCS and ₹1 TDS is ₹699');

select is(
  (select gross_paise - commission_paise - gst_on_commission_paise
        - tcs_paise - tds_194o_paise
     from washer_earnings where booking_id = (select id from par)),
  (select net_paise from washer_earnings where booking_id = (select id from par)),
  'and the row reconciles against itself');

-- ===========================================================================
-- GST is not the washer's to share
-- ===========================================================================

select ok(
  (select gross_paise from washer_earnings where booking_id = (select id from par))
    < (select total_paise from bookings where id = (select id from par)),
  'the washer is paid out of the taxable value, never the total — a share of '
  'the GST would be paying them out of tax collected for the government');

-- ===========================================================================
-- Idempotence
-- ===========================================================================

select is(
  app.record_earning((select id from par)),
  (select id from washer_earnings where booking_id = (select id from par)),
  'recording twice returns the first row rather than making a second');

select is(
  (select count(*)::integer from washer_earnings
    where booking_id = (select id from par)),
  1, 'a job is never paid for twice');

select is(app.record_earning((select id from emp)),
  (select id from washer_earnings where booking_id = (select id from emp)),
  'and the same for an employee');

-- An unfinished job earns nothing. Inserted confirmed rather than demoted
-- from completed, because the transition guard refuses that — correctly.
create temp table unfinished as select pg_temp.mk_confirmed() as id;

select is(app.record_earning((select id from unfinished)), null,
  'an unfinished job earns nothing, and says so rather than raising — the '
  'sweeper asks about everything');

-- ===========================================================================
-- Cash already in hand
-- ===========================================================================

create temp table cash as
  select pg_temp.mk('c4000000-0000-4000-8000-000000000012', 'cod', 60) as id;
select app.record_earning((select id from cash));

select is(
  (select count(*)::integer from washer_ledger
    where booking_id = (select id from cash) and reason = 'cash_collected'),
  1, 'cash collected on a job is recorded against the washer');

select is(
  (select amount_paise from washer_ledger
    where booking_id = (select id from cash) and reason = 'cash_collected'),
  118000::bigint,
  'for the full amount the customer handed over, including the GST — that is '
  'what is physically in their pocket');

select is(
  (select net_paise from washer_earnings where booking_id = (select id from cash)),
  69900::bigint,
  'while the earning itself is unchanged — netting the cash off it would make '
  'the earning a lie about what the job was worth');

-- ===========================================================================
-- Payouts
-- ===========================================================================

-- The period is an IST date range, because build_payout reads each booking's
-- IST calendar day. Computing these in the server's timezone would compare a
-- UTC date against an IST one and silently miss anything after 6:30pm.
create function pg_temp.ist_date(offset_hours integer)
returns date language sql stable as $$
  select ((now() + (offset_hours || ' hours')::interval)
          at time zone 'Asia/Kolkata')::date
$$;

-- Only the online partner job, so the cash one does not muddy the sum.
create temp table run as select app.build_payout(
  'c4000000-0000-4000-8000-000000000012',
  pg_temp.ist_date(19), pg_temp.ist_date(21)
) as id;

select isnt((select id from run), null, 'a payout is built');

select is(
  (select amount_paise from payouts where id = (select id from run)),
  69900::bigint, 'for what was earned in the period');

select is(
  (select count(*)::integer from washer_earnings
    where payout_id = (select id from run)),
  1, 'and the earnings it covers are marked against it');

select is(
  app.build_payout('c4000000-0000-4000-8000-000000000012',
                   pg_temp.ist_date(19), pg_temp.ist_date(21)),
  null, 'running the same period again pays nothing twice');

-- A washer who took more cash than they earned owes the company.
select is(
  app.build_payout('c4000000-0000-4000-8000-000000000012',
                   pg_temp.ist_date(59), pg_temp.ist_date(61)),
  null,
  'a period where cash collected exceeds what was earned produces no payout — '
  'that is a conversation, not a bank transfer');

select is(
  (select count(*)::integer from washer_earnings
    where booking_id = (select id from cash) and payout_id is null),
  1, 'and the earning stays unpaid so the shortfall carries forward rather '
  'than being written off');

select * from finish();
rollback;
