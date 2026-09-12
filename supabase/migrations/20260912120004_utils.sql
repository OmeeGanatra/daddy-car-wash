-- Shared helpers: identity resolution, timestamps, and human-readable codes.

-- ---------------------------------------------------------------------------
-- Identity
-- ---------------------------------------------------------------------------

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

-- ---------------------------------------------------------------------------
-- Timestamps
-- ---------------------------------------------------------------------------

create or replace function app.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Attaches the updated_at trigger to a table. Saves repeating the same eight
-- lines on thirty tables, and guarantees they are identical.
create or replace function app.attach_updated_at(target regclass)
returns void
language plpgsql
as $$
begin
  execute format(
    'create trigger set_updated_at before update on %s
       for each row execute function app.set_updated_at()',
    target
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Booking codes
-- ---------------------------------------------------------------------------

-- Human-readable booking reference, e.g. DCW-A4F92K.
--
-- Uses an unambiguous alphabet: no O/0, no I/1/L. Customers read these aloud
-- to washers over the phone, and support staff type them from handwriting.
create or replace function app.generate_booking_code()
returns text
language plpgsql
volatile
as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  result text := '';
  i integer;
begin
  for i in 1..6 loop
    result := result || substr(
      alphabet,
      1 + floor(random() * length(alphabet))::int,
      1
    );
  end loop;
  return 'DCW-' || result;
end;
$$;

comment on function app.generate_booking_code() is
  'Unambiguous alphabet (no O/0/I/1/L) because these codes are read aloud and handwritten.';
