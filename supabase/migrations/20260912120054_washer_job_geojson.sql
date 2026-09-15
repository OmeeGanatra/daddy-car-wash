-- The washer's job list returns a point the washer app can read.
--
-- `washer_job_v.location` was the raw `geography` column, which PostgREST
-- serialises as WKB hex — `0101000020E6100000DBF9...`. `LatLng.fromGeoJson`
-- expects GeoJSON, so `WasherJob.fromJson` threw on every row where the
-- address had been revealed. That is every job a washer is actually on: a
-- cancelled booking has a null location and parsed fine, so the list came
-- back holding only the jobs nobody could do, and the screen sat on its
-- loading skeleton forever. A washer could not open a job, start one, or
-- finish one.
--
-- `20260912120023_geojson_views.sql` wrote the reason down two migrations
-- later — "PostgREST returns a PostGIS geography column as WKB hex, which a
-- Flutter client would have to decode by hand" — and its own comment says
-- "unlike washer_job_v". The view was in mind and did not get the treatment.
--
-- Nothing caught it because `FakeWasherJobRepository` builds `WasherJob`
-- objects directly: no test ever fed the model a row shaped the way the
-- server shapes one. `03_rls_isolation_test` checks this view's redaction,
-- which is the column boundary, not the column's type.
--
-- Dropped and recreated rather than replaced: `create or replace view` cannot
-- change a column's type. Everything else is unchanged, including
-- `security_invoker = false`, which is load-bearing — see D013 and the
-- original comment, restated below.

drop view washer_job_v;

-- The washer app never selects from `addresses`. "Redact the address until
-- assigned" is not expressible as an RLS policy, because RLS filters rows and
-- not columns — so the redaction is a projection instead. See D013.
-- security_invoker = false deliberately. The view runs as its owner and so
-- bypasses RLS on addresses and vehicles — which is the point: those tables
-- are owner-only, so an invoker-rights view would return nothing to a washer
-- at all. The view's own WHERE clause is the access boundary, and the CASE
-- expressions are the column boundary. Both are tested in
-- supabase/tests/03_rls_isolation_test.sql.
create view washer_job_v
with (security_invoker = false)
as
select
  b.id                as booking_id,
  b.booking_code,
  b.status,
  b.scheduled_start,
  b.scheduled_end,
  b.payment_mode,
  b.total_paise,
  b.customer_notes,
  s.name              as service_name,
  s.duration_minutes,
  v.make, v.model, v.color, v.vehicle_class,

  -- Full detail only once the washer is committed to this job. Before that a
  -- washer deciding on an offer sees the neighbourhood, not the doorstep.
  case when app.washer_may_see_full_address(b.id) then a.line1 end as line1,
  case when app.washer_may_see_full_address(b.id) then a.line2 end as line2,
  case when app.washer_may_see_full_address(b.id) then a.parking_notes end
    as parking_notes,
  case when app.washer_may_see_full_address(b.id) then a.gate_access_notes end
    as gate_access_notes,
  case when app.washer_may_see_full_address(b.id) then v.registration_no end
    as registration_no,
  -- GeoJSON, like every other point this API returns. The CASE still decides
  -- whether there is a point at all; the projection only decides its shape.
  case when app.washer_may_see_full_address(b.id)
       then st_asgeojson(a.location::geometry)::jsonb end
    as location,

  -- Always visible: enough to judge distance and decide on an offer.
  a.landmark,
  a.pincode,
  a.city
from bookings b
join services  s on s.id = b.service_id
join vehicles  v on v.id = b.vehicle_id
join addresses a on a.id = b.address_id
where b.washer_id = app.current_user_id()
   or app.has_live_offer(b.id);

grant select on washer_job_v to authenticated;

comment on view washer_job_v is
  'The only path by which a washer sees address or registration detail. Redaction is a projection because RLS cannot filter columns (D013). The point is GeoJSON, as everywhere else.';
