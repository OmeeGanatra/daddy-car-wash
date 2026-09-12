-- The washer's job: en route, arrived, started, completed.
--
-- Every step is a Postgres function because every step is a state transition
-- with preconditions. The washer app posts intent — "I have arrived" — and the
-- database decides whether that is true and what it implies. A client that
-- could write `status` directly could mark a job complete from a sofa.
--
-- The two OTPs bracket the work: the customer reads the start code before
-- anything is touched, and the completion code only after they have looked at
-- the car. That is the whole dispute-prevention mechanism, so neither is
-- skippable and neither is readable by the washer who must ask for it — the
-- hashes live in private.booking_secrets, not on bookings. See D012.

-- ---------------------------------------------------------------------------
-- Shared guard
-- ---------------------------------------------------------------------------

-- Loads a booking the caller is actually the assigned washer for, locked.
--
-- Returns the row rather than a boolean so callers cannot re-read it
-- unlocked afterwards and act on a stale copy.
create or replace function app.assigned_booking_for_update(p_booking_id uuid)
returns bookings
language plpgsql
-- volatile, not stable: a stable function may not take row locks, and the
-- lock is the reason this exists.
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking bookings;
  v_user    uuid := app.current_user_id();
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id
   for update;

  -- "Not yours" and "does not exist" deliberately give the same answer. A
  -- distinguishable error would turn this into a booking-id oracle.
  if not found or v_booking.washer_id is distinct from v_user then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  return v_booking;
end;
$$;

-- ---------------------------------------------------------------------------
-- Movement
-- ---------------------------------------------------------------------------

create or replace function public.washer_depart(
  p_booking_id uuid,
  p_lat        double precision default null,
  p_lng        double precision default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking bookings := app.assigned_booking_for_update(p_booking_id);
begin
  if v_booking.status <> 'assigned' then
    raise exception 'This job is already %', v_booking.status
      using errcode = 'check_violation';
  end if;

  update public.bookings
     set status = 'washer_en_route'
   where id = p_booking_id;

  -- Nothing to do about the coupon here. D009's "released before dispatch,
  -- consumed after" is already expressed in cancel_booking, which only voids a
  -- redemption for statuses up to `assigned`. Departing makes that permanent by
  -- moving past it; a write here would be a second, drifting implementation of
  -- the same rule.

  if p_lat is not null and p_lng is not null then
    update public.booking_events
       set location = st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
     where id = (
       select id from public.booking_events
        where booking_id = p_booking_id order by seq desc limit 1
     );
  end if;

  return jsonb_build_object('status', 'washer_en_route');
end;
$$;

create or replace function public.washer_arrive(
  p_booking_id uuid,
  p_lat        double precision default null,
  p_lng        double precision default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking bookings := app.assigned_booking_for_update(p_booking_id);
begin
  if v_booking.status <> 'washer_en_route' then
    raise exception 'Mark yourself en route first'
      using errcode = 'check_violation';
  end if;

  update public.bookings
     set status = 'washer_arrived'
   where id = p_booking_id;

  if p_lat is not null and p_lng is not null then
    update public.booking_events
       set location = st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
     where id = (
       select id from public.booking_events
        where booking_id = p_booking_id order by seq desc limit 1
     );
  end if;

  return jsonb_build_object('status', 'washer_arrived');
end;
$$;

-- ---------------------------------------------------------------------------
-- Start
-- ---------------------------------------------------------------------------

-- Requires the customer's start code and the 'before' photos.
--
-- Photos first, because a "before" photo taken after the wash has begun
-- proves nothing, and the only moment we can enforce that is this one.
create or replace function public.start_job(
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
  v_min_photos integer;
  v_photos     integer;
begin
  if v_booking.status <> 'washer_arrived' then
    raise exception 'Mark yourself arrived first'
      using errcode = 'check_violation';
  end if;

  select coalesce((value #>> '{}')::integer, 4) into v_min_photos
    from public.app_config where key = 'job.min_before_photos';
  v_min_photos := coalesce(v_min_photos, 4);

  select count(*) into v_photos
    from public.booking_photos
   where booking_id = p_booking_id and phase = 'before';

  if v_photos < v_min_photos then
    raise exception 'Take % photos of the car before starting (% so far)',
      v_min_photos, v_photos
      using errcode = 'check_violation';
  end if;

  if not app.verify_booking_code(p_booking_id, p_code, 'start') then
    raise exception 'That code is not right'
      using errcode = 'invalid_password';
  end if;

  update public.bookings
     set status = 'in_progress'
   where id = p_booking_id;

  return jsonb_build_object('status', 'in_progress');
end;
$$;

-- ---------------------------------------------------------------------------
-- Checklist
-- ---------------------------------------------------------------------------

create or replace function public.set_checklist_item(
  p_item_id uuid,
  p_is_done boolean
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_row     record;
  v_booking bookings;
begin
  select c.* into v_row
    from public.booking_checklist c
   where c.id = p_item_id;
  if not found then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  v_booking := app.assigned_booking_for_update(v_row.booking_id);

  if v_booking.status <> 'in_progress' then
    raise exception 'The job is not in progress'
      using errcode = 'check_violation';
  end if;

  update public.booking_checklist
     set is_done = p_is_done,
         done_at = case when p_is_done then now() end
   where id = p_item_id;

  return jsonb_build_object('id', p_item_id, 'is_done', p_is_done);
end;
$$;

-- ---------------------------------------------------------------------------
-- Photos
-- ---------------------------------------------------------------------------

-- Records a photo the washer has already uploaded to storage.
--
-- The row, not the file, is the evidence: storage has no idea which booking a
-- path belongs to, and a washer who could attach an arbitrary path to an
-- arbitrary booking could launder another job's photos into this one.
create or replace function public.record_photo(
  p_booking_id   uuid,
  p_phase        photo_phase,
  p_angle        photo_angle,
  p_storage_path text,
  p_lat          double precision default null,
  p_lng          double precision default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking bookings := app.assigned_booking_for_update(p_booking_id);
  v_id      uuid;
begin
  if v_booking.status not in ('washer_arrived','in_progress') then
    raise exception 'Photos belong to the job, not before or after it'
      using errcode = 'check_violation';
  end if;

  -- The path must live under this booking's prefix. Without this the storage
  -- policy alone decides, and it cannot see the relationship.
  if p_storage_path not like 'bookings/' || p_booking_id::text || '/%' then
    raise exception 'That file does not belong to this job'
      using errcode = 'check_violation';
  end if;

  insert into public.booking_photos (
    booking_id, phase, angle, storage_path, uploaded_by, exif_location
  ) values (
    p_booking_id, p_phase, p_angle, p_storage_path, app.current_user_id(),
    case when p_lat is not null and p_lng is not null
         then st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
    end
  )
  returning id into v_id;

  return jsonb_build_object('id', v_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Complete
-- ---------------------------------------------------------------------------

-- The customer's completion code, every mandatory checklist item, and the
-- 'after' photos. All three, or the job is not done.
--
-- This is the gate that earnings depend on, so it is deliberately the
-- strictest function in the system.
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

  update public.bookings
     set status = 'completed'
   where id = p_booking_id;

  -- A COD job is paid in cash at this moment. Recording an actual payment row
  -- rather than only flipping the booking's status is what gives ops something
  -- to reconcile against: cash exists in a washer's pocket until someone
  -- confirms it reached the company.
  if v_booking.payment_mode = 'cod' and v_booking.payment_status <> 'paid' then
    insert into public.payments (
      booking_id, provider, amount_paise, status, method,
      collected_by, idempotency_key
    ) values (
      p_booking_id, 'cash', v_booking.total_paise, 'paid', 'cash',
      v_booking.washer_id, 'cod:' || p_booking_id::text
    )
    on conflict (idempotency_key) do nothing;

    update public.bookings
       set payment_status = 'paid'
     where id = p_booking_id;
  end if;

  update public.washer_profiles
     set jobs_completed = jobs_completed + 1
   where user_id = v_booking.washer_id;

  -- The invoice is a side effect of completion, not of a nightly sweep: the
  -- customer expects it now. The sweeper in 20260912120029 remains the safety
  -- net for the case where this fails.
  perform app.issue_invoice(p_booking_id);

  return jsonb_build_object('status', 'completed');
end;
$$;

-- ---------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------

insert into public.app_config (key, value, description) values
  ('job.min_before_photos', '4',
   'Photos required before a wash may start.'),
  ('job.min_after_photos',  '4',
   'Photos required before a wash may be marked complete.')
on conflict (key) do nothing;

revoke all on function app.assigned_booking_for_update(uuid)
  from public, anon, authenticated;

grant execute on function
  public.washer_depart(uuid, double precision, double precision),
  public.washer_arrive(uuid, double precision, double precision),
  public.start_job(uuid, text),
  public.complete_job(uuid, text),
  public.set_checklist_item(uuid, boolean),
  public.record_photo(uuid, photo_phase, photo_angle, text,
                      double precision, double precision)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Timeline
-- ---------------------------------------------------------------------------

-- When each milestone first happened, pivoted from booking_events.
--
-- Derived rather than denormalised onto bookings. Columns like arrived_at
-- would be a second source of truth that can silently disagree with the event
-- log, and the log is the one an ops dispute is settled from.
create view booking_timeline_v
with (security_invoker = true) as
  select booking_id,
         min(created_at) filter (where to_status = 'confirmed')       as confirmed_at,
         min(created_at) filter (where to_status = 'assigned')        as assigned_at,
         min(created_at) filter (where to_status = 'washer_en_route') as en_route_at,
         min(created_at) filter (where to_status = 'washer_arrived')  as arrived_at,
         min(created_at) filter (where to_status = 'in_progress')     as started_at,
         min(created_at) filter (where to_status = 'completed')       as completed_at
    from public.booking_events
   group by booking_id;

comment on view booking_timeline_v is
  'First occurrence of each milestone, from booking_events. security_invoker so it inherits the caller RLS on booking_events rather than widening it.';

grant select on booking_timeline_v to authenticated;
