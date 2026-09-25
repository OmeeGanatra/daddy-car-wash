-- What Supabase provided before the first migration ran.
--
-- The 54 migrations in supabase/migrations were written against Supabase's
-- Postgres image, which arrives with the API roles, an `extensions` schema,
-- `auth.jwt()` and a `storage` schema already in place. Cloud SQL arrives with
-- none of them. This file creates exactly those, and nothing the migrations
-- create themselves, so that the same unedited migration files run on both —
-- migrations are append-only, and a history that has to be rewritten to move
-- hosts is not a history. See DECISIONS.md D143.
--
-- Run once per database, before `tools/db.sh migrate`, as the most privileged
-- role available: the real superuser locally, `postgres` (a member of
-- cloudsqlsuperuser) on Cloud SQL. Every statement is idempotent.
--
-- Takes one psql variable:
--   owner  — the role that will run the migrations and so own every table and
--            SECURITY DEFINER function. `postgres` on Cloud SQL; `dcw_owner`
--            locally, deliberately not a superuser so this rig cannot pass a
--            test that Cloud SQL would fail.

\set ON_ERROR_STOP on

-- ---------------------------------------------------------------------------
-- The API roles PostgREST switches between
-- ---------------------------------------------------------------------------
--
-- anon          no JWT
-- authenticated a valid Firebase ID token
-- service_role  the backend's own workers (webhooks, the push sender)
-- authenticator the login PostgREST connects as. NOINHERIT, so it holds no
--               privileges of its own until it SETs a role from the JWT.

do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then
    create role service_role nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticator') then
    create role authenticator login noinherit;
  end if;
end $$;

grant anon, authenticated, service_role to authenticator;

-- The per-request time limits Supabase sets on these roles, which the apps have
-- always run under. PostgREST applies a role's own settings to every request it
-- makes as that role, so a runaway query from a phone is cut off in seconds
-- instead of holding one of the API's five connections for as long as it likes.
alter role anon          set statement_timeout = '3s';
alter role authenticated set statement_timeout = '8s';

-- ---------------------------------------------------------------------------
-- The owner
-- ---------------------------------------------------------------------------
--
-- Locally a separate, deliberately unprivileged role. It is the thing standing
-- in for Cloud SQL's `postgres`, which is not a superuser either; a rig whose
-- migrations ran as a superuser would bypass every check Cloud SQL enforces
-- and pass tests that production then fails.

-- psql does not expand :variables inside a dollar-quoted DO body, so the name
-- crosses over as a setting. A no-op when the owner already exists, which on
-- Cloud SQL it always does: it is `postgres`.
select set_config('dcw.owner', :'owner', false);
do $$
begin
  if not exists (
    select 1 from pg_roles where rolname = current_setting('dcw.owner')
  ) then
    execute format(
      'create role %I login nosuperuser', current_setting('dcw.owner')
    );
  end if;
end $$;

-- The owner bypasses row-level security, exactly as Supabase's `postgres`
-- does, and the design depends on it: the SECURITY DEFINER functions run as
-- the owner, and app.is_admin() reads `profiles`, whose own policy calls
-- app.is_admin() — without the bypass that recurses until the stack runs
-- out. Cloud SQL lets `postgres` grant this to itself; whether it would was
-- the open question in D143, and the real instance answered it.
alter role :"owner" bypassrls;

-- service_role is the backend's own workers, and on Supabase it arrives with
-- two things the migrations take for granted without ever saying so: it
-- ignores row-level security, and every table, sequence and function created
-- in `public` is granted to it. 20260912120020 is written on top of exactly
-- that — "RLS does not apply to service_role at all", and the append-only
-- tables REVOKE UPDATE and DELETE from it one by one, which only means
-- something if it had them to begin with.
--
-- The rig first ran without these, and all 436 tests still passed, because
-- no test acts as service_role. What that hid was a backend that could not
-- record a payment or send a push. Granted by default privileges, before the
-- first migration, so each migration's own REVOKEs land on top as they do on
-- Supabase; anon and authenticated get nothing by default here, which is what
-- 20260912120002 asks Supabase for.
alter role service_role bypassrls;
grant usage on schema public to service_role;
alter default privileges for role :"owner" in schema public
  grant all on tables to service_role;
alter default privileges for role :"owner" in schema public
  grant all on sequences to service_role;
alter default privileges for role :"owner" in schema public
  grant all on functions to service_role;

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
--
-- Created here, as the privileged role, so the `create extension if not
-- exists` lines in 20260912120001 are no-ops when the owner reaches them.
-- pg_net is not among them: Cloud SQL does not ship it, and its one job — a
-- once-a-minute knock on the push sender — is Cloud Scheduler's job on Google.

create schema if not exists extensions;
grant create on database :"DBNAME" to :"owner";
grant usage, create on schema extensions to :"owner";

-- The trusted three are created by the owner, which is how Cloud SQL does it:
-- there `postgres` both creates the extensions and runs the migrations. It
-- matters because 20260912120001 comments on btree_gist, and only an
-- extension's owner may.
set role :"owner";
create extension if not exists pgcrypto   with schema extensions;
create extension if not exists btree_gist with schema extensions;
create extension if not exists pg_trgm    with schema extensions;
reset role;

-- The untrusted ones need the privileged role in both places.
create extension if not exists postgis    with schema extensions;
create extension if not exists pg_cron;

-- pgTAP where it exists, which includes Cloud SQL. It is how the 436 tests
-- run, locally and against the real instance; nothing in the app calls it,
-- and PostgREST exposes only `public`, so it is not reachable from outside.
select exists (select 1 from pg_available_extensions where name = 'pgtap')
  as have_pgtap \gset
\if :have_pgtap
  create extension if not exists pgtap with schema extensions;
\endif

grant usage on schema extensions to anon, authenticated, service_role;

-- Supabase puts `extensions` on every session's search path, and the
-- migrations lean on it: a column typed plain `geography`, a call to plain
-- st_contains(). Set at the database so every connection gets it, the owner's
-- and PostgREST's alike.
alter database :"DBNAME" set search_path to "$user", public, extensions;

-- The owner schedules jobs in 20260912120029. pg_cron refuses anyone it has
-- not been told about.
grant usage on schema cron to :"owner";
grant all on all tables in schema cron to :"owner";

-- ---------------------------------------------------------------------------
-- auth.jwt()
-- ---------------------------------------------------------------------------
--
-- The one function from Supabase's `auth` schema the migrations call, in
-- app.current_user_id(). PostgREST puts the verified token's claims in
-- request.jwt.claims; this reads them back. Same body as Supabase's, so RLS
-- resolves the Firebase `sub` identically on both hosts.

create schema if not exists auth;

create or replace function auth.jwt()
returns jsonb
language sql
stable
as $$
  select coalesce(
    nullif(current_setting('request.jwt.claim', true), ''),
    nullif(current_setting('request.jwt.claims', true), '')
  )::jsonb
$$;

grant usage on schema auth to anon, authenticated, service_role;
grant execute on function auth.jwt() to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- storage.buckets and storage.objects
-- ---------------------------------------------------------------------------
--
-- 20260912120032 inserts a bucket row and attaches two policies to
-- storage.objects. On Google, photos live in Cloud Storage and never touch
-- these tables, but the migration has run and cannot be edited, so it needs
-- somewhere to land. The columns are exactly the ones it names.

create schema if not exists storage;

create table if not exists storage.buckets (
  id                 text primary key,
  name               text not null,
  public             boolean not null default false,
  file_size_limit    bigint,
  allowed_mime_types text[]
);

create table if not exists storage.objects (
  id        uuid primary key default gen_random_uuid(),
  bucket_id text references storage.buckets (id),
  name      text,
  owner     uuid,
  metadata  jsonb,
  created_at timestamptz not null default now()
);

alter table storage.objects enable row level security;

grant usage on schema storage to authenticated, service_role;
grant select, insert on storage.objects to authenticated;

-- ---------------------------------------------------------------------------
-- Hand over
-- ---------------------------------------------------------------------------
--
-- The owner creates every schema, table and function from here on. It needs
-- to be able to create objects in the database and in `public`, and to own
-- the policies it attaches to the storage stubs.

grant all on schema public to :"owner";
alter table storage.buckets owner to :"owner";
alter table storage.objects owner to :"owner";
alter schema storage owner to :"owner";
alter schema auth owner to :"owner";

-- The owner grants these to the API roles in 20260912120020 and needs to be
-- able to say so.
grant anon, authenticated, service_role to :"owner";
