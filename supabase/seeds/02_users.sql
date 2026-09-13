-- People: 20 customers, 10 washers, 1 admin, with vehicles and addresses.

insert into profiles (id, firebase_uid, phone, full_name, email, role)
select
  ('a0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  'fb_seed_customer_' || lpad(g::text, 8, '0'),
  '+9198765' || lpad((10000 + g)::text, 5, '0'),
  (array['Asha Menon','Vikram Rao','Priya Nair','Rohan Shetty','Meera Iyer',
         'Arjun Desai','Kavya Pillai','Nikhil Joshi','Sneha Kulkarni','Aditya Bhat',
         'Ritu Malhotra','Karan Mehta','Divya Reddy','Sameer Khan','Ananya Ghosh',
         'Varun Chopra','Ishita Banerjee','Manish Gupta','Pooja Sharma','Rahul Verma'])[g],
  'customer' || g || '@example.in',
  'customer'
from generate_series(1, 20) g;

insert into profiles (id, firebase_uid, phone, full_name, role)
select
  ('b0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  'fb_seed_washer_' || lpad(g::text, 10, '0'),
  '+9198764' || lpad((20000 + g)::text, 5, '0'),
  (array['Ravi Pawar','Sunil Jadhav','Ganesh More','Amit Sawant','Prakash Patil',
         'Deepak Gaikwad','Santosh Kamble','Mahesh Bhosale','Vijay Shinde','Nitin Chavan'])[g],
  'washer'
from generate_series(1, 10) g;

insert into profiles (id, firebase_uid, phone, full_name, email, role) values
  ('c0000000-0000-4000-8000-000000000001', 'fb_seed_admin_000000000',
   '+919876300001', 'Ops Admin', 'ops@daddycarwash.com', 'admin');

-- Three addresses each for the first 20 customers, spread across the three
-- zones so dispatch has something to reason about.
insert into addresses (user_id, label, line1, landmark, city, state, pincode, location, is_default)
select
  ('a0000000-0000-4000-8000-' || lpad(c::text, 12, '0'))::uuid,
  (array['Home','Work','Parents'])[n],
  (array['A-','B-','C-'])[n] || (100 + c * n) || ', ' ||
    (array['Sunrise Apartments','Orchid Towers','Sea Breeze CHS'])[n],
  -- No leading 'Near': Address.singleLine already prefixes 'near'.
  (array['D-Mart','the Metro station','the temple'])[n],
  'Mumbai', 'Maharashtra',
  (array['400080','400076','400005'])[((c + n) % 3) + 1],
  st_point(
    (array[72.96, 72.87, 72.82])[((c + n) % 3) + 1] + (c % 7) * 0.004,
    (array[19.18, 19.12, 18.94])[((c + n) % 3) + 1] + (n % 5) * 0.004
  )::geography,
  n = 1
from generate_series(1, 20) c, generate_series(1, 3) n;

-- Two vehicles each for the first 20 customers.
--
-- The class is picked from the same index as the model, not a modulo of its
-- own. It used to drift: a Maruti Swift came out as an SUV and a Toyota
-- Innova as a sedan, which is not merely untidy — vehicle class is what
-- service_prices is keyed on, so every seeded price was for a car that was
-- not there and nobody eyeballing a screen could tell whether the pricing
-- worked.
--
-- Four classes across six models, with the fourth (luxury) carried by the
-- 3 Series. Bikes are deliberately absent: only two seeded washers handle
-- them, and a fleet of bike bookings nobody can be assigned to would look
-- like a dispatch bug rather than a seeding choice.
insert into vehicles (user_id, make, model, year, color, registration_no, vehicle_class, is_default)
select
  ('a0000000-0000-4000-8000-' || lpad(c::text, 12, '0'))::uuid,
  (array['Maruti','Honda','Hyundai','Mahindra','Tata','BMW'])[v.i],
  (array['Swift','City','Creta','XUV700','Nexon','3 Series'])[v.i],
  2018 + ((c + n) % 7),
  (array['White','Silver','Black','Blue','Red'])[((c * n) % 5) + 1],
  'MH' || lpad((((c + n) % 48) + 1)::text, 2, '0')
    || (array['AB','CD','EF','GH','JK'])[((c + n) % 5) + 1]
    || lpad(((c * 137 + n * 41) % 10000)::text, 4, '0'),
  (array['hatchback','sedan','suv','suv','suv','luxury'])[v.i]::vehicle_class,
  n = 1
from generate_series(1, 20) c,
     generate_series(1, 2) n,
     lateral (select ((c + n) % 6) + 1 as i) v;

-- Washers: all active, spread across the three zones, capable of every car
-- class. Two also do bikes.
insert into washer_profiles (user_id, status, supply_model, vehicle_type,
                             capabilities, rating_avg, rating_count, jobs_completed,
                             kyc_status, aadhaar_verified_at, pan_verified_at)
select
  ('b0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  'active',
  -- A deliberate mix, so both tax postures have live data. See D010.
  case when g <= 3 then 'employee'::supply_model else 'partner'::supply_model end,
  (array['bike','scooter','van'])[((g - 1) % 3) + 1]::washer_vehicle_type,
  case when g % 5 = 0
       then '{hatchback,sedan,suv,luxury,bike}'::vehicle_class[]
       else '{hatchback,sedan,suv}'::vehicle_class[] end,
  round((3.6 + (g % 14) * 0.1)::numeric, 2),
  20 + g * 7,
  40 + g * 13,
  'verified', now() - interval '90 days', now() - interval '90 days'
from generate_series(1, 10) g;

insert into washer_zones (washer_id, zone_id)
select
  ('b0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  ('10000000-0000-4000-8000-' || lpad((((g - 1) % 3) + 1)::text, 12, '0'))::uuid
from generate_series(1, 10) g;

-- Fourteen days of shifts.
insert into washer_shifts (washer_id, shift_date, start_time, end_time)
select
  ('b0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  (current_date + d)::date,
  case when g % 2 = 0 then time '08:00' else time '12:00' end,
  case when g % 2 = 0 then time '16:00' else time '20:00' end
from generate_series(1, 10) g, generate_series(0, 13) d;

insert into washer_availability (washer_id, day_of_week, start_time, end_time)
select
  ('b0000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
  dow,
  case when g % 2 = 0 then time '08:00' else time '12:00' end,
  case when g % 2 = 0 then time '16:00' else time '20:00' end
from generate_series(1, 10) g, generate_series(0, 6) dow;

-- Slots: three zones, seven days, eight windows a day.
insert into slots (zone_id, slot_date, start_time, end_time, capacity, booked_count)
select
  z.id,
  (current_date + d)::date,
  (time '08:00' + (h || ' hours')::interval)::time,
  (time '09:00' + (h || ' hours')::interval)::time,
  4,
  0
from zones z, generate_series(0, 6) d, generate_series(0, 7) h;
