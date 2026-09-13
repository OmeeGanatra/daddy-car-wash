-- An address or a vehicle cannot be removed while a live booking needs it.
--
-- `authenticated` holds UPDATE on both tables, so the rule cannot live in a
-- function the client is asked to call — it would take one PostgREST request
-- to set `deleted_at` directly and go around it. A BEFORE UPDATE trigger
-- guards every path there is.
--
-- Removal is a soft delete, so nothing referential actually breaks: the row
-- stays and the booking still resolves it. What breaks is the person. Letting
-- somebody delete the address a washer is driving to, and then asking that
-- washer to deliver to it, is the kind of thing that reads as a bug from every
-- side at once.
--
-- Terminal bookings are no obstacle. History keeps pointing at the row it
-- always did; a customer who has moved house should not be made to keep last
-- year's flat on their list forever.

create or replace function app.refuse_delete_while_in_use()
returns trigger
language plpgsql
as $$
declare
  v_column text := tg_argv[0];
  v_count  integer;
begin
  -- Only a removal. Renaming an address, or restoring one, is not our concern.
  if new.deleted_at is null or old.deleted_at is not null then
    return new;
  end if;

  execute format(
    'select count(*) from public.bookings b
      where b.%I = $1
        and b.status not in (
          ''completed'',''closed'',''cancelled_by_customer'',
          ''cancelled_by_ops'',''no_show_customer'',''no_show_washer'',
          ''failed_payment'',''draft''
        )', v_column)
    into v_count
    using old.id;

  if v_count > 0 then
    -- 55006 is object_in_use. Distinct from every other refusal because it is
    -- the one the customer can fix themselves, by waiting or by cancelling.
    raise exception 'in use by % live booking(s)', v_count
      using errcode = '55006';
  end if;

  return new;
end;
$$;

create trigger addresses_refuse_delete_while_in_use
  before update on public.addresses
  for each row execute function app.refuse_delete_while_in_use('address_id');

create trigger vehicles_refuse_delete_while_in_use
  before update on public.vehicles
  for each row execute function app.refuse_delete_while_in_use('vehicle_id');

comment on function app.refuse_delete_while_in_use is
  'Refuses a soft delete while a non-terminal booking references the row. A '
  'trigger rather than a function the client calls, because authenticated '
  'holds UPDATE on these tables and would otherwise go straight around it.';
