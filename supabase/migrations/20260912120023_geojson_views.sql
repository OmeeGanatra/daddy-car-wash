-- GeoJSON projections.
--
-- PostgREST returns a PostGIS geography column as WKB hex, which a Flutter
-- client would have to decode by hand. These views project the point as
-- GeoJSON instead, so the data layer parses one well-known shape.
--
-- security_invoker = true: unlike washer_job_v, these are a convenience over
-- the caller's own rows, so they must inherit the owner-only RLS on the
-- underlying tables rather than bypass it.

create view addresses_v
with (security_invoker = true)
as
select
  a.id,
  a.user_id,
  a.label,
  a.line1,
  a.line2,
  a.landmark,
  a.city,
  a.state,
  a.pincode,
  a.parking_notes,
  a.gate_access_notes,
  a.is_default,
  a.created_at,
  st_asgeojson(a.location::geometry)::jsonb as location
from addresses a
where a.deleted_at is null;

grant select on addresses_v to authenticated;

comment on view addresses_v is
  'Addresses with the point as GeoJSON. security_invoker, so RLS on addresses still applies.';

-- Zone lookup for the funnel's address step.
--
-- The client never receives zone polygons: a patched client could otherwise
-- decide for itself that it is inside the service area.
create or replace function public.zone_for_point(lng double precision, lat double precision)
returns table (zone_id uuid, zone_name text, travel_fee_paise bigint,
               surge_multiplier_bps integer)
language sql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
  select z.id, z.name, z.travel_fee_paise, z.surge_multiplier_bps
    from public.zones z
   where z.is_serviceable
     and st_contains(
           z.boundary::geometry,
           st_setsrid(st_makepoint(lng, lat), 4326)
         )
   order by st_area(z.boundary::geometry) asc
   limit 1
$$;

grant execute on function public.zone_for_point(double precision, double precision)
  to authenticated;

comment on function public.zone_for_point(double precision, double precision) is
  'Smallest containing serviceable zone, or no rows. Answered server-side so the client cannot decide it is in range.';
