-- Slots keep themselves stocked.
--
-- The hosted database had zones, a catalogue and not one slot, because only
-- the dev seed ever made any. What matters: windows appear in serviceable
-- zones for the days ahead, in IST, and running it again never disturbs a
-- window that exists — least of all one somebody has booked.

begin;
select plan(9);

-- Only this suite's zones are counted, so the seeded ones do not matter.
insert into zones (id, name, boundary, is_serviceable) values
  ('ea000000-0000-4000-8000-000000000001', 'Slot Zone Open',
   st_geomfromtext('MULTIPOLYGON(((60 5,60.1 5,60.1 5.1,60 5.1,60 5)))', 4326)::geography,
   true),
  ('ea000000-0000-4000-8000-000000000002', 'Slot Zone Closed',
   st_geomfromtext('MULTIPOLYGON(((61 5,61.1 5,61.1 5.1,61 5.1,61 5)))', 4326)::geography,
   false);

select cmp_ok(app.ensure_slots(), '>=', 8 * 14,
  'a new zone gets its windows opened');

select is(
  (select count(*)::integer from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000001'),
  8 * 14,
  'eight one-hour windows a day, 08:00 to 16:00, for fourteen days');

select is(
  (select count(*)::integer from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000002'),
  0, 'a zone that is not serviceable gets none');

select is(
  (select min(slot_date) from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000001'),
  (now() at time zone 'Asia/Kolkata')::date,
  'starting today in Mumbai, not today in UTC');

select is(
  (select (min(start_time), max(end_time))::text from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000001'),
  '(08:00:00,16:00:00)', 'from the first window to the end of the last');

-- Somebody has booked into one window, and ops made another bigger by hand.
update slots set booked_count = 3
 where zone_id = 'ea000000-0000-4000-8000-000000000001'
   and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1
   and start_time = '10:00';
update slots set capacity = 9
 where zone_id = 'ea000000-0000-4000-8000-000000000001'
   and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1
   and start_time = '11:00';

select is(app.ensure_slots(), 0,
  'running again opens nothing new');
select is(
  (select array[booked_count, capacity] from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000001'
      and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1
      and start_time in ('10:00', '11:00')
    order by start_time
    limit 1),
  array[3, 4],
  'and leaves a booked window''s count alone');
select is(
  (select capacity from slots
    where zone_id = 'ea000000-0000-4000-8000-000000000001'
      and slot_date = (now() at time zone 'Asia/Kolkata')::date + 1
      and start_time = '11:00'),
  9, 'and a capacity ops changed by hand');

select isnt_empty(
  $$ select 1 from cron.job where jobname = 'dcw-ensure-slots' $$,
  'and it runs every night on its own');

select * from finish();
rollback;
