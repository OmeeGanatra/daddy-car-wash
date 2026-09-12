-- What a customer owns: where they are, and what they drive.

create table addresses (
  user_id           uuid not null references profiles(id) on delete cascade,
  id                uuid primary key default gen_random_uuid(),
  label             text,
  line1             text not null,
  line2             text,
  landmark          text,
  city              text not null,
  state             text not null,
  pincode           text not null,
  location          geography(Point, 4326) not null,
  parking_notes     text,
  gate_access_notes text,
  is_default        boolean not null default false,
  deleted_at        timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),

  constraint addresses_pincode_valid check (pincode ~ '^[1-9][0-9]{5}$')
);

-- Zone containment and washer distance ranking both hit this index.
create index addresses_location_idx on addresses using gist (location);
create index addresses_user_idx
  on addresses (user_id) where deleted_at is null;

-- At most one default per customer, enforced rather than hoped for.
create unique index addresses_one_default_per_user
  on addresses (user_id) where is_default and deleted_at is null;

select app.attach_updated_at('addresses');

comment on column addresses.parking_notes is
  'Free text from the customer, e.g. "basement level 2, pillar 14". Shown to the washer only once assigned — see the washer_job_v view.';

-- ---------------------------------------------------------------------------

create table vehicles (
  user_id         uuid not null references profiles(id) on delete cascade,
  id              uuid primary key default gen_random_uuid(),
  make            text not null,
  model           text not null,
  year            integer,
  color           text,
  registration_no text not null,
  vehicle_class   vehicle_class not null,
  photo_url       text,
  is_default      boolean not null default false,
  deleted_at      timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),

  -- Standard state plates and the Bharat series. Mirrors Validators in
  -- dcw_core; the two are checked against each other in the pgTAP suite.
  constraint vehicles_registration_format check (
    registration_no ~ '^[A-Z]{2}[0-9]{1,2}[A-Z]{1,3}[0-9]{4}$'
    or registration_no ~ '^[0-9]{2}BH[0-9]{4}[A-Z]{1,2}$'
  ),
  constraint vehicles_year_plausible
    check (year is null or (year between 1950 and extract(year from now())::int + 1))
);

-- The same plate can legitimately move between owners when a car is sold, so
-- uniqueness is per customer rather than global.
create unique index vehicles_user_registration_key
  on vehicles (user_id, registration_no) where deleted_at is null;

create unique index vehicles_one_default_per_user
  on vehicles (user_id) where is_default and deleted_at is null;

create index vehicles_user_idx
  on vehicles (user_id) where deleted_at is null;

select app.attach_updated_at('vehicles');
