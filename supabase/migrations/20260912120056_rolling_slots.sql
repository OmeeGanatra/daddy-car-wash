-- Slots keep themselves stocked.
--
-- A booking is made against a row in `slots`, and until now the only thing
-- that ever created one was the development seed that also invents twenty
-- customers and ten washers. The hosted database takes the reference seeds
-- and not the fake people, so it had no slots at all: every day on the booking
-- screen was empty and nobody could book anything. Nothing in the schema, the
-- console or the scheduled jobs made more as the days went by either, so even
-- a seeded database ran dry a week after it was seeded.
--
-- This keeps two weeks of one-hour windows open ahead of today, in every
-- serviceable zone, topped up just after midnight IST. It only ever adds: a
-- window that already exists — booked, full, or with a capacity someone changed
-- by hand — is left exactly as it is. Opening hours and capacity are config,
-- so changing when the business opens is a console edit, not a migration.

insert into app_config (key, value, description) values
  ('slot_first_hour', '8',  'Hour (IST, 0-22) the first bookable window of a day starts.'),
  ('slot_last_hour',  '15', 'Hour (IST, 0-22) the last bookable window of a day starts.'),
  ('slot_capacity',   '4',  'Bookings a newly opened one-hour window takes, per zone.'),
  ('slot_days_ahead', '14', 'Days of windows kept open ahead of today.')
on conflict (key) do nothing;

create or replace function app.ensure_slots()
returns integer
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  -- The IST calendar date, not the server's: at 02:00 in Mumbai it is still
  -- yesterday in UTC, and a window opened against yesterday is one nobody
  -- can book.
  v_today    date := (now() at time zone 'Asia/Kolkata')::date;
  v_first    integer;
  v_last     integer;
  v_capacity integer;
  v_days     integer;
  v_added    integer;
begin
  select (value #>> '{}')::integer into v_first
    from public.app_config where key = 'slot_first_hour';
  select (value #>> '{}')::integer into v_last
    from public.app_config where key = 'slot_last_hour';
  select (value #>> '{}')::integer into v_capacity
    from public.app_config where key = 'slot_capacity';
  select (value #>> '{}')::integer into v_days
    from public.app_config where key = 'slot_days_ahead';

  -- Clamped rather than trusted: a window starting at 23:00 would end at
  -- midnight, which `time` reads as 00:00 — before it starts — and one bad
  -- console edit would then stop every zone getting new slots at all.
  v_first    := greatest(0, least(coalesce(v_first, 8), 22));
  v_last     := greatest(v_first, least(coalesce(v_last, 15), 22));
  v_capacity := greatest(1, coalesce(v_capacity, 4));
  v_days     := greatest(1, least(coalesce(v_days, 14), 60));

  insert into public.slots (zone_id, slot_date, start_time, end_time, capacity)
  select z.id,
         v_today + d,
         time '00:00' + make_interval(hours => h),
         time '00:00' + make_interval(hours => h + 1),
         v_capacity
    from public.zones z
   cross join generate_series(0, v_days - 1) d
   cross join generate_series(v_first, v_last) h
   where z.is_serviceable
  on conflict (zone_id, slot_date, start_time) do nothing;

  get diagnostics v_added = row_count;
  return v_added;
end;
$$;

revoke all on function app.ensure_slots() from public, anon, authenticated;

comment on function app.ensure_slots() is
  'Opens the missing one-hour windows for the next slot_days_ahead days in every serviceable zone. Adds only; never touches an existing slot. Returns how many it opened.';

-- 18:35 UTC is 00:05 IST, just after the day it adds has become "today + 13".
select cron.schedule(
  'dcw-ensure-slots', '35 18 * * *',
  $cron$select app.ensure_slots()$cron$
);

-- And now, so a database that already has zones can take bookings today
-- rather than after its first midnight.
select app.ensure_slots();
