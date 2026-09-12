-- The GeoJSON projection views.
--
-- addresses_v is security_invoker, so it must inherit owner-only RLS. A view
-- that quietly bypasses it would be a far worse leak than the raw table,
-- because nothing about the call site would look suspicious.

begin;
select plan(7);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('a5000000-0000-4000-8000-000000000001', 'fb_view_asha_0000000000',
   '+919876500031', 'Asha', 'customer'),
  ('a5000000-0000-4000-8000-000000000002', 'fb_view_vikram_00000000',
   '+919876500032', 'Vikram', 'customer');

insert into addresses (id, user_id, line1, landmark, city, state, pincode, location)
values
  ('a6000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001',
   '12 Hill Road', 'Mehboob Studio', 'Mumbai', 'Maharashtra', '400050',
   st_point(72.8264, 19.0544)::geography),
  ('a6000000-0000-4000-8000-000000000002', 'a5000000-0000-4000-8000-000000000002',
   '5 Carter Road', 'Otters Club', 'Mumbai', 'Maharashtra', '400050',
   st_point(72.8200, 19.0600)::geography);

-- ---- the projection itself ------------------------------------------------

select is(
  (select location ->> 'type' from addresses_v
    where id = 'a6000000-0000-4000-8000-000000000001'),
  'Point',
  'the view projects the point as GeoJSON, not WKB hex'
);

select is(
  (select (location -> 'coordinates' ->> 0)::numeric from addresses_v
    where id = 'a6000000-0000-4000-8000-000000000001'),
  72.8264::numeric,
  'GeoJSON puts longitude first, matching what the Dart LatLng parser expects'
);

select is(
  (select (location -> 'coordinates' ->> 1)::numeric from addresses_v
    where id = 'a6000000-0000-4000-8000-000000000001'),
  19.0544::numeric,
  'and latitude second'
);

-- ---- RLS still applies through the view -----------------------------------

set local role authenticated;
set local request.jwt.claims = '{"sub":"fb_view_asha_0000000000","role":"authenticated"}';

select is(
  (select count(*)::int from addresses_v), 1,
  'a customer sees only their own address through the view'
);

select is(
  (select line1 from addresses_v), '12 Hill Road',
  'and it is theirs'
);

set local request.jwt.claims = '{"sub":"fb_view_vikram_00000000","role":"authenticated"}';

select is(
  (select line1 from addresses_v), '5 Carter Road',
  'a different customer sees a different address, not both'
);

-- ---- the zone lookup ------------------------------------------------------

reset role;
insert into zones (id, name, boundary, travel_fee_paise, surge_multiplier_bps)
values ('a7000000-0000-4000-8000-000000000001', 'View Test Zone',
        st_geomfromtext('MULTIPOLYGON(((72.80 19.00,72.90 19.00,72.90 19.10,72.80 19.10,72.80 19.00)))', 4326)::geography,
        4900, 12000);

select is(
  (select zone_name from zone_for_point(72.8264, 19.0544)),
  'View Test Zone',
  'a point inside a serviceable zone resolves to it'
);

select * from finish();
rollback;
