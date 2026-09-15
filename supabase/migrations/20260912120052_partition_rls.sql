-- RLS on every location partition, including the ones created tomorrow.
--
-- `20260912120019_rls_policies.sql` turns RLS on by looping over
-- `pg_tables` — once, at migration time. `app.ensure_location_partition`
-- then creates a new table every night at midnight IST, and that loop is
-- long over. Every partition after the bootstrap window came up with
-- `relrowsecurity = false`.
--
-- Nothing was readable through it: reaching a partition directly needs a
-- grant the partition also never got, and a query through the parent is
-- filtered by the parent's policies. So this was a hole held shut by a
-- second accident rather than by a decision, which is not a thing to leave
-- in a table of live GPS traces. `01_security_invariants_test` is what
-- found it, on the first run after the calendar left the seeded window —
-- the failure mode of a "works until midnight" bug is that it works right
-- up until it doesn't.
--
-- Grants are deliberately NOT copied onto partitions. The parent is the
-- interface; `select * from washer_locations_20260916` should stay
-- "permission denied" for everyone who is not service_role.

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
  -- Both, in the same breath as the create. A partition is a table in
  -- `public`, and the invariant is that every table in `public` has RLS.
  -- FORCE as well as ENABLE, because the parent is forced and a partition
  -- that exempts the owner is a partition that behaves differently from the
  -- table it belongs to.
  execute format(
    'alter table public.%I enable row level security', partition_name
  );
  execute format(
    'alter table public.%I force row level security', partition_name
  );
end;
$$;

comment on function app.ensure_location_partition(date) is
  'Creates a day partition of washer_locations with RLS enabled and forced. Called nightly by dcw-roll-location-partitions.';

-- Repair, not just prevention: any partition already created by the nightly
-- job is still unprotected, and a deployed database has one for every day
-- since it went live.
do $$
declare part record;
begin
  for part in
    select c.relname
      from pg_class c
      join pg_inherits i on i.inhrelid = c.oid
      join pg_class p on p.oid = i.inhparent
     where p.relname = 'washer_locations'
       and not c.relrowsecurity
  loop
    execute format(
      'alter table public.%I enable row level security', part.relname
    );
    execute format(
      'alter table public.%I force row level security', part.relname
    );
  end loop;
end $$;
