-- Scheduled work.
--
-- Everything that must not be lost goes through job_queue rather than pg_net:
-- pg_net is fire-and-forget with no retry and no visibility into failure, and
-- "the refund request vanished" is not an acceptable outcome. Cron only
-- ENQUEUES; a worker drains the queue with backoff and dead-lettering.

-- Enqueues work, skipping anything already pending for the same subject.
create or replace function app.enqueue(
  p_job_type   text,
  p_payload    jsonb default '{}',
  p_dedupe_key text default null
)
returns uuid
language plpgsql
volatile
as $$
declare
  v_id uuid;
begin
  insert into public.job_queue (job_type, payload, dedupe_key)
  values (p_job_type, p_payload, p_dedupe_key)
  -- A booking enqueued for reconciliation twice is one job, not two.
  on conflict (dedupe_key) where dedupe_key is not null and status = 'pending'
  do nothing
  returning id into v_id;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reconciliation
-- ---------------------------------------------------------------------------

-- Finds bookings stuck awaiting payment and queues each for a provider check.
--
-- The client dying mid-payment is a phone running out of battery in a
-- basement, not an edge case. Without this they hold a slot nobody can book.
create or replace function app.enqueue_payment_reconciliation()
returns integer
language plpgsql
volatile
as $$
declare
  v_row   record;
  v_count integer := 0;
begin
  for v_row in select * from app.stale_pending_payments(interval '10 minutes')
  loop
    if app.enqueue(
      'reconcile_payment',
      jsonb_build_object(
        'booking_id', v_row.booking_id,
        'razorpay_order_id', v_row.razorpay_order_id
      ),
      'reconcile:' || v_row.booking_id::text
    ) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- Queues an invoice for every completed booking that has none.
create or replace function app.enqueue_missing_invoices()
returns integer
language plpgsql
volatile
as $$
declare
  v_row   record;
  v_count integer := 0;
begin
  for v_row in
    select b.id
      from public.bookings b
      left join public.invoices i
        on i.booking_id = b.id and i.document_type = 'tax_invoice'
     where b.status in ('completed', 'closed')
       and i.id is null
     limit 500
  loop
    if app.enqueue(
      'issue_invoice',
      jsonb_build_object('booking_id', v_row.id),
      'invoice:' || v_row.id::text
    ) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- Abandons bookings whose payment never arrived, releasing their slots.
create or replace function app.abandon_stale_payments(
  p_older_than interval default interval '1 hour'
)
returns integer
language plpgsql
volatile
as $$
declare
  v_row   record;
  v_count integer := 0;
begin
  for v_row in select * from app.stale_pending_payments(p_older_than)
  loop
    perform app.abandon_unpaid_booking(v_row.booking_id);
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Housekeeping
-- ---------------------------------------------------------------------------

-- Clears idempotency keys that can no longer be replayed against.
create or replace function app.prune_idempotency_keys(
  p_older_than interval default interval '7 days'
)
returns integer
language plpgsql
volatile
as $$
declare v_count integer;
begin
  delete from public.idempotency_keys
   where created_at < now() - p_older_than;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- The schedule
-- ---------------------------------------------------------------------------

do $$
begin
  -- Idempotent: re-running this migration against a database that already has
  -- the schedule must not create duplicates.
  perform cron.unschedule(jobname)
    from cron.job
   where jobname in (
     'dcw-reconcile-payments', 'dcw-abandon-stale-payments',
     'dcw-issue-invoices', 'dcw-roll-location-partitions',
     'dcw-prune-idempotency'
   );

  perform cron.schedule('dcw-reconcile-payments', '*/5 * * * *',
    $cron$ select app.enqueue_payment_reconciliation() $cron$);

  perform cron.schedule('dcw-abandon-stale-payments', '*/15 * * * *',
    $cron$ select app.abandon_stale_payments() $cron$);

  perform cron.schedule('dcw-issue-invoices', '*/10 * * * *',
    $cron$ select app.enqueue_missing_invoices() $cron$);

  -- Keeps tomorrow's partition ready and drops anything past retention.
  -- Dropping a partition is instant; deleting rows from a high-write table
  -- is not.
  --
  -- 18:30 UTC is midnight IST — pg_cron schedules in the database's timezone,
  -- which is UTC, so every daily job here is written as the UTC time that
  -- lands where we want it in Mumbai.
  perform cron.schedule('dcw-roll-location-partitions', '30 18 * * *',
    $cron$ select app.roll_location_partitions() $cron$);

  perform cron.schedule('dcw-prune-idempotency', '0 19 * * *',
    $cron$ select app.prune_idempotency_keys() $cron$);
end $$;

revoke execute on function app.enqueue(text, jsonb, text)
  from anon, authenticated;
revoke execute on function app.enqueue_payment_reconciliation()
  from anon, authenticated;
revoke execute on function app.enqueue_missing_invoices()
  from anon, authenticated;
revoke execute on function app.abandon_stale_payments(interval)
  from anon, authenticated;
revoke execute on function app.prune_idempotency_keys(interval)
  from anon, authenticated;

comment on function app.enqueue_payment_reconciliation() is
  'Cron enqueues; a worker drains. pg_net has no retry and no failure visibility, and a lost refund request is not an acceptable outcome.';
