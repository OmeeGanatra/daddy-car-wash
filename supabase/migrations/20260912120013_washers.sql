-- Supply: who can work, where, when.

create table washer_profiles (
  user_id      uuid primary key references profiles(id) on delete cascade,
  status       washer_status not null default 'applied',
  -- Decides supplier of record, and therefore GST, TCS §52 and TDS §194-O.
  supply_model supply_model  not null default 'partner',
  vehicle_type washer_vehicle_type not null default 'bike',
  kit_id       text,
  water_capacity_litres integer,

  -- Which vehicle classes this washer is equipped and trained for.
  capabilities vehicle_class[] not null default '{hatchback,sedan,suv}',

  rating_avg      numeric(3, 2),
  rating_count    integer not null default 0,
  jobs_completed  integer not null default 0,
  accepted_rate_bps integer not null default 10000,

  kyc_status         kyc_status not null default 'pending',
  -- Deliberately no Aadhaar number column. Aadhaar Act §29 and the DPDP Act
  -- make storing the number a liability with no upside; we keep only the fact
  -- that an offline eKYC/DigiLocker check passed, and the vendor's reference.
  aadhaar_verified_at timestamptz,
  kyc_vendor_ref      text,
  pan_verified_at     timestamptz,
  pan_last4           text,
  dl_number_last4     text,
  gstin               text,

  -- Payout rails are provider-agnostic. Razorpay Route and RazorpayX have
  -- different onboarding models and the choice is a Phase 7 decision; baking
  -- razorpayx_* into the schema now would prejudge it.
  payout_provider     text,
  payout_contact_ref  text,
  payout_account_ref  text,
  bank_account_last4  text,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint washer_profiles_rating_range
    check (rating_avg is null or rating_avg between 1 and 5),
  constraint washer_profiles_capabilities_not_empty
    check (cardinality(capabilities) > 0),
  constraint washer_profiles_accepted_rate_range
    check (accepted_rate_bps between 0 and 10000),
  -- A GST-registered partner must supply a GSTIN; an employee never needs one.
  constraint washer_profiles_gstin_format
    check (gstin is null or gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][0-9A-Z]{3}$')
);
create index washer_profiles_active_idx on washer_profiles (status)
  where status = 'active';
select app.attach_updated_at('washer_profiles');

comment on column washer_profiles.aadhaar_verified_at is
  'The Aadhaar NUMBER is never stored. Only the verification outcome and the vendor reference.';

-- ---------------------------------------------------------------------------

-- A junction rather than a uuid[] on washer_profiles: dispatch filters on zone
-- on every offer round, and this is the hottest query in the system.
create table washer_zones (
  washer_id uuid not null references washer_profiles(user_id) on delete cascade,
  zone_id   uuid not null references zones(id) on delete cascade,
  primary key (washer_id, zone_id)
);
create index washer_zones_zone_idx on washer_zones (zone_id);

create table washer_documents (
  id            uuid primary key default gen_random_uuid(),
  washer_id     uuid not null references washer_profiles(user_id) on delete cascade,
  doc_type      text not null,
  storage_path  text not null,
  status        doc_status not null default 'pending',
  reviewed_by   uuid references profiles(id) on delete set null,
  reviewed_at   timestamptz,
  reject_reason text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint washer_documents_rejection_has_reason
    check (status <> 'rejected' or reject_reason is not null)
);
create index washer_documents_washer_idx on washer_documents (washer_id, doc_type);
create index washer_documents_queue_idx  on washer_documents (status, created_at)
  where status = 'pending';
select app.attach_updated_at('washer_documents');

-- Recurring weekly availability the roster is generated from.
create table washer_availability (
  id          uuid primary key default gen_random_uuid(),
  washer_id   uuid not null references washer_profiles(user_id) on delete cascade,
  day_of_week smallint not null,
  start_time  time not null,
  end_time    time not null,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),

  constraint washer_availability_dow_range check (day_of_week between 0 and 6),
  constraint washer_availability_window_ordered check (end_time > start_time)
);
create index washer_availability_washer_idx
  on washer_availability (washer_id, day_of_week) where is_active;
select app.attach_updated_at('washer_availability');

-- Concrete shifts. Dispatch matches against these, not against availability.
create table washer_shifts (
  id         uuid primary key default gen_random_uuid(),
  washer_id  uuid not null references washer_profiles(user_id) on delete cascade,
  shift_date date not null,
  start_time time not null,
  end_time   time not null,
  status     text not null default 'scheduled',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint washer_shifts_window_ordered check (end_time > start_time),
  constraint washer_shifts_status_known
    check (status in ('scheduled','started','ended','absent','cancelled'))
);
create unique index washer_shifts_unique
  on washer_shifts (washer_id, shift_date, start_time);
create index washer_shifts_date_idx on washer_shifts (shift_date, washer_id);
select app.attach_updated_at('washer_shifts');

-- ---------------------------------------------------------------------------
-- Dispatch offers
-- ---------------------------------------------------------------------------

create table booking_offers (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid not null references bookings(id) on delete cascade,
  washer_id   uuid not null references washer_profiles(user_id) on delete cascade,
  rank        integer not null,
  status      offer_status not null default 'offered',
  offered_at  timestamptz not null default now(),
  -- Expiry is carried on the row and checked on accept. Correctness never
  -- depends on a sweeper running on time; the sweeper only advances the
  -- chain. See DECISIONS.md D017.
  expires_at  timestamptz not null,
  responded_at timestamptz,
  created_at  timestamptz not null default now(),

  constraint booking_offers_expiry_after_offer check (expires_at > offered_at)
);
create unique index booking_offers_unique on booking_offers (booking_id, washer_id);
create index booking_offers_open_idx on booking_offers (expires_at)
  where status = 'offered';
create index booking_offers_washer_idx on booking_offers (washer_id, status);

comment on column booking_offers.expires_at is
  'A 45-second window cannot be driven by a 60-second cron. Accept checks this atomically; the sweeper is a latency optimisation, not a correctness mechanism.';
