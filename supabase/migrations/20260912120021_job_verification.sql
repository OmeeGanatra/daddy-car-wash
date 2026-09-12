-- Job verification codes, and the washer's redacted view of a job.

-- ---------------------------------------------------------------------------
-- Issuing
-- ---------------------------------------------------------------------------

create or replace function app.issue_booking_codes(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  start_code text := lpad((floor(random() * 1000000))::int::text, 6, '0');
  done_code  text := lpad((floor(random() * 1000000))::int::text, 6, '0');
begin
  insert into private.booking_secrets (
    booking_id, start_code_hash, complete_code_hash
  ) values (
    p_booking_id,
    crypt(start_code, gen_salt('bf', 8)),
    crypt(done_code,  gen_salt('bf', 8))
  )
  on conflict (booking_id) do nothing;
end;
$$;

-- The customer reads their own code. Regenerated per call from nothing — the
-- plaintext is never stored, so this returns a freshly issued code and
-- rewrites the hash, which also means a code read aloud and misheard can
-- simply be re-read.
create or replace function app.rotate_and_get_booking_code(
  p_booking_id uuid,
  p_phase text
)
returns text
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  code text;
begin
  if p_phase not in ('start', 'complete') then
    raise exception 'phase must be start or complete';
  end if;

  -- Only the customer who owns the booking may ever see a code.
  if not exists (
    select 1 from public.bookings
     where id = p_booking_id and customer_id = app.current_user_id()
  ) then
    raise exception 'Not found' using errcode = 'insufficient_privilege';
  end if;

  code := lpad((floor(random() * 1000000))::int::text, 6, '0');

  insert into private.booking_secrets (booking_id, start_code_hash, complete_code_hash)
       values (p_booking_id, '', '')
  on conflict (booking_id) do nothing;

  if p_phase = 'start' then
    update private.booking_secrets
       set start_code_hash = crypt(code, gen_salt('bf', 8)),
           start_attempts = 0, locked_until = null, updated_at = now()
     where booking_id = p_booking_id;
  else
    update private.booking_secrets
       set complete_code_hash = crypt(code, gen_salt('bf', 8)),
           complete_attempts = 0, locked_until = null, updated_at = now()
     where booking_id = p_booking_id;
  end if;

  return code;
end;
$$;

-- ---------------------------------------------------------------------------
-- Verification
-- ---------------------------------------------------------------------------

-- The washer submits what the customer read aloud. Rate limited, and the
-- washer never sees the expected value — which is the entire point of keeping
-- the hashes in `private` rather than on `bookings`. See DECISIONS.md D012.
create or replace function app.verify_booking_code(
  p_booking_id uuid,
  p_code text,
  p_phase text
)
returns boolean
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  secret record;
  expected text;
  attempts integer;
  ok boolean;
begin
  if p_phase not in ('start', 'complete') then
    raise exception 'phase must be start or complete';
  end if;

  if not app.is_assigned_washer(p_booking_id) then
    raise exception 'Not found' using errcode = 'insufficient_privilege';
  end if;

  select * into secret from private.booking_secrets
   where booking_id = p_booking_id for update;

  if not found then
    return false;
  end if;

  if secret.locked_until is not null and secret.locked_until > now() then
    raise exception 'Too many attempts. Try again after %', secret.locked_until
      using errcode = 'too_many_connections';
  end if;

  if p_phase = 'start' then
    expected := secret.start_code_hash;
    attempts := secret.start_attempts;
  else
    expected := secret.complete_code_hash;
    attempts := secret.complete_attempts;
  end if;

  ok := expected <> '' and expected = crypt(p_code, expected);

  if ok then
    update private.booking_secrets
       set start_attempts    = case when p_phase = 'start' then 0 else start_attempts end,
           complete_attempts = case when p_phase = 'complete' then 0 else complete_attempts end,
           locked_until = null,
           updated_at = now()
     where booking_id = p_booking_id;
  else
    attempts := attempts + 1;
    update private.booking_secrets
       set start_attempts    = case when p_phase = 'start' then attempts else start_attempts end,
           complete_attempts = case when p_phase = 'complete' then attempts else complete_attempts end,
           -- Five wrong codes buys a fifteen minute cooldown.
           locked_until = case when attempts >= 5 then now() + interval '15 minutes' end,
           updated_at = now()
     where booking_id = p_booking_id;
  end if;

  return ok;
end;
$$;

grant execute on function app.rotate_and_get_booking_code(uuid, text) to authenticated;
grant execute on function app.verify_booking_code(uuid, text, text)   to authenticated;
revoke execute on function app.issue_booking_codes(uuid) from anon, authenticated;

-- ---------------------------------------------------------------------------
-- The washer's view of a job
-- ---------------------------------------------------------------------------

-- The washer app never selects from `addresses`. "Redact the address until
-- assigned" is not expressible as an RLS policy, because RLS filters rows and
-- not columns — so the redaction is a projection instead. See D013.
-- security_invoker = false deliberately. The view runs as its owner and so
-- bypasses RLS on addresses and vehicles — which is the point: those tables
-- are owner-only, so an invoker-rights view would return nothing to a washer
-- at all. The view's own WHERE clause is the access boundary, and the CASE
-- expressions are the column boundary. Both are tested in
-- supabase/tests/03_rls_isolation_test.sql.
create view washer_job_v
with (security_invoker = false)
as
select
  b.id                as booking_id,
  b.booking_code,
  b.status,
  b.scheduled_start,
  b.scheduled_end,
  b.payment_mode,
  b.total_paise,
  b.customer_notes,
  s.name              as service_name,
  s.duration_minutes,
  v.make, v.model, v.color, v.vehicle_class,

  -- Full detail only once the washer is committed to this job. Before that a
  -- washer deciding on an offer sees the neighbourhood, not the doorstep.
  case when app.washer_may_see_full_address(b.id) then a.line1 end as line1,
  case when app.washer_may_see_full_address(b.id) then a.line2 end as line2,
  case when app.washer_may_see_full_address(b.id) then a.parking_notes end
    as parking_notes,
  case when app.washer_may_see_full_address(b.id) then a.gate_access_notes end
    as gate_access_notes,
  case when app.washer_may_see_full_address(b.id) then v.registration_no end
    as registration_no,
  case when app.washer_may_see_full_address(b.id) then a.location end
    as location,

  -- Always visible: enough to judge distance and decide on an offer.
  a.landmark,
  a.pincode,
  a.city
from bookings b
join services  s on s.id = b.service_id
join vehicles  v on v.id = b.vehicle_id
join addresses a on a.id = b.address_id
where b.washer_id = app.current_user_id()
   or app.has_live_offer(b.id);

grant select on washer_job_v to authenticated;

comment on view washer_job_v is
  'The only path by which a washer sees address or registration detail. Redaction is a projection because RLS cannot filter columns (D013).';
