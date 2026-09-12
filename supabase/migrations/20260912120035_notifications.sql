-- Notification delivery.
--
-- The catalogue of 46 templates has existed since 20260912120016 with nothing
-- to send it. This is the machinery: one entry point that decides whether a
-- message may be sent, one payload builder so every template sees the same
-- variables, and triggers that fire on the state changes people care about.
--
-- Copy stays in the database. Support fixing a confusing sentence must not
-- require a release through two app stores.

-- ---------------------------------------------------------------------------
-- Quiet hours
-- ---------------------------------------------------------------------------

-- Whether a non-transactional message may be sent right now.
--
-- Transactional messages ignore this entirely: "your washer has arrived" at
-- 9:05pm is the whole point of the booking. Marketing at 9:05pm is a
-- complaint, and under the DPDP Act a consent question rather than a courtesy.
create or replace function app.inside_quiet_hours(p_at timestamptz default now())
returns boolean
language sql
stable
as $$
  select extract(hour from p_at at time zone 'Asia/Kolkata')::integer
         not between 8 and 20
$$;

comment on function app.inside_quiet_hours(timestamptz) is
  'IST, because a customer in Mumbai does not care what hour it is in UTC.';

-- ---------------------------------------------------------------------------
-- The payload every booking template sees
-- ---------------------------------------------------------------------------

-- Built once, in one place, so `{{service}}` cannot mean the service name in
-- one message and the slug in another. Missing values are omitted rather than
-- rendered as the word "null".
create or replace function app.booking_notification_payload(p_booking_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'booking_id',   b.id,
    'booking_code', b.booking_code,
    'service',      s.name,
    'vehicle',      v.make || ' ' || v.model,
    'slot',         to_char(b.scheduled_start at time zone 'Asia/Kolkata',
                            'FMDay FMDD Mon, FMHH12:MI AM'),
    'duration',     s.duration_minutes::text,
    'amount',       '₹' || (b.total_paise / 100)::text,
    'address_label', coalesce(a.landmark, a.line1),
    'washer_name',  p.full_name,
    'washer_rating', to_char(w.rating_avg, 'FM9.9')
  ))
    from public.bookings b
    join public.services s on s.id = b.service_id
    join public.vehicles v on v.id = b.vehicle_id
    join public.addresses a on a.id = b.address_id
    left join public.profiles p on p.id = b.washer_id
    left join public.washer_profiles w on w.user_id = b.washer_id
   where b.id = p_booking_id
$$;

-- ---------------------------------------------------------------------------
-- The entry point
-- ---------------------------------------------------------------------------

-- Queues one notification, or declines to.
--
-- Returns the row id, or null when the message was suppressed. Null is a
-- normal outcome, not a failure: an unknown template, a muted category and a
-- marketing push at midnight all end here.
create or replace function app.notify(
  p_user_id      uuid,
  p_template_key text,
  p_booking_id   uuid default null,
  p_extra        jsonb default '{}'
)
returns uuid
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_template record;
  v_payload  jsonb;
  v_id       uuid;
begin
  select * into v_template
    from public.notification_templates
   where key = p_template_key and is_active;
  if not found then
    return null;
  end if;

  if not v_template.is_transactional then
    -- Preferences default to on, so a user who has never opened the settings
    -- screen still receives what they agreed to at sign-up. Only an explicit
    -- `false` silences a category.
    if exists (
      select 1 from public.notification_preferences
       where user_id = p_user_id
         and category = v_template.category
         and not is_enabled
    ) then
      return null;
    end if;

    if app.inside_quiet_hours() then
      return null;
    end if;
  end if;

  v_payload := coalesce(
    case when p_booking_id is null then '{}'::jsonb
         else app.booking_notification_payload(p_booking_id) end,
    '{}'::jsonb
  ) || coalesce(p_extra, '{}'::jsonb);

  insert into public.notifications (
    user_id, booking_id, channel, template_key, payload
  ) values (
    p_user_id, p_booking_id, v_template.channel, p_template_key, v_payload
  )
  returning id into v_id;

  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- What each transition tells whom
-- ---------------------------------------------------------------------------

-- One trigger rather than a notify call scattered through every RPC.
--
-- A booking's status is the single fact all these messages describe, so
-- hanging them off the status change means a transition can never happen
-- without the people involved being told — including transitions ops makes by
-- hand, which no RPC would have covered.
create or replace function app.notify_on_transition()
returns trigger
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_customer_key text;
  v_washer_key   text;
begin
  if new.status = old.status then
    return new;
  end if;

  v_customer_key := case new.status
    when 'confirmed'            then 'booking_confirmed'
    when 'assigned'             then 'washer_assigned'
    when 'washer_en_route'      then 'washer_en_route'
    when 'washer_arrived'       then 'washer_arrived'
    when 'in_progress'          then 'job_started'
    when 'completed'            then 'job_completed'
    when 'cancelled_by_ops'     then 'booking_cancelled_by_ops'
    when 'failed_payment'       then 'payment_failed'
    else null
  end;

  -- The washer is told only what they did not already do themselves. They do
  -- not need a push saying they arrived somewhere.
  v_washer_key := case new.status
    when 'cancelled_by_customer' then 'job_cancelled_by_customer'
    when 'cancelled_by_ops'      then 'job_cancelled_by_customer'
    else null
  end;

  if v_customer_key is not null then
    perform app.notify(new.customer_id, v_customer_key, new.id);
  end if;

  -- old.washer_id, because a cancellation releases the washer in the same
  -- statement and new.washer_id is already null by the time this runs.
  if v_washer_key is not null and old.washer_id is not null then
    perform app.notify(old.washer_id, v_washer_key, new.id);
  end if;

  return new;
end;
$$;

create trigger notify_on_transition
  after update of status on bookings
  for each row execute function app.notify_on_transition();

-- A washer who has just been offered a job has seconds to answer, so this one
-- cannot wait for a poll.
create or replace function app.notify_on_offer()
returns trigger
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if new.status = 'offered' then
    perform app.notify(
      new.washer_id, 'offer_new', new.booking_id,
      jsonb_build_object(
        'offer_id', new.id,
        'expires_at', new.expires_at
      )
    );
  end if;
  return new;
end;
$$;

create trigger notify_on_offer
  after insert on booking_offers
  for each row execute function app.notify_on_offer();

-- ---------------------------------------------------------------------------
-- Device tokens
-- ---------------------------------------------------------------------------

-- Registers this device for push.
--
-- Upsert on the token rather than on (user, app): the same handset can be
-- signed out and into a different account, and FCM will happily keep handing
-- the old owner's notifications to whoever holds the token.
create or replace function public.register_device_token(
  p_token    text,
  p_platform text,
  p_app      text
)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := app.current_user_id();
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  insert into public.device_tokens (user_id, token, platform, app)
  values (v_user, p_token, p_platform, p_app)
  on conflict (token) do update
    set user_id      = excluded.user_id,
        platform     = excluded.platform,
        app          = excluded.app,
        is_valid     = true,
        last_seen_at = now(),
        updated_at   = now();
end;
$$;

-- The unique index on (token) and the partial index on (user_id, app) already
-- exist from 20260912120005; the upsert above depends on the first.

-- Called when the app opens a notification, so open rates are measured from
-- behaviour rather than guessed.
create or replace function public.mark_notification_opened(p_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  update public.notifications
     set opened_at = coalesce(opened_at, now())
   where id = p_id and user_id = app.current_user_id();
end;
$$;

-- ---------------------------------------------------------------------------
-- Preferences
-- ---------------------------------------------------------------------------

create or replace function public.set_notification_preference(
  p_category   text,
  p_is_enabled boolean
)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := app.current_user_id();
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  -- Transactional categories are not negotiable and are not offered in the UI.
  -- Refusing here too means a crafted request cannot silence "your washer has
  -- arrived" and then dispute the visit.
  if p_category not in ('marketing') then
    raise exception 'That category cannot be turned off'
      using errcode = 'check_violation';
  end if;

  insert into public.notification_preferences (user_id, category, is_enabled)
  values (v_user, p_category, p_is_enabled)
  on conflict (user_id, category) do update set is_enabled = excluded.is_enabled;
end;
$$;

-- ---------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------

revoke all on function app.notify(uuid, text, uuid, jsonb)
  from public, anon, authenticated;
revoke all on function app.booking_notification_payload(uuid)
  from public, anon, authenticated;
grant execute on function public.register_device_token(text, text, text)
  to authenticated;
grant execute on function public.mark_notification_opened(uuid) to authenticated;
grant execute on function public.set_notification_preference(text, boolean)
  to authenticated;
