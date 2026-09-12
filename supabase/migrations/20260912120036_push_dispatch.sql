-- Waking the push sender, and recording where a washer is.
--
-- The database never talks to FCM. It posts an empty knock to an Edge Function
-- which then reads the queue itself, so the Firebase service account lives in
-- one place that is not Postgres. A database that can send push notifications
-- is a database whose compromise sends push notifications.

-- ---------------------------------------------------------------------------
-- Knocking on the sender
-- ---------------------------------------------------------------------------

-- Where to knock, and with what secret.
--
-- Both are configuration rather than code because they differ per environment
-- and neither is a credential that grants anything on its own: the secret only
-- lets a caller ask the sender to drain a queue it would drain anyway.
insert into public.app_config (key, value, description) values
  ('push.function_url', '""'::jsonb,
   'Full URL of the send-push Edge Function. Empty disables push dispatch.'),
  ('push.scheduler_secret', '""'::jsonb,
   'Shared secret the sender checks. Set per environment, never committed.')
on conflict (key) do nothing;

create or replace function app.dispatch_push()
returns bigint
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_url    text;
  v_secret text;
  v_queued integer;
begin
  select (value #>> '{}') into v_url
    from public.app_config where key = 'push.function_url';
  select (value #>> '{}') into v_secret
    from public.app_config where key = 'push.scheduler_secret';

  -- Unconfigured is the normal state locally and in CI. Silence rather than an
  -- error: a developer running the stack should not see a failing cron job
  -- every minute because they have no Firebase project.
  if coalesce(v_url, '') = '' then
    return null;
  end if;

  select count(*) into v_queued
    from public.notifications
   where status = 'queued' and channel = 'push';
  if v_queued = 0 then
    return null;
  end if;

  return net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-scheduler-secret', v_secret
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 20000
  );
end;
$$;

comment on function app.dispatch_push() is
  'Knocks; it does not carry the notifications. The sender reads the queue itself so the FCM credential never enters Postgres.';

-- Every minute. An offer expires in 45 seconds, so this is the one job whose
-- period genuinely matters — and it is why the offer notification is inserted
-- by a trigger rather than waiting for a poll.
select cron.schedule(
  'dcw-dispatch-push', '* * * * *',
  $cron$select app.dispatch_push()$cron$
);

-- ---------------------------------------------------------------------------
-- Where the washer is
-- ---------------------------------------------------------------------------

-- Records a position against an active job.
--
-- The live position the customer watches travels over Realtime Broadcast and
-- is never written here; this is the downsampled track kept for disputes and
-- for measuring how late "on the way" really was. See DECISIONS.md D015.
--
-- Writes are refused outside an active job, so a washer app with a stuck timer
-- cannot log a trail of where its owner went on their day off.
create or replace function public.record_location(
  p_booking_id uuid,
  p_lat        double precision,
  p_lng        double precision,
  p_heading    numeric default null,
  p_speed      numeric default null,
  p_accuracy   numeric default null
)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := app.current_user_id();
  v_last timestamptz;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  if not exists (
    select 1 from public.bookings
     where id = p_booking_id
       and washer_id = v_user
       and status in ('washer_en_route', 'washer_arrived', 'in_progress')
  ) then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  -- One point every 15 seconds is enough to reconstruct a journey and is a
  -- twentieth of what a 1Hz GPS feed would store. The client is not trusted to
  -- throttle itself; a buggy build must not be able to fill a partition.
  select max(recorded_at) into v_last
    from public.washer_locations
   where booking_id = p_booking_id and washer_id = v_user;

  if v_last is not null and v_last > now() - interval '15 seconds' then
    return;
  end if;

  insert into public.washer_locations (
    washer_id, booking_id, location, heading, speed, accuracy
  ) values (
    v_user, p_booking_id,
    st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
    p_heading, p_speed, p_accuracy
  );
end;
$$;

-- What the customer is allowed to see of it.
--
-- The last known point of the washer on their own booking, and nothing else:
-- not the track, not where the washer went afterwards, not any other job. A
-- view rather than a policy because "the most recent row" is not a row-level
-- predicate.
create view booking_washer_position_v
with (security_invoker = false) as
  select distinct on (l.booking_id)
         l.booking_id,
         st_y(l.location::geometry) as latitude,
         st_x(l.location::geometry) as longitude,
         l.heading,
         l.recorded_at
    from public.washer_locations l
    join public.bookings b on b.id = l.booking_id
   where b.status in ('washer_en_route', 'washer_arrived', 'in_progress')
     and (b.customer_id = app.current_user_id()
          or b.washer_id = app.current_user_id()
          or app.is_admin())
   order by l.booking_id, l.recorded_at desc;

grant select on booking_washer_position_v to authenticated;
grant execute on function public.record_location(
  uuid, double precision, double precision, numeric, numeric, numeric
) to authenticated;
revoke all on function app.dispatch_push() from public, anon, authenticated;

comment on view booking_washer_position_v is
  'Last known position only, and only while the job is live. The tracking stops being visible the moment the wash is over, because that is when it stops being anybody''s business.';
