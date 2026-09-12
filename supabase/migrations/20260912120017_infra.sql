-- Idempotency and durable background work.

-- Every mutating Edge Function accepts an Idempotency-Key and dedupes here,
-- returning the stored response on replay rather than acting twice.
create table idempotency_keys (
  key           text primary key,
  user_id       uuid references profiles(id) on delete set null,
  endpoint      text not null,
  request_hash  text not null,
  response_body jsonb,
  status_code   integer,
  state         text not null default 'in_progress',
  created_at    timestamptz not null default now(),
  completed_at  timestamptz,

  constraint idempotency_keys_state_known
    check (state in ('in_progress','completed','failed'))
);
create index idempotency_keys_cleanup_idx on idempotency_keys (created_at);

comment on column idempotency_keys.request_hash is
  'Same key with a different body is a client bug, not a replay, and must be rejected rather than silently returning the first response.';

-- Durable queue.
--
-- pg_net is fire-and-forget with no retry and no visibility into failure. Work
-- that must not be lost — payment reconciliation, refunds, payouts, invoice
-- generation — goes through here instead: claimed with a lock, retried with
-- backoff, and dead-lettered rather than vanishing.
create table job_queue (
  id            uuid primary key default gen_random_uuid(),
  job_type      text not null,
  payload       jsonb not null default '{}',
  status        job_status not null default 'pending',
  attempts      integer not null default 0,
  max_attempts  integer not null default 5,
  run_after     timestamptz not null default now(),
  locked_at     timestamptz,
  locked_by     text,
  last_error    text,
  dedupe_key    text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint job_queue_attempts_sane check (attempts >= 0 and max_attempts > 0)
);
create index job_queue_ready_idx on job_queue (run_after, id)
  where status = 'pending';
create index job_queue_dead_idx on job_queue (created_at) where status = 'dead';
-- Lets a caller enqueue "reconcile booking X" repeatedly without piling up.
create unique index job_queue_dedupe_key
  on job_queue (dedupe_key) where dedupe_key is not null and status = 'pending';
select app.attach_updated_at('job_queue');

-- Claims up to `batch_size` due jobs. SKIP LOCKED so concurrent workers never
-- block one another or hand out the same job twice.
create or replace function app.claim_jobs(worker text, batch_size integer default 10)
returns setof job_queue
language sql
volatile
as $$
  update public.job_queue q
     set status = 'running',
         attempts = q.attempts + 1,
         locked_at = now(),
         locked_by = worker,
         updated_at = now()
   where q.id in (
     select id from public.job_queue
      where status = 'pending' and run_after <= now()
      order by run_after
      for update skip locked
      limit batch_size
   )
  returning *;
$$;

-- Exponential backoff with jitter, dead-lettering at max_attempts.
create or replace function app.fail_job(job_id uuid, err text)
returns void
language plpgsql
as $$
declare
  j record;
  backoff interval;
begin
  select * into j from public.job_queue where id = job_id;
  if not found then
    return;
  end if;

  if j.attempts >= j.max_attempts then
    update public.job_queue
       set status = 'dead', last_error = err, updated_at = now()
     where id = job_id;
    return;
  end if;

  -- 2^attempts seconds, plus up to 50% jitter so retries do not synchronise.
  backoff := make_interval(secs =>
    least(power(2, j.attempts)::numeric, 3600) * (1 + random() * 0.5));

  update public.job_queue
     set status = 'pending',
         run_after = now() + backoff,
         locked_at = null,
         locked_by = null,
         last_error = err,
         updated_at = now()
   where id = job_id;
end;
$$;
