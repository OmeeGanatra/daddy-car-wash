-- Zones, catalogue and coupons.

-- Three real Mumbai service areas. Boundaries are simplified rectangles, good
-- enough for development; production polygons get drawn in the ops console.
insert into zones (id, name, boundary, is_serviceable, surge_multiplier_bps, travel_fee_paise) values
  ('10000000-0000-4000-8000-000000000001', 'Mulund & Thane',
   st_geomfromtext('MULTIPOLYGON(((72.93 19.14, 73.02 19.14, 73.02 19.25, 72.93 19.25, 72.93 19.14)))', 4326)::geography,
   true, 10000, 4900),
  ('10000000-0000-4000-8000-000000000002', 'Andheri & Powai',
   st_geomfromtext('MULTIPOLYGON(((72.82 19.09, 72.93 19.09, 72.93 19.15, 72.82 19.15, 72.82 19.09)))', 4326)::geography,
   true, 12000, 3900),
  ('10000000-0000-4000-8000-000000000003', 'South Bombay',
   st_geomfromtext('MULTIPOLYGON(((72.79 18.89, 72.85 18.89, 72.85 19.02, 72.79 19.02, 72.79 18.89)))', 4326)::geography,
   true, 15000, 9900);

insert into service_categories (id, name, slug, sort_order) values
  ('20000000-0000-4000-8000-000000000001', 'Exterior',  'exterior', 1),
  ('20000000-0000-4000-8000-000000000002', 'Interior',  'interior', 2),
  ('20000000-0000-4000-8000-000000000003', 'Detailing', 'detailing', 3),
  ('20000000-0000-4000-8000-000000000004', 'Two Wheeler','two-wheeler', 4);

insert into services (id, category_id, name, slug, description, duration_minutes, water_litres_estimate, sort_order) values
  ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001',
   'Express Wash', 'express-wash', 'Quick exterior rinse, foam and dry.', 30, 18.0, 1),
  ('30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001',
   'Foam Wash', 'foam-wash', 'Snow foam, hand wash, tyre dressing and dry.', 45, 25.0, 2),
  ('30000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002',
   'Interior Detail', 'interior-detail', 'Vacuum, dashboard, upholstery and glass.', 60, 5.0, 3),
  ('30000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000003',
   'Full Detail', 'full-detail', 'Interior and exterior, clay bar and wax.', 150, 40.0, 4),
  ('30000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000003',
   'Ceramic Top-up', 'ceramic-topup', 'Ceramic coating refresh on existing coat.', 90, 20.0, 5),
  ('30000000-0000-4000-8000-000000000006', '20000000-0000-4000-8000-000000000004',
   'Bike Wash', 'bike-wash', 'Full two-wheeler wash, chain clean and polish.', 25, 12.0, 6);

-- Six services across five vehicle classes. Bike pricing only exists for the
-- bike service; everything else is car-only, which the funnel enforces by
-- offering no price for the combination.
insert into service_prices (service_id, vehicle_class, base_price_paise) values
  ('30000000-0000-4000-8000-000000000001','hatchback', 29900),
  ('30000000-0000-4000-8000-000000000001','sedan',     34900),
  ('30000000-0000-4000-8000-000000000001','suv',       39900),
  ('30000000-0000-4000-8000-000000000001','luxury',    54900),

  ('30000000-0000-4000-8000-000000000002','hatchback', 44900),
  ('30000000-0000-4000-8000-000000000002','sedan',     49900),
  ('30000000-0000-4000-8000-000000000002','suv',       59900),
  ('30000000-0000-4000-8000-000000000002','luxury',    79900),

  ('30000000-0000-4000-8000-000000000003','hatchback', 69900),
  ('30000000-0000-4000-8000-000000000003','sedan',     79900),
  ('30000000-0000-4000-8000-000000000003','suv',       94900),
  ('30000000-0000-4000-8000-000000000003','luxury',   129900),

  ('30000000-0000-4000-8000-000000000004','hatchback',179900),
  ('30000000-0000-4000-8000-000000000004','sedan',    199900),
  ('30000000-0000-4000-8000-000000000004','suv',      239900),
  ('30000000-0000-4000-8000-000000000004','luxury',   329900),

  ('30000000-0000-4000-8000-000000000005','hatchback',249900),
  ('30000000-0000-4000-8000-000000000005','sedan',    279900),
  ('30000000-0000-4000-8000-000000000005','suv',      329900),
  ('30000000-0000-4000-8000-000000000005','luxury',   449900),

  ('30000000-0000-4000-8000-000000000006','bike',      19900);

insert into addons (id, name, slug, description, price_paise, duration_minutes, applicable_vehicle_classes) values
  ('40000000-0000-4000-8000-000000000001','Interior Vacuum','interior-vacuum','Seats, mats and boot.',14900,15,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000002','Tyre Polish','tyre-polish','Dressing on all four.',9900,10,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000003','Dashboard Polish','dashboard-polish','UV-protectant finish.',7900,10,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000004','Engine Bay Clean','engine-bay','Degrease and dress.',29900,25,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000005','Headlight Restore','headlight-restore','Cut back oxidised lenses.',39900,30,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000006','Pet Hair Removal','pet-hair','Specialist tools for embedded hair.',19900,20,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000007','Windshield Coating','windshield-coating','Hydrophobic glass treatment.',24900,15,'{hatchback,sedan,suv,luxury}'),
  ('40000000-0000-4000-8000-000000000008','Chain Lubrication','chain-lube','Clean and re-lube the drive chain.',9900,10,'{bike}');

insert into service_addons (service_id, addon_id, sort_order)
select s.id, a.id, row_number() over (partition by s.id order by a.price_paise)
  from services s
  join addons a on (
    (s.slug = 'bike-wash' and a.slug = 'chain-lube')
    or (s.slug <> 'bike-wash' and a.slug <> 'chain-lube')
  );

insert into checklist_items (service_id, label, sort_order, is_mandatory)
select s.id, v.label, v.ord, v.mandatory
  from services s
 cross join (values
   ('Pre-rinse and loose dirt removed', 1, true),
   ('Foam applied and dwelled',         2, true),
   ('Panels hand washed',               3, true),
   ('Wheels and arches cleaned',        4, true),
   ('Dried with microfibre',            5, true),
   ('Glass streak-free',                6, false)
 ) as v(label, ord, mandatory)
 where s.slug <> 'bike-wash';

insert into checklist_items (service_id, label, sort_order, is_mandatory)
select s.id, v.label, v.ord, true
  from services s
 cross join (values
   ('Body washed and rinsed', 1),
   ('Chain cleaned',          2),
   ('Dried and polished',     3)
 ) as v(label, ord)
 where s.slug = 'bike-wash';

insert into coupons (code, type, discount_paise, discount_bps, max_discount_paise,
                     min_order_paise, valid_from, valid_to, usage_limit_total,
                     usage_limit_per_user, first_order_only, is_active) values
  ('FIRST50',  'percent', null, 5000, 15000,      0, now() - interval '30 days', now() + interval '365 days', null, 1, true,  true),
  ('DCW100',   'flat',  10000, null,  null,   49900, now() - interval '10 days', now() + interval '90 days',  1000, 3, false, true),
  ('MONSOON25','percent', null, 2500, 20000,  99900, now() - interval '120 days', now() - interval '30 days',  500, 1, false, true),
  ('LAUNCH200','flat',  20000, null,  null,   99900, now() - interval '60 days', now() + interval '60 days',     1, 1, false, true);

-- MONSOON25 is expired; LAUNCH200 is fully redeemed by its single-use total.
-- Both exist so the funnel's rejection paths have real data to hit.

-- Two weeks of bookable windows in every zone above, opened by the function the
-- nightly job runs (20260912120056). Without this a fresh database has zones and
-- a catalogue and nothing anyone can book until its first midnight.
select app.ensure_slots();
