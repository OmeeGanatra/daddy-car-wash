-- The customer's way to read their own verification code.
--
-- `app.rotate_and_get_booking_code` has existed since 20260912120021, is
-- commented "The customer reads their own code", is granted to `authenticated`
-- and is exercised by `14_job_flow_test`. It has never had a caller outside
-- those tests, because PostgREST only exposes `public` and nobody wrote the
-- wrapper — so the customer app said "Share your start code to begin" and the
-- washer app said "the customer's app has a 6-digit code" and neither could
-- produce one. A washer could not start a job.
--
-- The wrapper adds nothing but reachability. Ownership is already checked
-- inside, and deliberately raises `insufficient_privilege` for a booking that
-- is not yours whether or not it exists, so the RPC cannot be used to probe
-- for booking ids.

create or replace function public.booking_verification_code(
  p_booking_id uuid,
  p_phase      text
)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if app.current_user_id() is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;
  return app.rotate_and_get_booking_code(p_booking_id, p_phase);
end;
$$;

revoke execute on function public.booking_verification_code(uuid, text)
  from public, anon;
grant execute on function public.booking_verification_code(uuid, text)
  to authenticated;

comment on function public.booking_verification_code(uuid, text) is
  'A freshly minted start or complete code for the caller''s own booking. Rotates on every call: the plaintext is never stored, so a code misheard on a doorstep is simply asked for again.';
