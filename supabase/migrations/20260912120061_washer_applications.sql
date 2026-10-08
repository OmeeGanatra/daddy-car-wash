-- Washers apply from the app; ops approve them in one step.
--
-- The washer app signed people in and created their profile as a washer, then
-- told them they had not applied — with nothing anywhere that let them apply.
-- Every washer so far was made by hand in SQL. And approving one in the
-- console only changed their status, while dispatch also needs them verified,
-- in some zones, and available at the slot's hour, so an "approved" washer was
-- never offered a job.
--
-- apply_as_washer is the application: the vehicle they travel on and the
-- areas they want to work in, recorded as 'applied'. It also gives them the
-- hours every slot falls in, so approval is the only step left.
-- ops_approve_washer is that step: active, and identity verified by the
-- person approving — who is the one who checked it, and is on the audit log
-- saying so. See D157.

create or replace function public.apply_as_washer(
  p_vehicle_type washer_vehicle_type,
  p_zone_ids     uuid[] default null
)
returns public.washer_profiles
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_me   uuid := app.current_user_id();
  v_role user_role;
  v_row  public.washer_profiles;
begin
  if v_me is null then
    raise exception 'Not signed in' using errcode = '28000';
  end if;
  select role into v_role from public.profiles where id = v_me;
  if v_role is distinct from 'washer' then
    raise exception 'Only a washer account can apply. Sign up in the WASHIT Partner app.'
      using errcode = '42501';
  end if;
  if not coalesce(
    (app.check_rate_limit('apply_as_washer', v_me::text, 10, interval '1 hour') ->> 'allowed')::boolean,
    false
  ) then
    raise exception 'Too many attempts. Try again later.' using errcode = 'P0001';
  end if;

  -- Applying twice is a no-op: the first application stands, whatever has
  -- happened to it since.
  select * into v_row from public.washer_profiles where user_id = v_me;
  if found then
    return v_row;
  end if;

  insert into public.washer_profiles (user_id, status, vehicle_type)
  values (v_me, 'applied', p_vehicle_type)
  returning * into v_row;

  -- The areas asked for, if any are ones we serve; otherwise all of them.
  insert into public.washer_zones (washer_id, zone_id)
  select v_me, z.id
    from public.zones z
   where z.is_serviceable
     and (coalesce(cardinality(p_zone_ids), 0) = 0 or z.id = any (p_zone_ids));
  if not found then
    insert into public.washer_zones (washer_id, zone_id)
    select v_me, z.id from public.zones z where z.is_serviceable;
  end if;

  -- Every day, wide enough for every slot the slot generator can make.
  insert into public.washer_availability (washer_id, day_of_week, start_time, end_time)
  select v_me, d, time '07:00', time '21:00' from generate_series(0, 6) d;

  return v_row;
end;
$$;

comment on function public.apply_as_washer(washer_vehicle_type, uuid[]) is
  'A signed-in washer applies: vehicle and areas, recorded as applied, with every-day hours. Idempotent.';

revoke execute on function public.apply_as_washer(washer_vehicle_type, uuid[]) from public, anon;
grant execute on function public.apply_as_washer(washer_vehicle_type, uuid[]) to authenticated;


create or replace function public.ops_approve_washer(p_washer_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_before public.washer_profiles;
begin
  perform app.require_admin();

  select * into v_before from public.washer_profiles
   where user_id = p_washer_id for update;
  if not found then
    raise exception 'No such washer' using errcode = 'no_data_found';
  end if;

  update public.washer_profiles
     set status = 'active', kyc_status = 'verified'
   where user_id = p_washer_id;

  -- An application made before apply_as_washer existed may have no areas or
  -- hours; an approved washer with neither would never be offered a job.
  if not exists (select 1 from public.washer_zones where washer_id = p_washer_id) then
    insert into public.washer_zones (washer_id, zone_id)
    select p_washer_id, z.id from public.zones z where z.is_serviceable;
  end if;
  if not exists (select 1 from public.washer_availability where washer_id = p_washer_id) then
    insert into public.washer_availability (washer_id, day_of_week, start_time, end_time)
    select p_washer_id, d, time '07:00', time '21:00' from generate_series(0, 6) d;
  end if;

  perform app.record_admin_action(
    'washer.approved', 'washer', p_washer_id,
    jsonb_build_object('status', v_before.status, 'kyc_status', v_before.kyc_status),
    jsonb_build_object('status', 'active', 'kyc_status', 'verified')
  );

  return jsonb_build_object('washer_id', p_washer_id, 'status', 'active');
end;
$$;

comment on function public.ops_approve_washer(uuid) is
  'Admin only. Makes a washer dispatchable: active, identity verified by the approving admin, with areas and hours if they had none.';

revoke execute on function public.ops_approve_washer(uuid) from public, anon;
grant execute on function public.ops_approve_washer(uuid) to authenticated;
