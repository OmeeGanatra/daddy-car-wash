-- Washer location history.
--
-- The live map does NOT read from here — that rides Realtime Broadcast on a
-- per-booking channel, which avoids evaluating RLS per change per subscriber
-- on the highest-write table in the system (D015). This table holds a
-- downsampled track for dispute evidence only, at roughly one point a minute
-- rather than the four a minute the washer app emits.
--
-- Partitioned by day with a seven-day retention window.

create table washer_locations (
  id          uuid not null default gen_random_uuid(),
  washer_id   uuid not null references washer_profiles(user_id) on delete cascade,
  booking_id  uuid references bookings(id) on delete set null,
  location    geography(Point, 4326) not null,
  heading     numeric(5, 2),
  speed       numeric(6, 2),
  accuracy    numeric(6, 2),
  recorded_at timestamptz not null default now(),

  primary key (id, recorded_at)
) partition by range (recorded_at);

create index washer_locations_washer_idx on washer_locations (washer_id, recorded_at desc);
create index washer_locations_booking_idx on washer_locations (booking_id, recorded_at);

-- Creates the partition covering a given day, if it does not exist.
create or replace function app.ensure_location_partition(target_date date)
returns void
language plpgsql
as $$
declare
  partition_name text := 'washer_locations_' || to_char(target_date, 'YYYYMMDD');
begin
  if to_regclass('public.' || partition_name) is not null then
    return;
  end if;
  execute format(
    'create table public.%I partition of public.washer_locations
       for values from (%L) to (%L)',
    partition_name, target_date, target_date + 1
  );
end;
$$;

-- Keeps a rolling window: today plus the next two days ready, anything older
-- than the retention period dropped. Dropping a partition is instant; deleting
-- rows from a high-write table is not.
create or replace function app.roll_location_partitions(retention_days integer default 7)
returns void
language plpgsql
as $$
declare
  d date;
  victim record;
begin
  for d in
    select generate_series(current_date - 1, current_date + 2, interval '1 day')::date
  loop
    perform app.ensure_location_partition(d);
  end loop;

  for victim in
    select c.relname
      from pg_class c
      join pg_inherits i on i.inhrelid = c.oid
      join pg_class p on p.oid = i.inhparent
     where p.relname = 'washer_locations'
       and c.relname < 'washer_locations_'
           || to_char(current_date - retention_days, 'YYYYMMDD')
  loop
    execute format('drop table if exists public.%I', victim.relname);
  end loop;
end;
$$;

-- Bootstrap today's window so the first write has somewhere to land.
select app.roll_location_partitions();
