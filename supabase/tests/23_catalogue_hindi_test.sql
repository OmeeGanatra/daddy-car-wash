-- Hindi for the catalogue, and what happens without it.
--
-- The fallback is the whole point. A service added tomorrow has no Hindi, and
-- what a Hindi phone must show then is the English name — visible and correct
-- — rather than an empty row, which reads as a bug in the app.

begin;
select plan(12);

-- ---- fixtures -------------------------------------------------------------
insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('e7000000-0000-4000-8000-000000000001'::uuid, 'fb_hi_customer_0000000',
   '+919876500901', 'Hindi Customer', 'customer');

insert into zones (id, name, name_hi, boundary, travel_fee_paise,
                   surge_multiplier_bps)
values
  ('e7100000-0000-4000-8000-000000000001'::uuid, 'Hindi Zone', 'हिंदी ज़ोन',
   st_geomfromtext('MULTIPOLYGON(((74.0 12.0,74.1 12.0,74.1 12.1,74.0 12.1,74.0 12.0)))', 4326)::geography,
   0, 10000);

insert into addresses (id, user_id, line1, city, state, pincode, location)
values
  ('e7200000-0000-4000-8000-000000000001'::uuid,
   'e7000000-0000-4000-8000-000000000001'::uuid,
   '1 Hindi Road', 'Mumbai', 'Maharashtra', '400060',
   st_point(74.05, 12.05)::geography);

insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
values
  ('e7300000-0000-4000-8000-000000000001'::uuid,
   'e7000000-0000-4000-8000-000000000001'::uuid,
   'Honda', 'City', 'MH31HI3131', 'sedan');

insert into service_categories (id, name, slug) values
  ('e7400000-0000-4000-8000-000000000001'::uuid, 'Hindi Cat', 'hi-cat');

-- One translated service and one that nobody has got to yet.
insert into services (id, category_id, name, name_hi, slug, duration_minutes)
values
  ('e7500000-0000-4000-8000-000000000001'::uuid,
   'e7400000-0000-4000-8000-000000000001'::uuid,
   'Hindi Wash', 'हिंदी वॉश', 'hi-wash', 45),
  ('e7500000-0000-4000-8000-000000000002'::uuid,
   'e7400000-0000-4000-8000-000000000001'::uuid,
   'Brand New Wash', null, 'brand-new-wash', 45);

insert into service_prices (service_id, vehicle_class, base_price_paise) values
  ('e7500000-0000-4000-8000-000000000001'::uuid, 'sedan', 50000),
  ('e7500000-0000-4000-8000-000000000002'::uuid, 'sedan', 50000);

insert into addons (id, name, name_hi, slug, price_paise, duration_minutes,
                    applicable_vehicle_classes)
values
  ('e7600000-0000-4000-8000-000000000001'::uuid,
   'Hindi Addon', 'हिंदी ऐडऑन', 'hi-addon', 10000, 10, '{sedan}'),
  ('e7600000-0000-4000-8000-000000000002'::uuid,
   'Untranslated Addon', null, 'new-addon', 10000, 10, '{sedan}');

-- ---- the columns exist and are optional -----------------------------------
select has_column('services', 'name_hi',
  'services carries a Hindi name');
select has_column('services', 'description_hi',
  'services carries a Hindi description');
select has_column('addons', 'name_hi',
  'addons carries a Hindi name');
select has_column('zones', 'name_hi',
  'zones carries a Hindi name');
select col_is_null('public', 'services', 'name_hi',
  'and it is nullable, so a service can ship before its translation does');

-- ---- the quote wrapper attaches them --------------------------------------
set local request.jwt.claims =
  '{"sub":"fb_hi_customer_0000000","role":"authenticated"}';

create function pg_temp.quoted(p_service uuid, p_addon uuid)
returns jsonb language sql as $$
  select public.quote_booking(
    p_service,
    'e7300000-0000-4000-8000-000000000001'::uuid,
    'e7200000-0000-4000-8000-000000000001'::uuid,
    array[p_addon],
    now() + interval '2 days'
  );
$$;

select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000001'::uuid,
                 'e7600000-0000-4000-8000-000000000001'::uuid)
    ->> 'service_name_hi',
  'हिंदी वॉश',
  'the quote carries the Hindi service name');

select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000001'::uuid,
                 'e7600000-0000-4000-8000-000000000001'::uuid)
    ->> 'zone_name_hi',
  'हिंदी ज़ोन',
  'and the Hindi zone name');

select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000001'::uuid,
                 'e7600000-0000-4000-8000-000000000001'::uuid)
    -> 'addons' -> 0 ->> 'label_hi',
  'हिंदी ऐडऑन',
  'and a Hindi label on each add-on line');

-- ---- and leaves the English alone -----------------------------------------
select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000001'::uuid,
                 'e7600000-0000-4000-8000-000000000001'::uuid)
    ->> 'service_name',
  'Hindi Wash',
  'the English name is still there, for a reader that wants it');

select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000002'::uuid,
                 'e7600000-0000-4000-8000-000000000002'::uuid)
    ->> 'service_name_hi',
  null,
  'an untranslated service reports null rather than inventing Hindi');

select is(
  pg_temp.quoted('e7500000-0000-4000-8000-000000000002'::uuid,
                 'e7600000-0000-4000-8000-000000000002'::uuid)
    -> 'addons' -> 0 ->> 'label',
  'Untranslated Addon',
  'and its add-on still has an English label to fall back to');

-- The figures must not move. A display name is a display name.
select is(
  (pg_temp.quoted('e7500000-0000-4000-8000-000000000001'::uuid,
                  'e7600000-0000-4000-8000-000000000001'::uuid)
    ->> 'total_paise')::bigint,
  (pg_temp.quoted('e7500000-0000-4000-8000-000000000002'::uuid,
                  'e7600000-0000-4000-8000-000000000002'::uuid)
    ->> 'total_paise')::bigint,
  'translating a name changes nothing about what is charged');

select * from finish();
rollback;
