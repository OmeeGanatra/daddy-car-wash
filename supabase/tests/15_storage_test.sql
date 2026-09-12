-- Job photograph storage.
--
-- These are pictures of someone's car outside their home, and the booking id
-- is in the path. What is tested here is that the bucket is private, that a
-- malformed path denies rather than throws, and that evidence is append-only.

begin;
select plan(13);

-- ===========================================================================
-- The bucket
-- ===========================================================================

select is(
  (select public from storage.buckets where id = 'job-photos'),
  false,
  'the bucket is private — a public one would make every job photo readable '
  'to anyone who guessed a booking id, and the id is in the path');

select is(
  (select file_size_limit from storage.buckets where id = 'job-photos'),
  5242880::bigint, 'with a size limit');

select ok(
  (select allowed_mime_types from storage.buckets where id = 'job-photos')
    @> array['image/jpeg'],
  'that accepts photographs');

select ok(
  not (
    (select allowed_mime_types from storage.buckets where id = 'job-photos')
      @> array['application/pdf']
  ), 'and not arbitrary uploads');

-- ===========================================================================
-- Path parsing
-- ===========================================================================

select is(
  app.storage_booking_id(
    'bookings/11111111-1111-4111-8111-111111111111/before/front.jpg'),
  '11111111-1111-4111-8111-111111111111'::uuid,
  'the booking id is the second path segment');

select is(app.storage_booking_id('bookings/not-a-uuid/before/x.jpg'), null,
  'a path whose second segment is not a uuid yields null rather than raising '
  '— a malformed name must deny, not error');

select is(app.storage_booking_id('avatars/x.jpg'), null,
  'a path outside bookings/ yields null');

select is(app.storage_booking_id('bookings'), null,
  'and so does a truncated one');

select is(app.storage_booking_id(''), null, 'and an empty name');

-- ===========================================================================
-- Policies
-- ===========================================================================

select ok(
  exists (
    select 1 from pg_policies
     where schemaname = 'storage' and tablename = 'objects'
       and policyname = 'job_photos_read_own' and cmd = 'SELECT'
  ), 'reading is governed by a policy');

select ok(
  exists (
    select 1 from pg_policies
     where schemaname = 'storage' and tablename = 'objects'
       and policyname = 'job_photos_write_assigned' and cmd = 'INSERT'
  ), 'and so is writing');

-- Evidence is append-only. A washer who could replace a "before" photo after
-- a scratch was noticed could rewrite the record the dispute turns on.
select is(
  (select count(*)::integer from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname like 'job_photos%' and cmd = 'UPDATE'),
  0, 'no policy lets a photograph be replaced');

select is(
  (select count(*)::integer from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname like 'job_photos%' and cmd = 'DELETE'),
  0, 'and none lets one be deleted');

select * from finish();
rollback;
