-- Identity.
--
-- Firebase owns authentication; this table owns everything else about a
-- person. `id` stays uuid so every foreign key in the schema stays narrow;
-- `firebase_uid` carries the 28-character Firebase subject. See D004.

create table profiles (
  id            uuid primary key default gen_random_uuid(),
  firebase_uid  text        not null,
  phone         text        not null,
  full_name     text,
  email         text,
  avatar_url    text,
  role          user_role   not null default 'customer',
  status        user_status not null default 'active',
  referral_code text        not null default upper(substr(md5(gen_random_uuid()::text), 1, 8)),
  referred_by   uuid references profiles(id) on delete set null,
  locale        text        not null default 'en_IN',
  deleted_at    timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint profiles_phone_e164
    check (phone ~ '^\+91[6-9][0-9]{9}$'),
  constraint profiles_locale_supported
    check (locale in ('en_IN', 'hi_IN')),
  constraint profiles_no_self_referral
    check (referred_by is null or referred_by <> id)
);

-- Firebase subjects are globally unique forever, including across deletions.
create unique index profiles_firebase_uid_key on profiles (firebase_uid);

-- One phone number maps to exactly one live profile, and therefore exactly one
-- role (D006). Partial, so deleting an account releases the number for reuse.
create unique index profiles_phone_live_key
  on profiles (phone) where deleted_at is null;

create unique index profiles_referral_code_key on profiles (referral_code);
create index profiles_role_idx   on profiles (role) where deleted_at is null;
create index profiles_referred_by_idx on profiles (referred_by);

select app.attach_updated_at('profiles');

comment on table profiles is
  'One row per person. Authentication lives in Firebase; this is everything else.';
comment on column profiles.role is
  'Not client-writable. Changing a role requires a SECURITY DEFINER function so a customer cannot promote themselves.';

-- ---------------------------------------------------------------------------
-- Push tokens
-- ---------------------------------------------------------------------------

-- A table rather than an array on profiles: one person can hold tokens for
-- several devices, tokens expire and must be pruned when FCM reports them
-- UNREGISTERED, and a customer-app token must be distinguishable from a
-- washer-app one so an offer never lands on the wrong surface.
create table device_tokens (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references profiles(id) on delete cascade,
  token        text not null,
  platform     text not null,
  app          text not null,
  is_valid     boolean not null default true,
  last_seen_at timestamptz not null default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),

  constraint device_tokens_platform_known check (platform in ('ios', 'android')),
  constraint device_tokens_app_known      check (app in ('customer', 'washer'))
);

create unique index device_tokens_token_key on device_tokens (token);
create index device_tokens_user_idx
  on device_tokens (user_id, app) where is_valid;

select app.attach_updated_at('device_tokens');
