-- Where we operate, and when.

create table zones (
  id                  uuid primary key default gen_random_uuid(),
  name                text not null,
  -- MultiPolygon rather than Polygon: real service areas have holes (a
  -- military cantonment, a lake) and detached pockets.
  boundary            geography(MultiPolygon, 4326) not null,
  is_serviceable      boolean not null default true,
  -- 10000 bps = 1.0x. Integer, so surge never introduces float drift into a
  -- price. See D029.
  surge_multiplier_bps integer not null default 10000,
  travel_fee_paise    bigint  not null default 0,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),

  constraint zones_surge_is_a_surge check (surge_multiplier_bps >= 10000),
  constraint zones_surge_sane       check (surge_multiplier_bps <= 30000),
  constraint zones_travel_non_negative check (travel_fee_paise >= 0)
);
create index zones_boundary_idx on zones using gist (boundary);
create index zones_serviceable_idx on zones (id) where is_serviceable;
select app.attach_updated_at('zones');

comment on constraint zones_surge_sane on zones is
  'A 3x cap. Without it a fat-fingered admin entry can triple every price in a zone silently.';

-- Which serviceable zone contains a point, if any. Used by the funnel before
-- a customer is allowed past the address step, and by dispatch.
create or replace function app.zone_for_point(pt geography)
returns uuid
language sql
stable
as $$
  select id
    from public.zones
   where is_serviceable
     and st_contains(boundary::geometry, pt::geometry)
   order by st_area(boundary::geometry) asc
   limit 1
$$;

comment on function app.zone_for_point(geography) is
  'Smallest containing zone wins, so a nested premium zone beats the broad one it sits inside.';

-- ---------------------------------------------------------------------------

create table slots (
  id           uuid primary key default gen_random_uuid(),
  zone_id      uuid not null references zones(id) on delete cascade,
  -- IST calendar date. India has no DST, so a naive date is unambiguous here.
  slot_date    date not null,
  start_time   time not null,
  end_time     time not null,
  capacity     integer not null,
  booked_count integer not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),

  constraint slots_capacity_positive check (capacity > 0),
  constraint slots_booked_non_negative check (booked_count >= 0),
  -- The overselling guard. Enforced here rather than in application code so
  -- that a race in create_booking cannot get past it.
  constraint slots_not_oversold check (booked_count <= capacity),
  constraint slots_window_ordered check (end_time > start_time)
);
create unique index slots_zone_date_start_key
  on slots (zone_id, slot_date, start_time);
create index slots_available_idx
  on slots (zone_id, slot_date) where booked_count < capacity;
select app.attach_updated_at('slots');
