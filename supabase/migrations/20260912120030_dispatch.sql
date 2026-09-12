-- Dispatch: turning a confirmed booking into an assigned washer.
--
-- The model is a ranked chain of exclusive offers, not a broadcast. One washer
-- at a time holds a live offer for a booking; if they decline or let it lapse,
-- the next rank is offered. A broadcast would be faster but it produces the
-- race every "first tap wins" marketplace has — several washers commit to the
-- same job, all but one is told no after the fact, and acceptance rate becomes
-- a lottery.
--
-- Correctness never depends on the sweeper. Expiry is carried on the row and
-- re-checked inside accept, so a late cron costs latency, not integrity.
-- See DECISIONS.md D017.

-- ---------------------------------------------------------------------------
-- Candidate selection
-- ---------------------------------------------------------------------------

-- Ranked washers who could take this booking.
--
-- Deliberately a selection, not a scoring model: zone, capability, working
-- hours and a free window are hard filters, and the ordering among survivors
-- is by acceptance rate then rating then fewest jobs today. Load balancing
-- matters more than squeezing the "best" washer, because the best washer is
-- also the one most likely to already be busy.
create or replace function app.eligible_washers(p_booking_id uuid)
returns table (washer_id uuid, rank integer)
language sql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
  with booking as (
    select b.id, b.zone_id, b.scheduled_start, b.scheduled_end,
           b.assignment_from, b.assignment_to,
           v.vehicle_class
      from public.bookings b
      join public.vehicles v on v.id = b.vehicle_id
     where b.id = p_booking_id
  ),
  -- The booking's window in IST wall-clock terms, because a washer's working
  -- hours are local times, not instants.
  local_window as (
    select (scheduled_start at time zone 'Asia/Kolkata')::date as ist_date,
           (scheduled_start at time zone 'Asia/Kolkata')::time as ist_start,
           (scheduled_end   at time zone 'Asia/Kolkata')::time as ist_end,
           extract(dow from scheduled_start at time zone 'Asia/Kolkata')::smallint
             as ist_dow
      from booking
  ),
  candidates as (
    select w.user_id,
           w.accepted_rate_bps,
           coalesce(w.rating_avg, 3.0) as rating_avg,
           (
             select count(*)
               from public.bookings b2
              where b2.washer_id = w.user_id
                and (b2.scheduled_start at time zone 'Asia/Kolkata')::date
                    = (select ist_date from local_window)
                and b2.status in ('assigned','washer_en_route',
                                  'washer_arrived','in_progress','completed')
           ) as jobs_today
      from public.washer_profiles w
      join public.washer_zones wz on wz.washer_id = w.user_id
      join booking bk on bk.zone_id = wz.zone_id
     where w.status = 'active'
       and w.kyc_status = 'verified'
       and bk.vehicle_class = any (w.capabilities)
       -- Working this day and hour, either by a scheduled shift (which wins,
       -- because it is the concrete plan) or by the recurring pattern.
       and (
         exists (
           select 1 from public.washer_shifts s, local_window lw
            where s.washer_id = w.user_id
              and s.shift_date = lw.ist_date
              and s.status in ('scheduled','started')
              and s.start_time <= lw.ist_start
              and s.end_time   >= lw.ist_end
         )
         or (
           not exists (
             select 1 from public.washer_shifts s, local_window lw
              where s.washer_id = w.user_id and s.shift_date = lw.ist_date
           )
           and exists (
             select 1 from public.washer_availability a, local_window lw
              where a.washer_id = w.user_id
                and a.is_active
                and a.day_of_week = lw.ist_dow
                and a.start_time <= lw.ist_start
                and a.end_time   >= lw.ist_end
           )
         )
       )
       -- Free across the whole assignment window. This mirrors the exclusion
       -- constraint rather than approximating it: a candidate who would be
       -- rejected by the constraint must never be offered the job.
       and not exists (
         select 1 from public.bookings b3, booking bk2
          where b3.washer_id = w.user_id
            and b3.id <> bk2.id
            and b3.status in ('assigned','washer_en_route',
                              'washer_arrived','in_progress')
            and tstzrange(b3.assignment_from, b3.assignment_to)
                && tstzrange(bk2.assignment_from, bk2.assignment_to)
       )
       -- Never re-offer to someone who already said no to this booking.
       and not exists (
         select 1 from public.booking_offers o
          where o.booking_id = p_booking_id
            and o.washer_id = w.user_id
            and o.status in ('declined','expired')
       )
  )
  select user_id,
         (row_number() over (
            order by accepted_rate_bps desc, rating_avg desc, jobs_today, user_id
          ))::integer
    from candidates
$$;

comment on function app.eligible_washers(uuid) is
  'Hard filters only. The freedom check mirrors the exclusion constraint exactly, so a washer who would be rejected on accept is never offered the job.';

-- ---------------------------------------------------------------------------
-- The offer chain
-- ---------------------------------------------------------------------------

-- Offers the booking to the next candidate who has not yet been asked.
--
-- Idempotent by design: called by the dispatcher, by decline, and by the
-- sweeper. If a live offer already stands it does nothing, so a late sweeper
-- racing a decline cannot produce two simultaneous offers.
create or replace function app.offer_next(
  p_booking_id uuid,
  p_window     interval default null
)
returns uuid
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking   record;
  v_window    interval;
  v_candidate uuid;
  v_rank      integer;
  v_offer_id  uuid;
begin
  -- Serialise the chain per booking. Without this, two concurrent declines
  -- from different ranks could each see "no live offer" and both advance.
  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id
   for update;
  if not found then
    return null;
  end if;

  -- Only a confirmed, unassigned booking is dispatchable. Anything else — paid
  -- but cancelled, already assigned, in progress — is not an error, just
  -- nothing to do.
  if v_booking.status <> 'confirmed' or v_booking.washer_id is not null then
    return null;
  end if;

  -- Lapsed offers are retired here rather than by a timer, which is what makes
  -- the sweeper optional.
  update public.booking_offers
     set status = 'expired', responded_at = now()
   where booking_id = p_booking_id
     and status = 'offered'
     and expires_at <= now();

  if exists (
    select 1 from public.booking_offers
     where booking_id = p_booking_id and status = 'offered'
  ) then
    return null;
  end if;

  select coalesce(
           p_window,
           (select (value #>> '{}')::interval
              from public.app_config where key = 'dispatch.offer_window'),
           interval '45 seconds'
         )
    into v_window;

  select e.washer_id into v_candidate
    from app.eligible_washers(p_booking_id) e
   where not exists (
     select 1 from public.booking_offers o
      where o.booking_id = p_booking_id and o.washer_id = e.washer_id
   )
   order by e.rank
   limit 1;

  if v_candidate is null then
    -- Exhausted. The booking stays confirmed and visible to ops, who can
    -- widen the zone or assign by hand. Silently failing here would be worse:
    -- a customer has paid and nobody is coming.
    -- actor_role is null deliberately: user_role has no 'system' member, and
    -- inventing one would let a machine-written row masquerade as a person's.
    insert into public.booking_events (
      booking_id, from_status, to_status, reason
    ) values (
      p_booking_id, v_booking.status, v_booking.status,
      'Dispatch exhausted: no eligible washer'
    );
    return null;
  end if;

  select coalesce(max(o.rank), 0) + 1 into v_rank
    from public.booking_offers o
   where o.booking_id = p_booking_id;

  insert into public.booking_offers (
    booking_id, washer_id, rank, status, offered_at, expires_at
  ) values (
    p_booking_id, v_candidate, v_rank, 'offered', now(), now() + v_window
  )
  returning id into v_offer_id;

  return v_offer_id;
end;
$$;

comment on function app.offer_next(uuid, interval) is
  'Idempotent: returns null when a live offer already stands, so a sweeper racing a decline cannot double-offer.';

-- ---------------------------------------------------------------------------
-- Accept
-- ---------------------------------------------------------------------------

-- The washer takes the job.
--
-- Runs as the caller's identity for the authorisation check but needs
-- definer rights to write the booking, so the caller is re-checked explicitly
-- against the offer's washer_id. Being able to see an offer is not the same
-- as being the washer it was made to.
create or replace function public.accept_offer(p_offer_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user    uuid := app.current_user_id();
  v_offer   record;
  v_booking record;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  select o.* into v_offer
    from public.booking_offers o
   where o.id = p_offer_id
   for update;
  if not found then
    raise exception 'That job is no longer available'
      using errcode = 'no_data_found';
  end if;

  if v_offer.washer_id <> v_user then
    raise exception 'That offer was not made to you'
      using errcode = 'insufficient_privilege';
  end if;

  -- Expiry is judged here, on the row, at the instant of acceptance. A washer
  -- who taps at 44.9 seconds gets the job; one who taps at 45.1 does not, and
  -- no cron schedule changes that answer.
  if v_offer.status <> 'offered' then
    raise exception 'That job is no longer available'
      using errcode = 'no_data_found';
  end if;
  -- Deliberately no "mark it expired" write here. RAISE aborts the function's
  -- subtransaction, so any update on this path would be rolled back with it —
  -- it would read as bookkeeping and do nothing. app.offer_next retires lapsed
  -- offers on its next pass, which is where the retirement actually sticks.
  if v_offer.expires_at <= now() then
    raise exception 'That job is no longer available'
      using errcode = 'no_data_found';
  end if;

  select b.* into v_booking
    from public.bookings b
   where b.id = v_offer.booking_id
   for update;

  -- Same reason: the winner's own transaction already superseded the losing
  -- offers, so there is nothing left for this path to do but refuse.
  if v_booking.status <> 'confirmed' or v_booking.washer_id is not null then
    raise exception 'That job is no longer available'
      using errcode = 'no_data_found';
  end if;

  -- The exclusion constraint is the real authority on double-booking. If it
  -- fires here it means the washer picked up another job between the
  -- eligibility check and this statement, which is exactly the race it exists
  -- to lose gracefully.
  update public.bookings
     set washer_id = v_user,
         status    = 'assigned',
         assigned_at = now()
   where id = v_offer.booking_id;

  update public.booking_offers
     set status = 'accepted', responded_at = now()
   where id = p_offer_id;

  -- Everyone else in the chain is out, including anyone ops offered in
  -- parallel. Leaving them 'offered' would let a second washer accept a job
  -- that is already taken and hit a confusing constraint error.
  update public.booking_offers
     set status = 'superseded', responded_at = now()
   where booking_id = v_offer.booking_id
     and id <> p_offer_id
     and status = 'offered';

  return jsonb_build_object(
    'booking_id', v_offer.booking_id,
    'status', 'assigned'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Decline
-- ---------------------------------------------------------------------------

create or replace function public.decline_offer(p_offer_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user  uuid := app.current_user_id();
  v_offer record;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  select o.* into v_offer
    from public.booking_offers o
   where o.id = p_offer_id
   for update;
  if not found or v_offer.washer_id <> v_user then
    raise exception 'That offer was not made to you'
      using errcode = 'insufficient_privilege';
  end if;

  -- Declining an already-dead offer is a no-op, not an error: the washer's
  -- tap and the sweeper can genuinely cross in flight.
  if v_offer.status = 'offered' then
    update public.booking_offers
       set status = 'declined', responded_at = now()
     where id = p_offer_id;

    -- A decline is a signal about this washer, not only about this booking.
    update public.washer_profiles
       set accepted_rate_bps = greatest(0, accepted_rate_bps - 200)
     where user_id = v_user;
  end if;

  perform app.offer_next(v_offer.booking_id);

  return jsonb_build_object('booking_id', v_offer.booking_id, 'declined', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Sweeper
-- ---------------------------------------------------------------------------

-- Retires lapsed offers and advances their chains.
--
-- Pure latency optimisation: every function above re-checks expiry itself, so
-- if this never ran the only symptom would be a booking waiting on a dead
-- offer until someone touched it.
create or replace function app.expire_stale_offers()
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking_id uuid;
  v_count      integer := 0;
begin
  for v_booking_id in
    select distinct booking_id
      from public.booking_offers
     where status = 'offered'
       and expires_at <= now()
  loop
    perform app.offer_next(v_booking_id);
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- Dispatch a confirmed booking that has no washer and no live offer. Covers
-- the booking whose chain was exhausted and whose zone later gained a washer,
-- and the one whose dispatch was never triggered because payment landed by
-- webhook while nothing was listening.
create or replace function app.dispatch_pending_bookings()
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking_id uuid;
  v_count      integer := 0;
begin
  for v_booking_id in
    select b.id
      from public.bookings b
     where b.status = 'confirmed'
       and b.washer_id is null
       -- Far enough out to still be worth dispatching, close enough to matter.
       and b.scheduled_start > now()
       and b.scheduled_start < now() + interval '24 hours'
       and not exists (
         select 1 from public.booking_offers o
          where o.booking_id = b.id
            and o.status = 'offered'
            and o.expires_at > now()
       )
     order by b.scheduled_start
     limit 200
  loop
    if app.offer_next(v_booking_id) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------

insert into public.app_config (key, value, description) values
  ('dispatch.offer_window', '"45 seconds"'::jsonb,
   'How long a washer has to accept before the offer passes to the next rank.')
on conflict (key) do nothing;

revoke all on function app.eligible_washers(uuid)          from public, authenticated;
revoke all on function app.offer_next(uuid, interval)      from public, authenticated;
revoke all on function app.expire_stale_offers()           from public, authenticated;
revoke all on function app.dispatch_pending_bookings()     from public, authenticated;
grant execute on function public.accept_offer(uuid)  to authenticated;
grant execute on function public.decline_offer(uuid) to authenticated;

-- Every 20 seconds is not expressible in cron, and does not need to be: the
-- offer window is re-checked on read, so this only bounds how long a lapsed
-- chain sits idle.
select cron.schedule(
  'dcw-expire-offers', '* * * * *',
  $cron$select app.expire_stale_offers()$cron$
);
select cron.schedule(
  'dcw-dispatch-pending', '*/2 * * * *',
  $cron$select app.dispatch_pending_bookings()$cron$
);
