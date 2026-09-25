-- Sign-up: how a person gets a profile.
--
-- Both apps have always created the profile with a direct insert, and that
-- insert has never been allowed: `authenticated` holds no INSERT on profiles
-- and no policy would admit one if it did. Nobody noticed because every local
-- run signs in as a seeded profile, so a first sign-in was never exercised —
-- the first real phone number against the hosted database would have been
-- told "could not save" on the very first screen after the OTP.
--
-- Granting the insert would have been the wrong fix. The client would then
-- name its own phone number and its own role, and `role` is the one column
-- the schema says no client may write. This takes the subject and the phone
-- number from the verified token instead, and accepts only the two roles a
-- person may choose for themselves. An admin is made by an admin.
--
-- A washer who signs up here gets a profile and nothing more. The
-- washer_profiles row is what lets them work, and that is still created by
-- ops after the checks; until then the washer app says "speak to your area
-- manager", which is the state it has always had for exactly this.

create or replace function public.create_my_profile(
  p_full_name text,
  p_role      user_role,
  p_email     text default null
)
returns profiles
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_subject text := auth.jwt() ->> 'sub';
  v_phone   text := auth.jwt() ->> 'phone_number';
  v_name    text := nullif(btrim(p_full_name), '');
  v_profile profiles;
begin
  if v_subject is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  if p_role is null or p_role not in ('customer', 'washer') then
    raise exception 'A % profile cannot be created by its own holder', p_role
      using errcode = 'insufficient_privilege';
  end if;

  -- Both apps sign in by phone OTP, so their tokens always carry the number
  -- Firebase verified. One without it came from some other sign-in method,
  -- and profiles.phone is not optional.
  if v_phone is null then
    raise exception 'This sign-in carries no verified phone number'
      using errcode = 'insufficient_privilege';
  end if;

  if v_name is null then
    raise exception 'A name is required' using errcode = 'not_null_violation';
  end if;

  -- A second tap, or a retry after a timeout that did in fact land: hand back
  -- what exists instead of failing. Its role stands, whatever was asked for
  -- this time — one number, one role (D006).
  select * into v_profile
    from profiles
   where firebase_uid = v_subject
     and deleted_at is null;
  if found then
    return v_profile;
  end if;

  insert into profiles (firebase_uid, phone, full_name, email, role)
  values (v_subject, v_phone, v_name, nullif(btrim(p_email), ''), p_role)
  returning * into v_profile;

  return v_profile;
end;
$$;

revoke execute on function public.create_my_profile(text, user_role, text)
  from public, anon;
grant execute on function public.create_my_profile(text, user_role, text)
  to authenticated;

comment on function public.create_my_profile(text, user_role, text) is
  'Creates the caller''s profile from their verified token: the Firebase subject and phone number come from the JWT, never from the request. Customer or washer only. Returns the existing profile if there already is one.';
