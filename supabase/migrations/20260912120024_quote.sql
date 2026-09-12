-- The pricing engine.
--
-- Lives in Postgres rather than only in an Edge Function for one reason:
-- create_booking calls the same function inside the transaction that inserts
-- the booking, so the price cannot drift between quoting and creating. An
-- Edge Function that computed its own total would be a second implementation,
-- and the spec is explicit that there is exactly one.
--
-- Order of operations is fixed and matches dcw_core's Paise arithmetic:
--   base     = service_prices[service, vehicle_class]
--   addons   = sum of addon prices
--   travel   = zone.travel_fee_paise
--   surge    = uplift on (base + addons + travel)          -- D028
--   discount = coupon on (base + addons + travel + surge), capped
--   subtotal = base + addons + travel + surge - discount
--   gst      = round_half_up(subtotal * rate)
--   roundoff = paise needed to reach the next whole rupee  -- D007
--   total    = subtotal + gst + roundoff

create type quote_line as (
  kind        text,
  label       text,
  amount_paise bigint
);

create or replace function app.quote_booking(
  p_user_id        uuid,
  p_service_id     uuid,
  p_vehicle_id     uuid,
  p_address_id     uuid,
  p_addon_ids      uuid[],
  p_scheduled_start timestamptz,
  p_coupon_code    text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_vehicle       record;
  v_address       record;
  v_service       record;
  v_zone          record;
  v_base          bigint;
  v_addons        bigint := 0;
  v_addon_lines   jsonb := '[]'::jsonb;
  v_travel        bigint;
  v_surge_bps     integer;
  v_surge         bigint;
  v_discount      bigint := 0;
  v_coupon        record;
  -- Held separately because PL/pgSQL raises "record is not assigned yet" when
  -- an unassigned record's field is referenced from a SQL expression, even
  -- inside a CASE that would never reach it.
  v_coupon_id     uuid;
  v_coupon_error  text;
  v_discountable  bigint;
  v_subtotal      bigint;
  v_gst_rate_bps  integer;
  v_gst           bigint;
  v_roundoff      bigint;
  v_total         bigint;
  v_addon         record;
begin
  -- ---- inputs must belong to the caller -----------------------------------
  select v.id, v.vehicle_class, v.make, v.model
    into v_vehicle
    from public.vehicles v
   where v.id = p_vehicle_id and v.user_id = p_user_id and v.deleted_at is null;
  if not found then
    raise exception 'Vehicle not found' using errcode = 'no_data_found';
  end if;

  select a.id, a.location
    into v_address
    from public.addresses a
   where a.id = p_address_id and a.user_id = p_user_id and a.deleted_at is null;
  if not found then
    raise exception 'Address not found' using errcode = 'no_data_found';
  end if;

  select s.id, s.name, s.duration_minutes, s.sac_code
    into v_service
    from public.services s
   where s.id = p_service_id and s.is_active;
  if not found then
    raise exception 'Service not available' using errcode = 'no_data_found';
  end if;

  -- ---- serviceability ------------------------------------------------------
  select z.id, z.name, z.travel_fee_paise, z.surge_multiplier_bps
    into v_zone
    from public.zones z
   where z.is_serviceable
     and st_contains(z.boundary::geometry, v_address.location::geometry)
   order by st_area(z.boundary::geometry) asc
   limit 1;
  if not found then
    raise exception 'We do not operate at this address yet'
      using errcode = 'no_data_found';
  end if;

  -- ---- base ----------------------------------------------------------------
  select sp.base_price_paise into v_base
    from public.service_prices sp
   where sp.service_id = p_service_id
     and sp.vehicle_class = v_vehicle.vehicle_class;
  if v_base is null then
    raise exception 'This service is not offered for a %',
      v_vehicle.vehicle_class using errcode = 'no_data_found';
  end if;

  -- ---- add-ons -------------------------------------------------------------
  for v_addon in
    select a.id, a.name, a.price_paise
      from public.addons a
     where a.id = any(coalesce(p_addon_ids, '{}'))
       and a.is_active
       -- An add-on offered for the wrong vehicle class is a client bug, and
       -- silently charging for it would be worse than omitting it.
       and v_vehicle.vehicle_class = any(a.applicable_vehicle_classes)
     order by a.price_paise
  loop
    v_addons := v_addons + v_addon.price_paise;
    v_addon_lines := v_addon_lines || jsonb_build_object(
      'addon_id', v_addon.id,
      'label', v_addon.name,
      'amount_paise', v_addon.price_paise
    );
  end loop;

  v_travel    := v_zone.travel_fee_paise;
  v_surge_bps := v_zone.surge_multiplier_bps;
  v_surge     := app.surge_uplift(v_base + v_addons + v_travel, v_surge_bps);

  -- ---- coupon --------------------------------------------------------------
  v_discountable := v_base + v_addons + v_travel + v_surge;

  if p_coupon_code is not null and length(trim(p_coupon_code)) > 0 then
    select c.* into v_coupon
      from public.coupons c
     where upper(c.code) = upper(trim(p_coupon_code));

    if not found then
      v_coupon_error := 'That code is not valid.';
    elsif not v_coupon.is_active then
      v_coupon_error := 'That code is no longer active.';
    elsif now() < v_coupon.valid_from then
      v_coupon_error := 'That code is not active yet.';
    elsif now() > v_coupon.valid_to then
      v_coupon_error := 'That code has expired.';
    elsif v_discountable < v_coupon.min_order_paise then
      v_coupon_error := format(
        'Spend at least %s to use this code.',
        to_char(v_coupon.min_order_paise / 100.0, 'FM999,999,990')
      );
    elsif v_coupon.applicable_service_ids is not null
          and not (p_service_id = any(v_coupon.applicable_service_ids)) then
      v_coupon_error := 'That code does not apply to this service.';
    elsif v_coupon.first_order_only and exists (
      select 1 from public.bookings b
       where b.customer_id = p_user_id
         and b.status not in ('draft', 'failed_payment',
                              'cancelled_by_customer')
    ) then
      v_coupon_error := 'That code is for first orders only.';
    elsif v_coupon.usage_limit_total is not null and (
      select count(*) from public.coupon_redemptions r
       where r.coupon_id = v_coupon.id and r.voided_at is null
    ) >= v_coupon.usage_limit_total then
      v_coupon_error := 'That code has been fully claimed.';
    elsif (
      select count(*) from public.coupon_redemptions r
       where r.coupon_id = v_coupon.id
         and r.user_id = p_user_id
         and r.voided_at is null
    ) >= v_coupon.usage_limit_per_user then
      v_coupon_error := 'You have already used that code.';
    else
      v_coupon_id := v_coupon.id;
      v_discount := case v_coupon.type
        when 'flat' then least(v_coupon.discount_paise, v_discountable)
        when 'percent' then least(
          app.scale_bps(v_discountable, v_coupon.discount_bps),
          coalesce(v_coupon.max_discount_paise, v_discountable),
          v_discountable
        )
      end;
    end if;
  end if;

  -- ---- totals --------------------------------------------------------------
  v_subtotal := v_base + v_addons + v_travel + v_surge - v_discount;

  select (value #>> '{}')::integer into v_gst_rate_bps
    from public.app_config where key = 'gst_rate_bps';
  v_gst_rate_bps := coalesce(v_gst_rate_bps, 1800);

  v_gst      := app.scale_bps(v_subtotal, v_gst_rate_bps);
  v_roundoff := app.round_up_adjustment(v_subtotal + v_gst);
  v_total    := v_subtotal + v_gst + v_roundoff;

  return jsonb_build_object(
    'service_id', p_service_id,
    'service_name', v_service.name,
    'duration_minutes', v_service.duration_minutes,
    'sac_code', v_service.sac_code,
    'vehicle_id', p_vehicle_id,
    'vehicle_class', v_vehicle.vehicle_class,
    'vehicle_label', v_vehicle.make || ' ' || v_vehicle.model,
    'address_id', p_address_id,
    'zone_id', v_zone.id,
    'zone_name', v_zone.name,
    'scheduled_start', p_scheduled_start,
    'base_price_paise', v_base,
    'addons', v_addon_lines,
    'addons_price_paise', v_addons,
    'travel_fee_paise', v_travel,
    'surge_multiplier_bps', v_surge_bps,
    'surge_uplift_paise', v_surge,
    'coupon_code', case when v_discount > 0 then upper(trim(p_coupon_code)) end,
    'coupon_id', case when v_discount > 0 then v_coupon_id end,
    'coupon_error', v_coupon_error,
    'discount_paise', v_discount,
    'subtotal_paise', v_subtotal,
    'gst_rate_bps', v_gst_rate_bps,
    'gst_paise', v_gst,
    'round_off_paise', v_roundoff,
    'total_paise', v_total
  );
end;
$$;

grant execute on function app.quote_booking(
  uuid, uuid, uuid, uuid, uuid[], timestamptz, text
) to authenticated;

comment on function app.quote_booking is
  'The single pricing implementation. create_booking calls it inside the insert transaction so a quote cannot drift into a different total.';

-- A thin wrapper so the client can quote without passing its own user id,
-- which it must never be trusted to supply.
create or replace function public.quote_booking(
  p_service_id      uuid,
  p_vehicle_id      uuid,
  p_address_id      uuid,
  p_addon_ids       uuid[],
  p_scheduled_start timestamptz,
  p_coupon_code     text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user uuid := app.current_user_id();
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;
  return app.quote_booking(
    v_user, p_service_id, p_vehicle_id, p_address_id,
    p_addon_ids, p_scheduled_start, p_coupon_code
  );
end;
$$;

grant execute on function public.quote_booking(
  uuid, uuid, uuid, uuid[], timestamptz, text
) to authenticated;
