-- Approving a job photograph before its bytes go anywhere.
--
-- On Supabase a washer's upload landed in Storage, which inserted a row into
-- storage.objects as the washer, and 20260912120032's policy on that table
-- decided: only the assigned washer, only into their own booking's folder,
-- only while the job is under way. Photographs now live in Cloud Storage and
-- the API gateway writes them there under its own service account, which no
-- policy constrains — so before it does, it asks this function, as the
-- washer.
--
-- SECURITY INVOKER on purpose. The insert runs as the caller, so the very
-- same policy decides exactly as it always has, and the rule lives in one
-- place. A refusal is the policy's own 42501; the gateway uploads nothing.
-- The row it leaves is the object's record, as Supabase's was.

create or replace function public.authorize_photo_upload(p_path text)
returns uuid
language sql
volatile
security invoker
set search_path = public, extensions, pg_temp
as $$
  insert into storage.objects (bucket_id, name, owner)
  values ('job-photos', p_path, app.current_user_id())
  returning id
$$;

revoke execute on function public.authorize_photo_upload(text) from public, anon;
grant execute on function public.authorize_photo_upload(text) to authenticated;

comment on function public.authorize_photo_upload(text) is
  'Records a job photograph about to be uploaded, as the caller, so the job_photos_write_assigned policy on storage.objects decides whether it may be. Called by the API gateway before it writes to Cloud Storage.';
