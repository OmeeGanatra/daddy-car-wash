-- The service catalogue: what can be bought, and for how much.
--
-- Money is bigint paise everywhere. Rates are integer basis points, never
-- numeric or float — the same discipline as dcw_core's Paise type, so a price
-- computed in Postgres and one computed in Dart agree to the paisa. See D029.

create table service_categories (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  slug       text not null,
  sort_order integer not null default 0,
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index service_categories_slug_key on service_categories (slug);
select app.attach_updated_at('service_categories');

create table services (
  id                    uuid primary key default gen_random_uuid(),
  category_id           uuid not null references service_categories(id) on delete restrict,
  name                  text not null,
  slug                  text not null,
  description           text,
  duration_minutes      integer not null,
  water_litres_estimate numeric(6, 1),
  sac_code              text not null default '999713',
  image_url             text,
  sort_order            integer not null default 0,
  is_active             boolean not null default true,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),

  constraint services_duration_positive check (duration_minutes > 0)
);
create unique index services_slug_key on services (slug);
create index services_category_idx on services (category_id) where is_active;
select app.attach_updated_at('services');

comment on column services.sac_code is
  'Service Accounting Code for GST. 999713 is washing and cleaning services. Snapshotted onto the booking so a catalogue change never alters an issued invoice.';
comment on column services.water_litres_estimate is
  'Municipal water restrictions (Bengaluru 2024, periodic BMC cuts) can make this a compliance figure, not just a cost input.';

create table service_prices (
  id              uuid primary key default gen_random_uuid(),
  service_id      uuid not null references services(id) on delete cascade,
  vehicle_class   vehicle_class not null,
  base_price_paise bigint not null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),

  constraint service_prices_non_negative check (base_price_paise >= 0)
);
create unique index service_prices_service_class_key
  on service_prices (service_id, vehicle_class);
select app.attach_updated_at('service_prices');

create table addons (
  id                        uuid primary key default gen_random_uuid(),
  name                      text not null,
  slug                      text not null,
  description               text,
  price_paise               bigint not null,
  duration_minutes          integer not null default 0,
  applicable_vehicle_classes vehicle_class[] not null default
    '{hatchback,sedan,suv,luxury,bike}',
  sac_code                  text not null default '999713',
  is_active                 boolean not null default true,
  created_at                timestamptz not null default now(),
  updated_at                timestamptz not null default now(),

  constraint addons_non_negative check (price_paise >= 0),
  constraint addons_duration_non_negative check (duration_minutes >= 0),
  constraint addons_classes_not_empty
    check (cardinality(applicable_vehicle_classes) > 0)
);
create unique index addons_slug_key on addons (slug);
select app.attach_updated_at('addons');

create table service_addons (
  service_id uuid not null references services(id) on delete cascade,
  addon_id   uuid not null references addons(id) on delete cascade,
  sort_order integer not null default 0,
  primary key (service_id, addon_id)
);

create table checklist_items (
  id           uuid primary key default gen_random_uuid(),
  service_id   uuid not null references services(id) on delete cascade,
  label        text not null,
  sort_order   integer not null default 0,
  is_mandatory boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index checklist_items_service_idx on checklist_items (service_id, sort_order);
select app.attach_updated_at('checklist_items');
