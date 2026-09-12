-- Schema layout.
--
--   public   — tables PostgREST exposes, all under RLS
--   app      — helper functions RLS policies call (executable, not writable)
--   private  — secrets and internals no client role may touch at all
--
-- Splitting `private` out matters: RLS filters rows, not columns, so anything
-- that must never reach a client (OTP codes, for instance) has to live in a
-- table the client has no grant on at all. See DECISIONS.md D012.

create schema if not exists app;
create schema if not exists private;

comment on schema app is
  'Helper functions used by RLS policies and triggers. Executable by clients, never writable.';
comment on schema private is
  'Internals no client role may read or write under any circumstances. Reached only through SECURITY DEFINER functions in `app`.';

-- Clients may traverse public and app, but get no object privileges from it.
-- Every table and function grant is made explicitly in the grants migration.
grant usage on schema public to anon, authenticated;
grant usage on schema app    to anon, authenticated;

-- `private` is unreachable by any client role, by design.
revoke all on schema private from anon, authenticated, public;

-- Future tables must not inherit privileges automatically. Supabase's default
-- template grants broadly to anon/authenticated; we opt out so that a new
-- table without an explicit grant is inaccessible rather than wide open.
alter default privileges in schema public
  revoke all on tables from anon, authenticated;
alter default privileges in schema public
  revoke all on sequences from anon, authenticated;
alter default privileges in schema public
  revoke all on functions from anon, authenticated;
