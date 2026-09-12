-- What a washer earns, and what is withheld from it.
--
-- The two supply models are genuinely different transactions, not a flag on
-- one. An employee is paid for their labour and the platform is the supplier
-- to the customer; a partner is the supplier and the platform is an
-- e-commerce operator that must withhold tax on their behalf. Conflating them
-- is how a company files the wrong return. See DECISIONS.md D010.
--
-- Every rate is configuration, not a literal. TCS under CGST §52 has already
-- moved from 1% to 0.5%, and TDS under §194-O from 1% to 0.1%; a rate baked
-- into a function is a rate that requires a migration and a deploy to obey a
-- notification that took effect last week.

insert into public.app_config (key, value, description) values
  ('washer_tcs_bps', '50',
   'TCS under CGST §52, basis points of the taxable value. 0.5% since July 2024. Partners only.'),
  ('washer_tds_194o_bps', '10',
   'TDS under Income Tax §194-O, basis points of the gross amount. 0.1% since October 2024. Partners only.'),
  ('washer_employee_rate_bps', '4000',
   'What an employee washer is paid for a job, as a share of its taxable value.')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Recording an earning
-- ---------------------------------------------------------------------------

-- Books what one completed job earned its washer.
--
-- Idempotent on booking_id: `complete_job` calls it, and so does the backfill
-- sweeper, and a job must never be paid for twice.
create or replace function app.record_earning(p_booking_id uuid)
returns uuid
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking   record;
  v_model     supply_model;
  v_taxable   bigint;
  v_gross     bigint;
  v_commission bigint := 0;
  v_gst_on_commission bigint := 0;
  v_tcs       bigint := 0;
  v_tds       bigint := 0;
  v_net       bigint;
  v_id        uuid;
  v_balance   bigint;
  v_commission_bps integer;
  v_gst_bps        integer;
  v_tcs_bps        integer;
  v_tds_bps        integer;
  v_employee_bps   integer;
begin
  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id;
  if not found then
    raise exception 'No such booking' using errcode = 'no_data_found';
  end if;

  if v_booking.status not in ('completed', 'closed') then
    -- Not an error. The sweeper asks about everything; only finished work
    -- earns anything.
    return null;
  end if;
  if v_booking.washer_id is null then
    return null;
  end if;

  select id into v_id
    from public.washer_earnings where booking_id = p_booking_id;
  if found then
    return v_id;
  end if;

  select w.supply_model into v_model
    from public.washer_profiles w where w.user_id = v_booking.washer_id;

  -- The taxable value, not the total. GST collected from the customer belongs
  -- to the government, and paying a washer a share of it would be paying them
  -- out of tax.
  v_taxable := v_booking.subtotal_paise;

  select coalesce((value #>> '{}')::integer, 2500) into v_commission_bps
    from public.app_config where key = 'washer_commission_bps';
  select coalesce((value #>> '{}')::integer, 1800) into v_gst_bps
    from public.app_config where key = 'gst_rate_bps';
  select coalesce((value #>> '{}')::integer, 50) into v_tcs_bps
    from public.app_config where key = 'washer_tcs_bps';
  select coalesce((value #>> '{}')::integer, 10) into v_tds_bps
    from public.app_config where key = 'washer_tds_194o_bps';
  select coalesce((value #>> '{}')::integer, 4000) into v_employee_bps
    from public.app_config where key = 'washer_employee_rate_bps';

  if v_model = 'employee' then
    -- The platform supplied the wash. The washer is paid for their labour,
    -- and no withholding applies to an employee under either §52 or §194-O.
    v_gross := app.scale_bps(v_taxable, coalesce(v_employee_bps, 4000));
    v_net := v_gross;
  else
    -- The washer supplied the wash. The whole taxable value is theirs, and
    -- the platform takes a commission out of it and withholds on top.
    v_gross := v_taxable;
    v_commission := app.scale_bps(v_gross, coalesce(v_commission_bps, 2500));
    -- GST on the platform's commission: the platform is supplying a service
    -- to the washer, and that supply is itself taxable.
    v_gst_on_commission := app.scale_bps(v_commission, coalesce(v_gst_bps, 1800));
    v_tcs := app.scale_bps(v_gross, coalesce(v_tcs_bps, 50));
    v_tds := app.scale_bps(v_gross, coalesce(v_tds_bps, 10));
    v_net := v_gross - v_commission - v_gst_on_commission - v_tcs - v_tds;
  end if;

  insert into public.washer_earnings (
    washer_id, booking_id, supply_model, gross_paise, commission_paise,
    tcs_paise, tds_194o_paise, gst_on_commission_paise, net_paise
  ) values (
    v_booking.washer_id, p_booking_id, v_model, v_gross, v_commission,
    v_tcs, v_tds, v_gst_on_commission, v_net
  )
  returning id into v_id;

  -- The ledger carries the running balance so a washer's app can show one
  -- without summing their whole history on every open.
  select coalesce(
           (select balance_after_paise from public.washer_ledger
             where washer_id = v_booking.washer_id
             order by created_at desc, id desc limit 1),
           0
         ) into v_balance;

  v_balance := v_balance + v_net;
  insert into public.washer_ledger (
    washer_id, booking_id, direction, amount_paise, balance_after_paise, reason
  ) values (
    v_booking.washer_id, p_booking_id, 'credit', v_net, v_balance, 'job_earning'
  );

  -- Cash already in their hand is not owed to them again. Recorded as a debit
  -- rather than netted off the earning, so the earning stays a true record of
  -- what the job was worth.
  if v_booking.payment_mode = 'cod' and v_booking.payment_status = 'paid' then
    v_balance := v_balance - v_booking.total_paise;
    insert into public.washer_ledger (
      washer_id, booking_id, direction, amount_paise, balance_after_paise, reason
    ) values (
      v_booking.washer_id, p_booking_id, 'debit', v_booking.total_paise,
      v_balance, 'cash_collected'
    );
  end if;

  perform app.notify(
    v_booking.washer_id, 'earnings_credited', p_booking_id,
    jsonb_build_object('amount', '₹' || (v_net / 100)::text)
  );

  return v_id;
end;
$$;

comment on function app.record_earning(uuid) is
  'Idempotent on booking_id. An employee is paid for labour; a partner keeps the taxable value less commission, GST on that commission, TCS §52 and TDS §194-O.';

-- ---------------------------------------------------------------------------
-- Completion books the earning
-- ---------------------------------------------------------------------------

-- Replaces 20260912120031's version to add the earning. Everything else is
-- unchanged, and repeated here because a function cannot be amended in place.
create or replace function public.complete_job(
  p_booking_id uuid,
  p_code       text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking bookings := app.assigned_booking_for_update(p_booking_id);
  v_pending integer;
  v_min_photos integer;
  v_photos  integer;
begin
  if v_booking.status <> 'in_progress' then
    raise exception 'The job has not started'
      using errcode = 'check_violation';
  end if;

  select count(*) into v_pending
    from public.booking_checklist
   where booking_id = p_booking_id and is_mandatory and not is_done;
  if v_pending > 0 then
    raise exception '% checklist item(s) still to do', v_pending
      using errcode = 'check_violation';
  end if;

  select coalesce((value #>> '{}')::integer, 4) into v_min_photos
    from public.app_config where key = 'job.min_after_photos';
  v_min_photos := coalesce(v_min_photos, 4);

  select count(*) into v_photos
    from public.booking_photos
   where booking_id = p_booking_id and phase = 'after';
  if v_photos < v_min_photos then
    raise exception 'Take % photos of the finished car (% so far)',
      v_min_photos, v_photos
      using errcode = 'check_violation';
  end if;

  if not app.verify_booking_code(p_booking_id, p_code, 'complete') then
    raise exception 'That code is not right'
      using errcode = 'invalid_password';
  end if;

  update public.bookings set status = 'completed' where id = p_booking_id;

  if v_booking.payment_mode = 'cod' and v_booking.payment_status <> 'paid' then
    insert into public.payments (
      booking_id, provider, amount_paise, status, method,
      collected_by, idempotency_key
    ) values (
      p_booking_id, 'cash', v_booking.total_paise, 'paid', 'cash',
      v_booking.washer_id, 'cod:' || p_booking_id::text
    )
    on conflict (idempotency_key) do nothing;

    update public.bookings set payment_status = 'paid' where id = p_booking_id;
  end if;

  update public.washer_profiles
     set jobs_completed = jobs_completed + 1
   where user_id = v_booking.washer_id;

  perform app.issue_invoice(p_booking_id);

  -- After the payment row and the status change, so the cash debit and the
  -- supply model both see the finished state of the booking.
  perform app.record_earning(p_booking_id);

  return jsonb_build_object('status', 'completed');
end;
$$;

-- ---------------------------------------------------------------------------
-- Payout runs
-- ---------------------------------------------------------------------------

-- Gathers one washer's unpaid earnings into a payout.
--
-- The period is an IST date range, matched against each booking's IST calendar
-- day. A caller passing dates computed in the server's timezone will silently
-- miss every job after 6:30pm, which is most of them.
--
-- Returns null when there is nothing to pay, or when cash already collected
-- exceeds what is owed — a washer who has taken more in cash than they earned
-- owes the company, and that is a conversation, not a bank transfer.
create or replace function app.build_payout(
  p_washer_id    uuid,
  p_period_start date,
  p_period_end   date
)
returns uuid
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_earned  bigint;
  v_cash    bigint;
  v_amount  bigint;
  v_id      uuid;
  v_balance bigint;
begin
  select coalesce(sum(e.net_paise), 0) into v_earned
    from public.washer_earnings e
    join public.bookings b on b.id = e.booking_id
   where e.washer_id = p_washer_id
     and e.payout_id is null
     and (b.scheduled_start at time zone 'Asia/Kolkata')::date
         between p_period_start and p_period_end;

  if v_earned = 0 then
    return null;
  end if;

  -- Cash from THIS period only. Subtracting every outstanding collection
  -- would let a job in a later period reduce this payout, and then reduce
  -- the later one as well — the same rupee withheld twice. Each period is
  -- settled against its own cash.
  select coalesce(sum(l.amount_paise), 0) into v_cash
    from public.washer_ledger l
    join public.washer_earnings e on e.booking_id = l.booking_id
    join public.bookings b on b.id = l.booking_id
   where l.washer_id = p_washer_id
     and l.reason = 'cash_collected'
     and e.payout_id is null
     and e.washer_id = p_washer_id
     and (b.scheduled_start at time zone 'Asia/Kolkata')::date
         between p_period_start and p_period_end;

  v_amount := v_earned - v_cash;
  if v_amount <= 0 then
    -- Nothing to send. The earnings stay unpaid so the shortfall carries into
    -- the next run rather than being written off silently.
    return null;
  end if;

  insert into public.payouts (
    washer_id, period_start, period_end, amount_paise, status
  ) values (
    p_washer_id, p_period_start, p_period_end, v_amount, 'pending'
  )
  returning id into v_id;

  update public.washer_earnings e
     set payout_id = v_id, updated_at = now()
    from public.bookings b
   where e.booking_id = b.id
     and e.washer_id = p_washer_id
     and e.payout_id is null
     and (b.scheduled_start at time zone 'Asia/Kolkata')::date
         between p_period_start and p_period_end;

  select coalesce(
           (select balance_after_paise from public.washer_ledger
             where washer_id = p_washer_id
             order by created_at desc, id desc limit 1),
           0
         ) into v_balance;
  v_balance := v_balance - v_amount;

  insert into public.washer_ledger (
    washer_id, direction, amount_paise, balance_after_paise, reason
  ) values (
    p_washer_id, 'debit', v_amount, v_balance, 'payout'
  );

  return v_id;
end;
$$;

-- Builds a payout for every washer with unpaid earnings in the period.
create or replace function app.run_payouts(
  p_period_start date,
  p_period_end   date
)
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_washer uuid;
  v_count  integer := 0;
begin
  for v_washer in
    select distinct e.washer_id
      from public.washer_earnings e
      join public.bookings b on b.id = e.booking_id
     where e.payout_id is null
       and (b.scheduled_start at time zone 'Asia/Kolkata')::date
           between p_period_start and p_period_end
  loop
    if app.build_payout(v_washer, p_period_start, p_period_end) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- Backfills earnings for completed jobs that have none.
--
-- The safety net for a completion whose earning failed — the invoice call
-- above it can raise, and the wash still happened.
create or replace function app.backfill_earnings()
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking uuid;
  v_count   integer := 0;
begin
  for v_booking in
    select b.id
      from public.bookings b
     where b.status in ('completed', 'closed')
       and b.washer_id is not null
       and not exists (
         select 1 from public.washer_earnings e where e.booking_id = b.id
       )
     limit 500
  loop
    if app.record_earning(v_booking) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

select cron.schedule(
  'dcw-backfill-earnings', '20 * * * *',
  $cron$select app.backfill_earnings()$cron$
);

revoke all on function app.record_earning(uuid) from public, anon, authenticated;
revoke all on function app.build_payout(uuid, date, date) from public, anon, authenticated;
revoke all on function app.run_payouts(date, date) from public, anon, authenticated;
revoke all on function app.backfill_earnings() from public, anon, authenticated;
