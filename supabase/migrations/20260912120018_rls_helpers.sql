-- Predicates RLS policies reuse. Kept as functions so a rule is defined once
-- and every policy that needs it cannot drift.

create or replace function app.is_assigned_washer(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.bookings
     where id = p_booking_id
       and washer_id = app.current_user_id()
  )
$$;

-- True while the caller holds a live offer on this booking. Lets a washer see
-- enough to decide, and stops as soon as the offer expires or is superseded.
create or replace function app.has_live_offer(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.booking_offers
     where booking_id = p_booking_id
       and washer_id  = app.current_user_id()
       and status     = 'offered'
       and expires_at > now()
  )
$$;

-- Whether the booking has progressed far enough for the washer to be given the
-- full address. Before this point the washer_job_v view redacts it to landmark
-- and pincode. See DECISIONS.md D013.
create or replace function app.washer_may_see_full_address(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.bookings
     where id = p_booking_id
       and washer_id = app.current_user_id()
       and status in ('assigned','washer_en_route','washer_arrived','in_progress')
  )
$$;

create or replace function app.owns_booking(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.bookings
     where id = p_booking_id
       and customer_id = app.current_user_id()
  )
$$;
