-- Scheduled work and the durable queue.

begin;
select plan(12);

-- ===========================================================================
-- The schedule exists
-- ===========================================================================
-- The set, not the count. A count lets a new job silently replace a deleted
-- one; naming them means adding or losing a job has to be a deliberate edit.
select set_eq(
  $$select jobname::text from cron.job where jobname like 'dcw-%'$$,
  array[
    'dcw-reconcile-payments',
    'dcw-abandon-stale-payments',
    'dcw-issue-invoices',
    'dcw-roll-location-partitions',
    'dcw-prune-idempotency',
    'dcw-expire-offers',
    'dcw-dispatch-pending',
    'dcw-dispatch-push',
    'dcw-backfill-earnings',
    'dcw-prune-rate-limits',
    'dcw-ensure-slots'
  ],
  'every scheduled job is registered, and no others');

select ok(
  (select schedule = '*/5 * * * *' from cron.job
    where jobname = 'dcw-reconcile-payments'),
  'payment reconciliation runs every five minutes, as the spec requires');

-- ===========================================================================
-- The queue
-- ===========================================================================
-- The queue is a live table and pg_cron fills it on a real schedule, so a
-- test that counts what a worker claims has to start from a known queue.
-- Deleting inside the transaction is safe; the whole file rolls back.
delete from job_queue;

select ok(app.enqueue('test_job', '{"a":1}') is not null,
  'work can be enqueued');

select ok(
  app.enqueue('test_job', '{"a":1}', 'dedupe-me') is not null,
  'a keyed job is enqueued');

select ok(
  app.enqueue('test_job', '{"a":2}', 'dedupe-me') is null,
  'and enqueuing it again while still pending is a no-op — a booking queued '
  'for reconciliation twice is one job, not two');

-- ---- claiming ------------------------------------------------------------
-- Two enqueued, not three: the third was deduped away.
select is(
  (select count(*)::int from app.claim_jobs('worker-1', 10)), 2,
  'a worker claims the due jobs');

select is(
  (select count(*)::int from app.claim_jobs('worker-2', 10)), 0,
  'and a second worker gets none of them — SKIP LOCKED means two workers '
  'never hand out the same job');

select is(
  (select count(*)::int from job_queue where status = 'running'), 2,
  'claimed jobs are marked running');

-- ---- failure and backoff -------------------------------------------------
create temp table victim as
select id from job_queue where dedupe_key = 'dedupe-me';

select lives_ok(
  format($$ select app.fail_job(%L, 'boom') $$, (select id from victim)),
  'a failed job is recorded');

select is(
  (select status::text from job_queue where id = (select id from victim)),
  'pending', 'and goes back to pending for a retry');

select ok(
  (select run_after > now() from job_queue where id = (select id from victim)),
  'scheduled into the future, so a failing job does not spin');

-- Exhausting the attempts dead-letters rather than retrying forever.
update job_queue set attempts = max_attempts
 where id = (select id from victim);
select app.fail_job((select id from victim), 'boom again');

select is(
  (select status::text from job_queue where id = (select id from victim)),
  'dead', 'a job that has exhausted its attempts is dead-lettered, not lost');

select * from finish();
rollback;
