-- The service area: all of Greater Mumbai, run from a base in Malad.
--
-- Replaces the three development rectangles in 01_catalog, which covered
-- Mulund-and-Thane, Andheri-and-Powai and South Bombay and left the rest of the
-- city — Malad itself included — answering "we do not wash here yet".
--
-- The base shows up where the schema lets it: in what a job costs to reach.
-- A zone carries a flat travel fee, and an address is priced by the smallest
-- serviceable zone containing it (app.zone_for_point), so three nested zones
-- make three tiers by distance from Malad:
--
--   Malad & nearby   within 5 km of the base   Goregaon to Borivali    ₹0
--   Mumbai suburbs   within 15 km              Andheri, Powai, Mulund  ₹49
--   Mumbai           the rest of the city      Dadar to Colaba         ₹99
--
-- The city outline is drawn by hand, generous at the coast and careful on the
-- land borders: Thane, Navi Mumbai and Mira-Bhayandar are outside it. Sharpen
-- it in the ops console when a real boundary matters.

-- ---- where the business runs from, and the city it serves -----------------

create temp table service_area on commit drop as
select
  st_setsrid(st_makepoint(72.8484, 19.1868), 4326) as base,   -- Malad West
  st_geomfromtext('POLYGON((
    72.800 18.890, 72.790 18.930, 72.780 18.960, 72.795 19.010,
    72.805 19.050, 72.805 19.100, 72.790 19.140, 72.770 19.190,
    72.775 19.240, 72.800 19.262, 72.850 19.265, 72.880 19.262,
    72.905 19.245, 72.935 19.215, 72.960 19.195, 72.985 19.175,
    72.975 19.130, 72.955 19.085, 72.955 19.045, 72.960 19.000,
    72.925 18.975, 72.870 18.990, 72.850 18.950, 72.845 18.910,
    72.800 18.890))', 4326) as city;

-- ---- the tiers ---------------------------------------------------------------

insert into zones (id, name, name_hi, boundary, is_serviceable,
                   surge_multiplier_bps, travel_fee_paise)
select v.id::uuid, v.name, v.name_hi,
       st_multi(
         case when v.radius_m is null then a.city
              else st_intersection(
                     a.city,
                     st_buffer(a.base::geography, v.radius_m)::geometry)
         end
       )::geography,
       true, 10000, v.fee
  from service_area a,
       (values
         ('10000000-0000-4000-8000-000000000011', 'Malad & nearby',
          'मालाड और आसपास', 5000, 0),
         ('10000000-0000-4000-8000-000000000012', 'Mumbai suburbs',
          'मुंबई उपनगर', 15000, 4900),
         ('10000000-0000-4000-8000-000000000013', 'Mumbai',
          'मुंबई', null, 9900)
       ) as v(id, name, name_hi, radius_m, fee)
on conflict (id) do nothing;

-- ---- retire the development rectangles ----------------------------------------

-- Not deleted: bookings already made in them keep pointing somewhere real.
update zones set is_serviceable = false
 where id in ('10000000-0000-4000-8000-000000000001',
              '10000000-0000-4000-8000-000000000002',
              '10000000-0000-4000-8000-000000000003');

-- Anyone who worked a retired rectangle works the whole city now: with one
-- base, a washer reaches every tier, and the tier only changes the fee.
insert into washer_zones (washer_id, zone_id)
select distinct wz.washer_id, z.id
  from washer_zones wz
 cross join zones z
 where wz.zone_id in ('10000000-0000-4000-8000-000000000001',
                      '10000000-0000-4000-8000-000000000002',
                      '10000000-0000-4000-8000-000000000003')
   and z.id in ('10000000-0000-4000-8000-000000000011',
                '10000000-0000-4000-8000-000000000012',
                '10000000-0000-4000-8000-000000000013')
on conflict do nothing;

-- Two weeks of bookable windows in the new zones, today onwards.
select app.ensure_slots();
