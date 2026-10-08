-- Deleting your own account, from inside the app.
--
-- The App Store requires it of any app where people create an account
-- (guideline 5.1.1(v)), and so does the DPDP Act. The schema has carried the
-- soft delete since the first migration — profiles.deleted_at, the 'deleted'
-- status, a phone index that releases the number — but nothing ever set it.
--
-- What goes: the person's name, email and photo; their push tokens and
-- notification preferences; their saved cars and addresses, outright where no
-- booking ever used them. A washer stops being offered jobs. What stays: the
-- bookings, payments and invoices themselves, which GST law requires us to
-- keep, and the phone number on the deleted profile that ties them together.
-- The Firebase sign-in itself is deleted by the API, which holds the only
-- credential that can (D155).
--
-- Upcoming bookings are cancelled through cancel_booking, so the slot is
-- released and any refund opens exactly as if the customer had cancelled them
-- one by one. A wash already under way is not abandoned: a washer may be at
-- the door, and the account can be deleted once it is done.

create or replace function public.delete_my_account()
returns void
language plpgsql
volatile
security definer
set search_path = public, pg_temp
as $$
declare
  v_me      uuid := app.current_user_id();
  v_booking uuid;
begin
  if v_me is null then
    raise exception 'Not signed in' using errcode = '28000';
  end if;

  if exists (
    select 1 from public.bookings b
     where (b.customer_id = v_me or b.washer_id = v_me)
       and b.status in ('assigned', 'washer_en_route', 'washer_arrived', 'in_progress')
  ) then
    raise exception 'A wash is under way. You can delete your account once it is finished or cancelled.'
      using errcode = 'P0001';
  end if;

  for v_booking in
    select b.id from public.bookings b
     where b.customer_id = v_me
       and b.status in ('draft', 'pending_payment', 'confirmed')
  loop
    perform public.cancel_booking(v_booking, 'Account deleted');
  end loop;

  -- A washer stops being dispatched to before anything else changes, so no
  -- offer can land on an account halfway through being deleted.
  update public.washer_profiles set status = 'blocked' where user_id = v_me;
  delete from public.washer_zones where washer_id = v_me;
  delete from public.washer_availability where washer_id = v_me;

  delete from public.device_tokens where user_id = v_me;
  delete from public.notification_preferences where user_id = v_me;

  delete from public.addresses a
   where a.user_id = v_me
     and not exists (select 1 from public.bookings b where b.address_id = a.id);
  update public.addresses set deleted_at = now()
   where user_id = v_me and deleted_at is null;
  delete from public.vehicles v
   where v.user_id = v_me
     and not exists (select 1 from public.bookings b where b.vehicle_id = v.id);
  update public.vehicles set deleted_at = now()
   where user_id = v_me and deleted_at is null;

  update public.profiles
     set status = 'deleted',
         deleted_at = now(),
         full_name = null,
         email = null,
         avatar_url = null
   where id = v_me;

  insert into public.audit_log (actor_id, action, entity_type, entity_id)
  values (v_me, 'account.deleted', 'profile', v_me);
end;
$$;

comment on function public.delete_my_account() is
  'Deletes the caller''s account: cancels upcoming bookings, removes personal details, devices, cars and addresses, keeps what tax law requires. Refused while a wash is under way.';

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
