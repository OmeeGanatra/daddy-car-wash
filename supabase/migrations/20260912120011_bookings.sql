-- The booking, and everything hanging off it.

create table bookings (
  id            uuid primary key default gen_random_uuid(),
  booking_code  text not null default app.generate_booking_code(),

  customer_id   uuid not null references profiles(id)  on delete restrict,
  vehicle_id    uuid not null references vehicles(id)  on delete restrict,
  address_id    uuid not null references addresses(id) on delete restrict,
  zone_id       uuid not null references zones(id)     on delete restrict,
  service_id    uuid not null references services(id)  on delete restrict,
  slot_id       uuid references slots(id) on delete set null,

  scheduled_start timestamptz not null,
  scheduled_end   timestamptz not null,

  status        booking_status not null default 'draft',
  washer_id     uuid references profiles(id) on delete set null,
  assigned_at   timestamptz,

  -- Travel-buffered window the exclusion constraint operates on. Set by
  -- trigger from scheduled_start/end; see the assignment guard below.
  assignment_from timestamptz,
  assignment_to   timestamptz,

  -- ---- Immutable price snapshot. Never recomputed from the catalogue. ----
  base_price_paise     bigint  not null default 0,
  addons_price_paise   bigint  not null default 0,
  travel_fee_paise     bigint  not null default 0,
  surge_multiplier_bps integer not null default 10000,
  surge_uplift_paise   bigint  not null default 0,
  discount_paise       bigint  not null default 0,
  coupon_id            uuid references coupons(id) on delete set null,
  subtotal_paise       bigint  not null default 0,
  gst_rate_bps         integer not null default 1800,
  gst_paise            bigint  not null default 0,
  round_off_paise      bigint  not null default 0,
  total_paise          bigint  not null default 0,
  sac_code             text    not null default '999713',

  -- ---- Tax posture, snapshotted. See D010. ----
  supplier_of_record   supplier_of_record not null default 'platform',
  gst_treatment        gst_treatment      not null default 'platform_supply',

  payment_mode   payment_mode   not null default 'online',
  payment_status payment_status not null default 'pending',

  customer_notes text,
  ops_notes      text,

  reschedule_count integer not null default 0,

  cancelled_by           uuid references profiles(id) on delete set null,
  cancellation_reason    text,
  cancellation_fee_paise bigint not null default 0,

  rating         smallint,
  rating_comment text,
  rated_at       timestamptz,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint bookings_window_ordered check (scheduled_end > scheduled_start),
  constraint bookings_rating_range check (rating is null or rating between 1 and 5),
  constraint bookings_money_non_negative check (
    base_price_paise   >= 0 and addons_price_paise >= 0 and
    travel_fee_paise   >= 0 and surge_uplift_paise >= 0 and
    discount_paise     >= 0 and gst_paise          >= 0 and
    total_paise        >= 0 and cancellation_fee_paise >= 0
  ),
  constraint bookings_surge_is_a_surge check (surge_multiplier_bps >= 10000),
  -- The reconciliation invariant the spec demands, enforced by the database
  -- rather than trusted from the client.
  constraint bookings_subtotal_reconciles check (
    subtotal_paise = base_price_paise + addons_price_paise + travel_fee_paise
                   + surge_uplift_paise - discount_paise
  ),
  constraint bookings_total_reconciles check (
    total_paise = subtotal_paise + gst_paise + round_off_paise
  ),
  -- A discount can reduce a bill to zero but never invert it.
  constraint bookings_discount_not_inverting check (
    discount_paise <= base_price_paise + addons_price_paise
                    + travel_fee_paise + surge_uplift_paise
  ),
  constraint bookings_assigned_has_washer check (
    status not in ('assigned','washer_en_route','washer_arrived','in_progress')
    or washer_id is not null
  ),
  constraint bookings_rating_complete check (
    (rating is null and rated_at is null) or (rating is not null and rated_at is not null)
  )
);

create unique index bookings_code_key on bookings (booking_code);
create index bookings_customer_idx on bookings (customer_id, scheduled_start desc);
create index bookings_washer_idx   on bookings (washer_id, scheduled_start desc)
  where washer_id is not null;
create index bookings_status_idx   on bookings (status, scheduled_start);
create index bookings_zone_slot_idx on bookings (zone_id, slot_id);
create index bookings_live_idx on bookings (scheduled_start)
  where status in ('confirmed','assigned','washer_en_route','washer_arrived','in_progress');

select app.attach_updated_at('bookings');

-- ---------------------------------------------------------------------------
-- The double-booking guard
-- ---------------------------------------------------------------------------

-- Travel buffer either side of a job. A constant rather than an app_config
-- lookup because an exclusion constraint's expression must be immutable;
-- changing it is a migration, which D016 accepts deliberately.
create or replace function app.set_assignment_window()
returns trigger
language plpgsql
as $$
declare
  buffer constant interval := interval '20 minutes';
begin
  new.assignment_from := new.scheduled_start - buffer;
  new.assignment_to   := new.scheduled_end   + buffer;
  return new;
end;
$$;

create trigger set_assignment_window
  before insert or update of scheduled_start, scheduled_end on bookings
  for each row execute function app.set_assignment_window();

-- Two bookings can never occupy one washer over overlapping windows. This is
-- structural: it holds regardless of whether the assignment code remembered to
-- take a row lock. See DECISIONS.md D016.
alter table bookings add constraint bookings_no_washer_double_booking
  exclude using gist (
    washer_id with =,
    tstzrange(assignment_from, assignment_to) with &&
  )
  where (
    washer_id is not null
    and status in ('assigned','washer_en_route','washer_arrived','in_progress')
  );

-- ---------------------------------------------------------------------------
-- Line items
-- ---------------------------------------------------------------------------

-- Add-ons as rows rather than a uuid[] on bookings: a GST invoice needs a
-- taxable value, SAC and description per line, and the price must be the one
-- that applied on the day, not whatever the catalogue says later.
create table booking_addons (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid not null references bookings(id) on delete cascade,
  addon_id    uuid not null references addons(id)   on delete restrict,
  name_snapshot text   not null,
  price_paise   bigint not null,
  sac_code      text   not null default '999713',
  quantity      integer not null default 1,
  created_at    timestamptz not null default now(),

  constraint booking_addons_non_negative check (price_paise >= 0),
  constraint booking_addons_quantity_positive check (quantity > 0)
);
create unique index booking_addons_unique on booking_addons (booking_id, addon_id);
create index booking_addons_booking_idx on booking_addons (booking_id);

-- ---------------------------------------------------------------------------
-- Job verification codes
-- ---------------------------------------------------------------------------

-- A separate table, in `private`, because RLS filters rows and not columns.
-- On `bookings` the assigned washer could simply read start_otp out of the API
-- response and begin a job without ever speaking to the customer, which makes
-- the whole verification decorative. See DECISIONS.md D012.
create table private.booking_secrets (
  booking_id        uuid primary key references public.bookings(id) on delete cascade,
  start_code_hash   text not null,
  complete_code_hash text not null,
  start_attempts    integer not null default 0,
  complete_attempts integer not null default 0,
  locked_until      timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

comment on table private.booking_secrets is
  'No client role has any grant here. Reached only via app.verify_booking_code() and app.get_my_booking_code().';
