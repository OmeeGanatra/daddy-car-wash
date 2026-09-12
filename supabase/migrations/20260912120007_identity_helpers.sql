-- Identity resolution for RLS.
--
-- Lives after `profiles` because `language sql` functions resolve their table
-- references at creation time, not at call time.

-- Maps the Firebase JWT subject to our internal profile uuid.
--
-- Firebase UIDs are 28-character strings. Using them as primary keys would
-- widen every foreign key in the schema to text; instead profiles carries both
-- and RLS resolves through this helper. STABLE means Postgres evaluates it
-- once per statement rather than once per row. See DECISIONS.md D004.
create or replace function app.current_user_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select id from public.profiles
   where firebase_uid = auth.jwt() ->> 'sub'
     and deleted_at is null
$$;

comment on function app.current_user_id() is
  'Internal profile uuid for the calling Firebase user, or NULL. NULL fails RLS closed because `col = NULL` is NULL, not true.';

-- The caller's role, or NULL when unauthenticated.
create or replace function app.current_role()
returns user_role
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role from public.profiles
   where firebase_uid = auth.jwt() ->> 'sub'
     and deleted_at is null
$$;

create or replace function app.is_admin()
returns boolean
language sql
stable
as $$
  select coalesce(app.current_role() = 'admin', false)
$$;

