-- Rescheduling, and rating a finished wash.
--
-- Both were decided in M1 and neither was built. Reschedule is D008; the
-- surge clause in it is the part that matters, and the part a naive
-- implementation leaves out.

insert into public.app_config (key, value, description) values
  ('reschedule_free_limit', '1',
   'Free reschedules per booking. Beyond this, cancel and rebook.'),
  ('reschedule_min_hours', '2',
   'How far before the slot a reschedule must happen.')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Reschedule
-- ---------------------------------------------------------------------------

-- Moves a booking to a different slot.
--
-- Keeps the booking code, the price snapshot and the coupon. Cancel-and-rebook
-- loses all three, which is why this is a transition rather than a convenience
-- wrapper around two existing ones.
create or replace function public.reschedule_booking(
  p_booking_id uuid,
  p_slot_id    uuid
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user     uuid := app.current_user_id();
  v_booking  record;
  v_slot     record;
  v_zone     record;
  v_old_slot uuid;
  v_limit    integer;
  v_min_hours integer;
  v_start    timestamptz;
  v_end      timestamptz;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id and b.customer_id = v_user
   for update;
  if not found then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  if v_booking.status not in ('confirmed', 'assigned') then
    raise exception 'A % booking cannot be moved', v_booking.status
      using errcode = 'check_violation';
  end if;

  select coalesce((value #>> '{}')::integer, 1) into v_limit
    from public.app_config where key = 'reschedule_free_limit';
  select coalesce((value #>> '{}')::integer, 2) into v_min_hours
    from public.app_config where key = 'reschedule_min_hours';

  if v_booking.reschedule_count >= coalesce(v_limit, 1) then
    raise exception 'This booking has already been moved once'
      using errcode = 'check_violation',
            hint = 'Cancel and rebook instead.';
  end if;

  if v_booking.scheduled_start < now() + (coalesce(v_min_hours, 2) || ' hours')::interval then
    raise exception 'Too close to the slot to move it'
      using errcode = 'check_violation',
            hint = 'Cancellation terms apply inside this window.';
  end if;

  select s.* into v_slot
    from public.slots s where s.id = p_slot_id for update;
  if not found then
    raise exception 'That time is no longer available'
      using errcode = 'no_data_found';
  end if;

  if v_slot.zone_id <> v_booking.zone_id then
    -- The travel fee and the washer pool are both zone-derived, and neither is
    -- recomputed here. Moving zones is a different booking.
    raise exception 'That slot is in a different area'
      using errcode = 'check_violation';
  end if;

  if v_slot.booked_count >= v_slot.capacity then
    raise exception 'That time is fully booked' using errcode = 'check_violation';
  end if;

  -- The clause that closes the arbitrage (D008).
  --
  -- Surge is currently a zone property rather than a slot one, so this compares
  -- the zone's surge NOW against the multiplier snapshotted on the booking.
  -- That is not a formality: ops raising a zone's surge would otherwise let
  -- anyone holding an older booking move within it while keeping the cheaper
  -- price. When surge becomes time-varying the same comparison holds without
  -- changing.
  select z.surge_multiplier_bps into v_zone
    from public.zones z where z.id = v_slot.zone_id;

  if v_zone.surge_multiplier_bps > v_booking.surge_multiplier_bps then
    raise exception 'That time costs more than the one you booked'
      using errcode = 'check_violation',
            hint = 'Pick a slot at the same price or cheaper, or cancel and rebook.';
  end if;

  v_start := (v_slot.slot_date + v_slot.start_time) at time zone 'Asia/Kolkata';
  v_end   := (v_slot.slot_date + v_slot.end_time)   at time zone 'Asia/Kolkata';

  v_old_slot := v_booking.slot_id;

  update public.bookings
     set slot_id = p_slot_id,
         scheduled_start = v_start,
         scheduled_end = v_end,
         reschedule_count = reschedule_count + 1,
         -- Released, not kept. The washer accepted a time, not a booking, and
         -- the exclusion constraint would refuse the new window anyway if they
         -- are busy then.
         washer_id = null,
         assigned_at = null,
         status = 'confirmed'
   where id = p_booking_id;

  update public.slots set booked_count = booked_count + 1 where id = p_slot_id;
  if v_old_slot is not null then
    update public.slots
       set booked_count = greatest(0, booked_count - 1)
     where id = v_old_slot;
  end if;

  update public.booking_offers
     set status = 'superseded', responded_at = now()
   where booking_id = p_booking_id and status = 'offered';

  perform app.notify(v_user, 'reschedule_confirmed', p_booking_id);

  return jsonb_build_object(
    'booking_id', p_booking_id,
    'scheduled_start', v_start,
    'status', 'confirmed'
  );
end;
$$;

comment on function public.reschedule_booking(uuid, uuid) is
  'Keeps the code, the price snapshot and the coupon. Refuses a move into higher surge, which is the arbitrage a naive implementation leaves open. See DECISIONS.md D008.';

-- ---------------------------------------------------------------------------
-- Rating
-- ---------------------------------------------------------------------------

-- The customer rates a finished wash.
--
-- Writes through to the washer's running average rather than recomputing it,
-- because recomputing means scanning every booking they have ever done on
-- every rating.
create or replace function public.rate_booking(
  p_booking_id uuid,
  p_rating     smallint,
  p_comment    text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user    uuid := app.current_user_id();
  v_booking record;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;
  if p_rating < 1 or p_rating > 5 then
    raise exception 'A rating is between 1 and 5'
      using errcode = 'check_violation';
  end if;

  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id and b.customer_id = v_user
   for update;
  if not found then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  if v_booking.status not in ('completed', 'closed') then
    raise exception 'You can rate a wash once it is finished'
      using errcode = 'check_violation';
  end if;
  if v_booking.rating is not null then
    -- Once. A rating that can be changed after the washer has seen it is a
    -- lever, and the argument that follows is not one support can settle.
    raise exception 'You have already rated this wash'
      using errcode = 'check_violation';
  end if;

  update public.bookings
     set rating = p_rating, rating_comment = p_comment, rated_at = now()
   where id = p_booking_id;

  if v_booking.washer_id is not null then
    update public.washer_profiles
       set rating_count = rating_count + 1,
           rating_avg = round(
             ((coalesce(rating_avg, 0) * rating_count) + p_rating)
             / (rating_count + 1)::numeric, 2)
     where user_id = v_booking.washer_id;

    if p_rating <= 2 then
      -- A poor rating is a support signal, not just a number. Ops should see
      -- it while the customer still remembers the wash.
      perform app.note_dispatch(
        p_booking_id, 'low_rating',
        jsonb_build_object('rating', p_rating, 'comment', p_comment)
      );
    end if;

    perform app.notify(
      v_booking.washer_id, 'rating_received', p_booking_id,
      jsonb_build_object('rating', p_rating::text)
    );
  end if;

  return jsonb_build_object('booking_id', p_booking_id, 'rating', p_rating);
end;
$$;

grant execute on function public.reschedule_booking(uuid, uuid) to authenticated;
grant execute on function public.rate_booking(uuid, smallint, text) to authenticated;
