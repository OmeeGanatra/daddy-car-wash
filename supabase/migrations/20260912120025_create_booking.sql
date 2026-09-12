-- Booking creation.
--
-- Everything happens in one transaction: the price is recomputed from the
-- same function that quoted it, the slot is claimed, the coupon is redeemed,
-- the verification codes are issued and the status transition is recorded.
-- A client's own numbers are never trusted — nothing it sends but its choices
-- reaches the row.

create or replace function public.create_booking(
  p_service_id      uuid,
  p_vehicle_id      uuid,
  p_address_id      uuid,
  p_addon_ids       uuid[],
  p_slot_id         uuid,
  p_payment_mode    payment_mode,
  p_coupon_code     text default null,
  p_customer_notes  text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user          uuid := app.current_user_id();
  v_slot          record;
  v_start         timestamptz;
  v_end           timestamptz;
  v_quote         jsonb;
  v_booking_id    uuid;
  v_booking_code  text;
  v_lead_minutes  integer;
  v_cod_max       bigint;
  v_no_show_limit integer;
  v_no_shows      integer;
  v_addon         jsonb;
  v_supply        supplier_of_record := 'platform';
  v_treatment     gst_treatment := 'platform_supply';
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  -- ---- the slot ------------------------------------------------------------
  -- Locked, so two customers cannot both see the last place and both take it.
  select s.* into v_slot
    from public.slots s
   where s.id = p_slot_id
   for update;
  if not found then
    raise exception 'That time is no longer available'
      using errcode = 'no_data_found';
  end if;

  -- Slot times are IST wall clock. India has no daylight saving, so this
  -- conversion is unambiguous.
  v_start := (v_slot.slot_date + v_slot.start_time) at time zone 'Asia/Kolkata';
  v_end   := (v_slot.slot_date + v_slot.end_time)   at time zone 'Asia/Kolkata';

  if v_start <= now() then
    raise exception 'That time has already passed'
      using errcode = 'check_violation';
  end if;

  select (value #>> '{}')::integer into v_lead_minutes
    from public.app_config where key = 'booking_lead_time_minutes';
  if v_start < now() + make_interval(mins => coalesce(v_lead_minutes, 60)) then
    raise exception 'That time is too soon to book'
      using errcode = 'check_violation';
  end if;

  if v_slot.booked_count >= v_slot.capacity then
    raise exception 'That time is fully booked'
      using errcode = 'check_violation';
  end if;

  -- ---- the price -----------------------------------------------------------
  -- Recomputed here rather than accepted from the client. This is the same
  -- function that produced the quote, called inside this transaction.
  v_quote := app.quote_booking(
    v_user, p_service_id, p_vehicle_id, p_address_id,
    p_addon_ids, v_start, p_coupon_code
  );

  -- A coupon that was valid at quote time and is not now must not be applied
  -- silently, nor should it fail the booking. It is dropped and reported.
  if p_coupon_code is not null and (v_quote ->> 'coupon_error') is not null then
    v_quote := jsonb_set(v_quote, '{discount_paise}', '0');
  end if;

  -- ---- cash on completion --------------------------------------------------
  if p_payment_mode = 'cod' then
    select (value #>> '{}')::bigint into v_cod_max
      from public.app_config where key = 'cod_max_paise';
    if (v_quote ->> 'total_paise')::bigint > coalesce(v_cod_max, 200000) then
      raise exception 'Cash is not available above this amount'
        using errcode = 'check_violation';
    end if;

    select (value #>> '{}')::integer into v_no_show_limit
      from public.app_config where key = 'cod_block_after_no_shows';
    select count(*) into v_no_shows
      from public.bookings b
     where b.customer_id = v_user and b.status = 'no_show_customer';
    if v_no_shows >= coalesce(v_no_show_limit, 2) then
      raise exception 'Cash is not available on this account'
        using errcode = 'check_violation';
    end if;
  end if;

  -- ---- tax posture ---------------------------------------------------------
  -- Snapshotted now. Assignment happens later, so the washer's supply model is
  -- not yet known; the platform is the supplier of record until a partner
  -- washer accepts, and that transition rewrites these two columns once. See
  -- DECISIONS.md D010.

  -- ---- the booking ---------------------------------------------------------
  insert into public.bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id, slot_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, addons_price_paise, travel_fee_paise,
    surge_multiplier_bps, surge_uplift_paise, discount_paise, coupon_id,
    subtotal_paise, gst_rate_bps, gst_paise, round_off_paise, total_paise,
    sac_code, supplier_of_record, gst_treatment,
    payment_mode, payment_status, customer_notes
  ) values (
    v_user, p_vehicle_id, p_address_id,
    (v_quote ->> 'zone_id')::uuid, p_service_id, p_slot_id,
    v_start, v_end, 'draft',
    (v_quote ->> 'base_price_paise')::bigint,
    (v_quote ->> 'addons_price_paise')::bigint,
    (v_quote ->> 'travel_fee_paise')::bigint,
    (v_quote ->> 'surge_multiplier_bps')::integer,
    (v_quote ->> 'surge_uplift_paise')::bigint,
    (v_quote ->> 'discount_paise')::bigint,
    (v_quote ->> 'coupon_id')::uuid,
    (v_quote ->> 'subtotal_paise')::bigint,
    (v_quote ->> 'gst_rate_bps')::integer,
    (v_quote ->> 'gst_paise')::bigint,
    (v_quote ->> 'round_off_paise')::bigint,
    (v_quote ->> 'total_paise')::bigint,
    v_quote ->> 'sac_code', v_supply, v_treatment,
    p_payment_mode, 'pending', p_customer_notes
  )
  returning id, booking_code into v_booking_id, v_booking_code;

  -- ---- line items ----------------------------------------------------------
  for v_addon in select * from jsonb_array_elements(v_quote -> 'addons')
  loop
    insert into public.booking_addons (
      booking_id, addon_id, name_snapshot, price_paise
    ) values (
      v_booking_id,
      (v_addon ->> 'addon_id')::uuid,
      v_addon ->> 'label',
      (v_addon ->> 'amount_paise')::bigint
    );
  end loop;

  -- ---- checklist -----------------------------------------------------------
  insert into public.booking_checklist (
    booking_id, checklist_item_id, label_snapshot, is_mandatory
  )
  select v_booking_id, ci.id, ci.label, ci.is_mandatory
    from public.checklist_items ci
   where ci.service_id = p_service_id;

  -- ---- coupon --------------------------------------------------------------
  if (v_quote ->> 'coupon_id') is not null
     and (v_quote ->> 'discount_paise')::bigint > 0 then
    insert into public.coupon_redemptions (
      coupon_id, user_id, booking_id, discount_paise
    ) values (
      (v_quote ->> 'coupon_id')::uuid, v_user, v_booking_id,
      (v_quote ->> 'discount_paise')::bigint
    );
  end if;

  -- ---- claim the slot ------------------------------------------------------
  -- The CHECK on slots refuses an overbooking even if the earlier guard was
  -- somehow raced past.
  update public.slots
     set booked_count = booked_count + 1
   where id = p_slot_id;

  -- ---- verification codes --------------------------------------------------
  perform app.issue_booking_codes(v_booking_id);

  -- ---- move it out of draft ------------------------------------------------
  -- Through the trigger, so the transition is validated and recorded rather
  -- than the row simply appearing in its final state.
  update public.bookings
     set status = case p_payment_mode
                    when 'online' then 'pending_payment'::booking_status
                    else 'confirmed'::booking_status
                  end
   where id = v_booking_id;

  return jsonb_build_object(
    'booking_id', v_booking_id,
    'booking_code', v_booking_code,
    'status', case p_payment_mode when 'online' then 'pending_payment'
                                  else 'confirmed' end,
    'quote', v_quote
  );
end;
$$;

grant execute on function public.create_booking(
  uuid, uuid, uuid, uuid[], uuid, payment_mode, text, text
) to authenticated;

comment on function public.create_booking is
  'Creates a booking atomically: recomputes the price, claims the slot, redeems the coupon, issues verification codes and records the transition. The client supplies choices, never numbers.';
