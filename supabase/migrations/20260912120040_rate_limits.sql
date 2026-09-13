-- Rate limiting for public Edge Functions.
--
-- In Postgres rather than in the function, because Deno isolates do not share
-- memory: an in-process counter limits one instance, and the platform will
-- happily run twenty. A counter that resets whenever a cold start happens is
-- not a rate limit, it is a speed bump.
--
-- The spec requires limiting per user *and* per IP, and both matter for
-- different attacks. Per user stops one account hammering an endpoint; per IP
-- stops someone making a hundred accounts to get around that.

create table rate_limit_hits (
  -- Which endpoint, and who. Two rows per request: one keyed by user, one by
  -- IP, so exhausting one does not exhaust the other.
  bucket     text not null,
  subject    text not null,
  hit_at     timestamptz not null default clock_timestamp(),

  constraint rate_limit_hits_bucket_not_blank check (length(bucket) > 0),
  constraint rate_limit_hits_subject_not_blank check (length(subject) > 0)
);

-- The only query this table serves: count hits for one key inside a window.
create index rate_limit_hits_lookup
  on rate_limit_hits (bucket, subject, hit_at desc);

alter table rate_limit_hits enable row level security;
-- FORCE too, matching every other table: without it the owner is exempt, and
-- "RLS is on" becomes true of the catalogue and false in practice. Asserted in
-- 01_security_invariants_test.
alter table rate_limit_hits force row level security;

comment on table rate_limit_hits is
  'No RLS policy, deliberately: nothing but the service role has any business reading or writing it, and a table with RLS enabled and no policy denies everyone.';

-- ---------------------------------------------------------------------------
-- The check
-- ---------------------------------------------------------------------------

-- Records a hit and says whether it is allowed.
--
-- Records first, then counts. The other order lets two concurrent requests
-- both see a count below the limit and both proceed — which is exactly the
-- burst a rate limiter exists to stop.
create or replace function app.check_rate_limit(
  p_bucket  text,
  p_subject text,
  p_limit   integer,
  p_window  interval default interval '1 minute'
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_count integer;
  v_oldest timestamptz;
begin
  if coalesce(p_subject, '') = '' then
    -- An unidentifiable caller is limited as one crowd rather than waved
    -- through. Returning "allowed" here would make the limiter optional for
    -- anyone who omits the header it keys on.
    p_subject := 'unknown';
  end if;

  insert into public.rate_limit_hits (bucket, subject)
  values (p_bucket, p_subject);

  select count(*), min(hit_at) into v_count, v_oldest
    from public.rate_limit_hits
   where bucket = p_bucket
     and subject = p_subject
     and hit_at > clock_timestamp() - p_window;

  return jsonb_build_object(
    'allowed', v_count <= p_limit,
    'count', v_count,
    'limit', p_limit,
    -- When the window will have moved past the oldest hit, which is when one
    -- slot frees up. Sent as Retry-After so a well-behaved client waits
    -- exactly long enough instead of guessing.
    'retry_after_seconds',
      case when v_count <= p_limit then 0
           else greatest(1, ceil(extract(epoch from
                  (v_oldest + p_window) - clock_timestamp()))::integer)
      end
  );
end;
$$;

comment on function app.check_rate_limit(text, text, integer, interval) is
  'Records the hit before counting it. Counting first lets two concurrent requests both see room and both proceed.';

-- Old hits are worthless the moment they leave every window. Deleting rather
-- than partitioning: this table is small, high-churn, and nobody ever asks it
-- a historical question.
create or replace function app.prune_rate_limits()
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_deleted integer;
begin
  delete from public.rate_limit_hits
   where hit_at < now() - interval '1 hour';
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;

select cron.schedule(
  'dcw-prune-rate-limits', '*/10 * * * *',
  $cron$select app.prune_rate_limits()$cron$
);

revoke all on function app.check_rate_limit(text, text, integer, interval)
  from public, anon, authenticated;
revoke all on function app.prune_rate_limits() from public, anon, authenticated;
