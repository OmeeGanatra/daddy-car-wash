-- Job photographs.
--
-- A private bucket, because these are pictures of someone's car outside their
-- home. Public URLs would make the whole evidence trail world-readable to
-- anyone who guessed a booking id, and booking ids appear in the path.
--
-- Access is by signed URL only. The policies below decide who may create one.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'job-photos', 'job-photos', false,
  -- 5 MB. The washer app downscales to 1600px before upload, so anything
  -- larger is either a bug or someone using the endpoint for something else.
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- Who may read a photograph
-- ---------------------------------------------------------------------------

-- The path is `bookings/<booking_id>/<phase>/<file>`, so the booking id is
-- the second segment. Extracting it here rather than storing it separately
-- keeps the object and its permission from ever disagreeing.
create or replace function app.storage_booking_id(p_name text)
returns uuid
language plpgsql
immutable
as $$
declare
  v_parts text[] := string_to_array(p_name, '/');
begin
  if array_length(v_parts, 1) < 2 or v_parts[1] <> 'bookings' then
    return null;
  end if;
  -- A malformed path is not an error worth raising: it simply matches no
  -- booking, and every policy below then denies it.
  begin
    return v_parts[2]::uuid;
  exception when invalid_text_representation then
    return null;
  end;
end;
$$;

create policy job_photos_read_own on storage.objects for select to authenticated
  using (
    bucket_id = 'job-photos'
    and (
      app.owns_booking(app.storage_booking_id(name))
      or app.is_assigned_washer(app.storage_booking_id(name))
      or app.is_admin()
    )
  );

-- ---------------------------------------------------------------------------
-- Who may write one
-- ---------------------------------------------------------------------------

-- Only the assigned washer, only into their own booking's folder, and only
-- while the job is actually happening. A washer who finished yesterday cannot
-- quietly add a photograph to last week's dispute.
create policy job_photos_write_assigned on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'job-photos'
    and app.is_assigned_washer(app.storage_booking_id(name))
    and exists (
      select 1 from public.bookings b
       where b.id = app.storage_booking_id(name)
         and b.status in ('washer_arrived', 'in_progress')
    )
  );

-- Deliberately no update or delete policy. Evidence is append-only: a washer
-- who could replace a "before" photo after a scratch was noticed could rewrite
-- the record the dispute turns on. Ops removes a photograph through the
-- service role, which leaves an audit row.

comment on function app.storage_booking_id(text) is
  'Second path segment of bookings/<id>/..., or null. Null denies every policy above, so a malformed path needs no special case.';
