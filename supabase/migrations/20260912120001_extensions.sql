-- Extensions. Installed into the `extensions` schema rather than `public` so
-- that application objects and extension objects never collide, and so a
-- `public` grant cannot accidentally expose extension internals.

create extension if not exists postgis      with schema extensions;
create extension if not exists pgcrypto     with schema extensions;
create extension if not exists btree_gist   with schema extensions;
create extension if not exists pg_trgm      with schema extensions;

-- Scheduling and outbound HTTP for Edge Function invocation. pg_net is
-- fire-and-forget with no retry, so anything that must not be lost goes
-- through the durable job_queue instead (see the infra migration).
create extension if not exists pg_cron;
create extension if not exists pg_net       with schema extensions;

-- Test-only. Present in local and CI databases; never invoked in production.
create extension if not exists pgtap        with schema extensions;

comment on extension btree_gist is
  'Required by the bookings exclusion constraint that makes double-booking a washer structurally impossible. See DECISIONS.md D016.';
