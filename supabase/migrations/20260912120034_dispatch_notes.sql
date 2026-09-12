-- Dispatch notes belong in the audit log, not the transition log.
--
-- 20260912120030 and 20260912120033 each wrote a booking_events row for a
-- dispatch problem, with from_status = to_status. That broke a real invariant
-- the test suite enforces — exactly one event per transition — and it was the
-- wrong home anyway: booking_events is what a customer's timeline and an ops
-- dispute are read from, and "the dispatcher could not find anybody" is
-- neither a transition nor something the customer should see phrased that way.
--
-- Replaced rather than edited, because both migrations have run.

create or replace function app.note_dispatch(
  p_booking_id uuid,
  p_action     text,
  p_detail     jsonb default '{}'
)
returns void
language sql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
  insert into public.audit_log (action, entity_type, entity_id, after)
  values ('dispatch.' || p_action, 'booking', p_booking_id, p_detail)
$$;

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
    perform app.note_dispatch(p_booking_id, 'exhausted');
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

create or replace function app.dispatch_on_confirm()
returns trigger
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if new.status = 'confirmed'
     and old.status is distinct from 'confirmed'
     and new.washer_id is null then
    begin
      perform app.offer_next(new.id);
    exception
      -- Dispatch is best-effort and this trigger fires inside the transaction
      -- that recorded a payment. A dispatch failure must never roll that back:
      -- money has moved, and the cron will pick the booking up within two
      -- minutes. Losing the payment to make the offer prompt would be an
      -- extraordinarily bad trade.
      when others then
        perform app.note_dispatch(
          new.id, 'failed', jsonb_build_object('error', sqlerrm)
        );
    end;
  end if;
  return new;
end;
$$;

revoke all on function app.note_dispatch(uuid, text, jsonb)
  from public, anon, authenticated;
