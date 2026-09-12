-- Booking history, evidence, and the state machine that guards transitions.

-- ---------------------------------------------------------------------------
-- Append-only event log
-- ---------------------------------------------------------------------------

create table booking_events (
  id          uuid primary key default gen_random_uuid(),
  -- Monotonic ordering key. created_at alone is not enough: now() returns the
  -- TRANSACTION timestamp, so several transitions inside one transaction (a
  -- booking going draft -> pending_payment -> confirmed in create_booking)
  -- would all carry the same instant and the timeline would be unorderable.
  seq         bigint generated always as identity,
  booking_id  uuid not null references bookings(id) on delete cascade,
  from_status booking_status,
  to_status   booking_status not null,
  actor_id    uuid references profiles(id) on delete set null,
  actor_role  user_role,
  reason      text,
  metadata    jsonb not null default '{}',
  location    geography(Point, 4326),
  -- clock_timestamp(), not now(), for the same reason.
  created_at  timestamptz not null default clock_timestamp()
);
create index booking_events_booking_idx on booking_events (booking_id, seq);
create index booking_events_status_idx  on booking_events (to_status, seq desc);

comment on table booking_events is
  'Append only. UPDATE and DELETE are revoked from every role including service_role; RLS alone would not stop an Edge Function from rewriting history.';

-- ---------------------------------------------------------------------------
-- Legal transitions
-- ---------------------------------------------------------------------------

-- A table rather than a CASE in a trigger, so the rules are introspectable,
-- diffable, and assertable against BookingStateMachine in dcw_core. The pgTAP
-- suite compares the two sets and fails if they drift.
create table booking_transitions (
  from_status booking_status not null,
  to_status   booking_status not null,
  note        text,
  primary key (from_status, to_status),
  constraint booking_transitions_no_self check (from_status <> to_status)
);

insert into booking_transitions (from_status, to_status, note) values
  ('draft',           'pending_payment',       'online payment selected'),
  ('draft',           'confirmed',             'cash on completion skips payment'),
  ('draft',           'cancelled_by_customer', null),

  ('pending_payment', 'confirmed',             'webhook captured the payment'),
  ('pending_payment', 'failed_payment',        null),
  ('pending_payment', 'cancelled_by_customer', null),

  ('failed_payment',  'pending_payment',       'retry; a failed payment is not fatal'),
  ('failed_payment',  'cancelled_by_customer', null),
  ('failed_payment',  'cancelled_by_ops',      null),

  ('confirmed',       'assigned',              null),
  ('confirmed',       'cancelled_by_customer', null),
  ('confirmed',       'cancelled_by_ops',      null),

  ('assigned',        'washer_en_route',       null),
  ('assigned',        'confirmed',             'reschedule, ops unassign, or washer release (D008)'),
  ('assigned',        'cancelled_by_customer', null),
  ('assigned',        'cancelled_by_ops',      null),
  ('assigned',        'no_show_washer',        null),

  ('washer_en_route', 'washer_arrived',        null),
  ('washer_en_route', 'confirmed',             'washer aborted; job returns to the pool'),
  ('washer_en_route', 'cancelled_by_customer', null),
  ('washer_en_route', 'cancelled_by_ops',      null),
  ('washer_en_route', 'no_show_washer',        null),

  ('washer_arrived',  'in_progress',           'start code verified'),
  ('washer_arrived',  'no_show_customer',      null),
  ('washer_arrived',  'cancelled_by_customer', null),
  ('washer_arrived',  'cancelled_by_ops',      null),

  ('in_progress',     'completed',             'completion code verified'),
  ('in_progress',     'cancelled_by_ops',      'only ops may halt a running wash'),
  ('in_progress',     'disputed',              null),

  ('completed',       'closed',                null),
  ('completed',       'disputed',              null),

  ('disputed',        'closed',                'resolution never reopens the wash');

-- ---------------------------------------------------------------------------
-- Enforcement
-- ---------------------------------------------------------------------------

create or replace function app.guard_booking_transition()
returns trigger
language plpgsql
as $$
begin
  if new.status = old.status then
    return new;
  end if;

  if not exists (
    select 1 from public.booking_transitions
     where from_status = old.status and to_status = new.status
  ) then
    raise exception
      'Illegal booking transition: % -> % (booking %)',
      old.status, new.status, old.booking_code
      using errcode = 'check_violation',
            hint = 'Legal transitions are listed in public.booking_transitions.';
  end if;

  -- Every transition leaves a trace. No exceptions.
  insert into public.booking_events (
    booking_id, from_status, to_status, actor_id, actor_role
  ) values (
    new.id, old.status, new.status, app.current_user_id(), app.current_role()
  );

  return new;
end;
$$;

create trigger guard_booking_transition
  before update of status on bookings
  for each row execute function app.guard_booking_transition();

-- The price snapshot is immutable once a booking leaves draft. Ops price
-- overrides go through a SECURITY DEFINER function that writes an audit row;
-- they never UPDATE these columns directly.
create or replace function app.guard_price_snapshot()
returns trigger
language plpgsql
as $$
begin
  if old.status <> 'draft' and (
       new.base_price_paise   is distinct from old.base_price_paise
    or new.addons_price_paise is distinct from old.addons_price_paise
    or new.travel_fee_paise   is distinct from old.travel_fee_paise
    or new.surge_uplift_paise is distinct from old.surge_uplift_paise
    or new.gst_rate_bps       is distinct from old.gst_rate_bps
    or new.sac_code           is distinct from old.sac_code
  ) then
    raise exception
      'Price snapshot is immutable once a booking leaves draft (booking %)',
      old.booking_code
      using errcode = 'check_violation',
            hint = 'Use app.override_booking_price(), which records an audit entry.';
  end if;
  return new;
end;
$$;

create trigger guard_price_snapshot
  before update on bookings
  for each row execute function app.guard_price_snapshot();

-- ---------------------------------------------------------------------------
-- Evidence
-- ---------------------------------------------------------------------------

create table booking_photos (
  id            uuid primary key default gen_random_uuid(),
  booking_id    uuid not null references bookings(id) on delete cascade,
  phase         photo_phase not null,
  angle         photo_angle not null,
  storage_path  text not null,
  uploaded_by   uuid references profiles(id) on delete set null,
  taken_at      timestamptz not null default now(),
  exif_location geography(Point, 4326),
  created_at    timestamptz not null default now()
);
create index booking_photos_booking_idx on booking_photos (booking_id, phase);

-- One photo per angle per phase; a re-shoot replaces rather than accumulates.
-- Damage photos are exempt: there can be several, at any angle.
create unique index booking_photos_unique_angle
  on booking_photos (booking_id, phase, angle)
  where phase <> 'damage';

create table booking_checklist (
  id                uuid primary key default gen_random_uuid(),
  booking_id        uuid not null references bookings(id) on delete cascade,
  checklist_item_id uuid not null references checklist_items(id) on delete restrict,
  label_snapshot    text not null,
  is_mandatory      boolean not null default true,
  is_done           boolean not null default false,
  done_at           timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),

  constraint booking_checklist_done_consistent check (
    (is_done and done_at is not null) or (not is_done and done_at is null)
  )
);
create unique index booking_checklist_unique
  on booking_checklist (booking_id, checklist_item_id);
select app.attach_updated_at('booking_checklist');
