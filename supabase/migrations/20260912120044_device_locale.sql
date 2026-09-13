-- Which language to push in.
--
-- Stored on the device rather than the profile. Language is a property of the
-- handset the notification lands on: a household where one phone is set to
-- Hindi and another to English should get each in its own language, and a
-- washer handed a company phone should not have their account's choice
-- follow them onto it.

alter table device_tokens
  add column locale text not null default 'en';

comment on column device_tokens.locale is
  'Language code the app was running in when this device registered. Re-sent on every registration, so changing the language in the app changes the language of the next push.';

alter table device_tokens
  add constraint device_tokens_locale_known check (locale in ('en', 'hi'));

-- Replaces 20260912120035's version to carry the language.
create or replace function public.register_device_token(
  p_token    text,
  p_platform text,
  p_app      text,
  p_locale   text default 'en'
)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := app.current_user_id();
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  insert into public.device_tokens (user_id, token, platform, app, locale)
  values (
    v_user, p_token, p_platform, p_app,
    -- An unknown language is not an error worth refusing a registration over.
    -- English is the fallback everywhere else too.
    case when p_locale in ('en', 'hi') then p_locale else 'en' end
  )
  on conflict (token) do update
    set user_id      = excluded.user_id,
        platform     = excluded.platform,
        app          = excluded.app,
        locale       = excluded.locale,
        is_valid     = true,
        last_seen_at = now(),
        updated_at   = now();
end;
$$;

grant execute on function
  public.register_device_token(text, text, text, text) to authenticated;

-- The three-argument version is gone; leaving it would let an app that was
-- never updated keep registering without a language and look like it worked.
drop function if exists public.register_device_token(text, text, text);
