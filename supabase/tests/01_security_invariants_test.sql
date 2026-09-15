-- Structural security guarantees. These assert properties of the schema
-- itself, so a new table added without RLS or an accidental grant on an
-- append-only table fails CI rather than reaching production.

begin;
select plan(15);

-- ---------------------------------------------------------------------------
select is_empty(
  $$ select tablename from pg_tables t
      where schemaname = 'public'
        and not exists (
          select 1 from pg_class c
           where c.relname = t.tablename
             and c.relnamespace = 'public'::regnamespace
             and c.relrowsecurity
        ) $$,
  'every table in public has RLS enabled'
);

-- A table created *after* this migration ran is the case the loop in
-- 20260912120019 cannot cover: it iterated pg_tables once, and the nightly
-- partition job has been making new ones ever since. Asserted by creating
-- one rather than by reading today's, because today's is only ever wrong
-- after midnight — which is how this got missed until the calendar moved.
select lives_ok(
  $$ select app.ensure_location_partition(current_date + 90) $$,
  'a partition can be created for a day nothing has reached yet'
);

select is(
  (select c.relrowsecurity from pg_class c
    where c.relname =
      'washer_locations_' || to_char(current_date + 90, 'YYYYMMDD')),
  true,
  'and it comes up with RLS enabled, not just the ones the migration saw'
);

select is(
  (select c.relforcerowsecurity from pg_class c
    where c.relname =
      'washer_locations_' || to_char(current_date + 90, 'YYYYMMDD')),
  true,
  'and forced, so it behaves the way the table it belongs to does'
);

select is_empty(
  $$ select c.relname from pg_class c
      where c.relnamespace = 'public'::regnamespace
        and c.relkind = 'r'
        and c.relrowsecurity
        and not c.relforcerowsecurity $$,
  'every table also FORCEs RLS, so the owner is not exempt'
);

-- ---------------------------------------------------------------------------
-- Append-only tables. RLS cannot express this: service_role ignores RLS
-- entirely, so the guarantee has to live in the grant table.
-- ---------------------------------------------------------------------------

select is_empty(
  $$ select table_name || '.' || privilege_type
       from information_schema.table_privileges
      where table_schema = 'public'
        and table_name in ('booking_events','audit_log','wallet_ledger','washer_ledger')
        and privilege_type in ('UPDATE','DELETE','TRUNCATE')
        and grantee in ('anon','authenticated','service_role') $$,
  'no role can UPDATE or DELETE an append-only table, service_role included'
);

select is_empty(
  $$ select table_name || '.' || privilege_type
       from information_schema.table_privileges
      where table_schema = 'public'
        and table_name in ('payments','refunds','washer_earnings','payouts','invoices')
        and privilege_type in ('INSERT','UPDATE','DELETE')
        and grantee in ('anon','authenticated') $$,
  'clients cannot write to any money table'
);

-- ---------------------------------------------------------------------------
-- The OTP hashes must be unreachable by every client role. If this fails the
-- job verification is decorative. See DECISIONS.md D012.
-- ---------------------------------------------------------------------------

select is_empty(
  $$ select grantee from information_schema.table_privileges
      where table_schema = 'private'
        and grantee in ('anon','authenticated','service_role') $$,
  'private schema is unreachable by anon, authenticated and service_role'
);

select is_empty(
  $$ select column_name from information_schema.columns
      where table_schema = 'public' and table_name = 'bookings'
        and column_name in ('start_otp','complete_otp') $$,
  'verification codes are not columns on bookings'
);

-- ---------------------------------------------------------------------------
-- Column-level protection on profiles and bookings.
-- ---------------------------------------------------------------------------

select is_empty(
  $$ select column_name from information_schema.column_privileges
      where table_schema = 'public' and table_name = 'profiles'
        and privilege_type = 'UPDATE'
        and grantee = 'authenticated'
        and column_name in ('role','status','phone','firebase_uid','referral_code') $$,
  'a user cannot update their own role, status, phone or firebase uid'
);

select is_empty(
  $$ select column_name from information_schema.column_privileges
      where table_schema = 'public' and table_name = 'bookings'
        and privilege_type = 'UPDATE'
        and grantee = 'authenticated'
        and column_name in (
          'status','washer_id','total_paise','subtotal_paise','gst_paise',
          'payment_status','base_price_paise','discount_paise','booking_code'
        ) $$,
  'a client cannot update booking status, washer, payment status or any total'
);

-- ---------------------------------------------------------------------------
select ok(
  (select count(*) from pg_constraint
    where conname = 'bookings_no_washer_double_booking'
      and contype = 'x') = 1,
  'the washer double-booking exclusion constraint exists'
);

-- ===========================================================================
-- Money is never a float
-- ===========================================================================

-- Checked by hand during the final audit, and then written down, because an
-- invariant nobody re-checks is one that holds until the next migration.

select is(
  (select count(*)::integer from information_schema.columns
    where table_schema = 'public'
      and column_name like '%paise%'
      and data_type <> 'bigint'),
  0, 'every paise column is a bigint');

select is(
  (select count(*)::integer from information_schema.columns c
     join information_schema.tables t
       on t.table_schema = c.table_schema and t.table_name = c.table_name
    where c.table_schema = 'public'
      and t.table_type = 'BASE TABLE'
      and c.data_type in ('double precision', 'real', 'money')),
  0, 'no stored column uses a float or the money type — 0.1 + 0.2 is not 0.3, '
  'and a rounding error in a ledger is a rounding error nobody can explain');

-- ===========================================================================
-- Every public Edge Function is rate limited
-- ===========================================================================

select ok(
  exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'app' and p.proname = 'check_rate_limit'),
  'the rate limiter the Edge Functions call exists — the functions themselves '
  'are asserted in supabase/functions/_shared/rate_limit_test.ts');

select * from finish();
rollback;
