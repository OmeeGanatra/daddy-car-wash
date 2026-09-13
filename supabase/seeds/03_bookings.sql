-- 120 bookings spread across every status, so every screen has real data
-- including the failure paths.
--
-- Each booking gets a unique (date, hour) pair, which keeps the washer
-- double-booking exclusion constraint satisfied by construction rather than
-- by luck.

do $$
declare
  statuses booking_status[] := array[
    'draft','pending_payment','confirmed','assigned','washer_en_route',
    'washer_arrived','in_progress','completed','closed',
    'cancelled_by_customer','cancelled_by_ops','no_show_customer',
    'no_show_washer','failed_payment','disputed'
  ];
  st            booking_status;
  i             integer;
  is_historic   boolean;
  past_n        integer := 0;
  future_n      integer := 0;
  grid_n        integer;
  day_offset    integer;
  hour_of_day   integer;

  v_customer    uuid;
  v_vehicle     record;
  v_address     record;
  v_zone        record;
  v_service     uuid;
  v_washer      uuid;
  v_start       timestamptz;

  v_base        bigint;
  v_addon_id    uuid;
  v_addon_name  text;
  v_addons      bigint;
  v_travel      bigint;
  v_surge_bps   integer;
  v_surge       bigint;
  v_discount    bigint;
  v_coupon      uuid;
  v_subtotal    bigint;
  v_gst         bigint;
  v_roundoff    bigint;
  v_total       bigint;
  v_booking     uuid;
  v_mode        payment_mode;
  v_paystatus   payment_status;
begin
  select id into v_coupon from coupons where code = 'DCW100';

  for i in 0..119 loop
    st := statuses[(i % 15) + 1];
    is_historic := st in ('completed','closed','cancelled_by_customer',
                          'cancelled_by_ops','no_show_customer',
                          'no_show_washer','failed_payment','disputed');

    -- Separate past and future grids, each guaranteeing a unique slot.
    if is_historic then
      grid_n := past_n; past_n := past_n + 1;
      day_offset := -12 + (grid_n / 10);
    else
      grid_n := future_n; future_n := future_n + 1;
      day_offset := (grid_n / 10);
    end if;
    hour_of_day := 8 + (grid_n % 10);
    v_start := date_trunc('day', now()) + make_interval(days => day_offset)
             + make_interval(hours => hour_of_day);

    v_customer := ('a0000000-0000-4000-8000-'
                   || lpad(((i % 20) + 1)::text, 12, '0'))::uuid;

    select v.id, v.vehicle_class into v_vehicle
      from vehicles v where v.user_id = v_customer order by v.created_at limit 1;

    select a.id, a.location into v_address
      from addresses a where a.user_id = v_customer order by a.created_at limit 1;

    -- Pick the zone containing the address; fall back to the first zone.
    select z.id, z.travel_fee_paise, z.surge_multiplier_bps into v_zone
      from zones z
     where st_contains(z.boundary::geometry, v_address.location::geometry)
     limit 1;
    if v_zone.id is null then
      select z.id, z.travel_fee_paise, z.surge_multiplier_bps into v_zone
        from zones z order by z.name limit 1;
    end if;

    -- A service this vehicle class actually has a price for, varying with the
    -- booking index.
    --
    -- Hashed rather than concatenated. `service_id::text || i::text` looks
    -- like it rotates and does not: every service id shares the prefix
    -- 30000000-0000-4000-8000-00000000000, so the sort is decided by the id
    -- and `i` only ever breaks ties within one service. All 120 bookings came
    -- out as Express Wash, which left five services and every price above
    -- Rs 399 unexercised by the seed.
    select sp.service_id, sp.base_price_paise into v_service, v_base
      from service_prices sp
     where sp.vehicle_class = v_vehicle.vehicle_class
     order by md5(sp.service_id::text || i::text) limit 1;
    continue when v_service is null;

    -- Every third booking carries an add-on.
    v_addons := 0; v_addon_id := null;
    if i % 3 = 0 then
      select a.id, a.name, a.price_paise into v_addon_id, v_addon_name, v_addons
        from addons a
       where v_vehicle.vehicle_class = any(a.applicable_vehicle_classes)
       order by (a.id::text || i::text) limit 1;
      v_addons := coalesce(v_addons, 0);
    end if;

    v_travel    := v_zone.travel_fee_paise;
    v_surge_bps := v_zone.surge_multiplier_bps;
    -- Surge applies to base + addons + travel, per D028.
    v_surge     := app.surge_uplift(v_base + v_addons + v_travel, v_surge_bps);

    -- Every fifth booking used a flat Rs 100 coupon, where the minimum allows.
    v_discount := 0;
    if i % 5 = 0 and (v_base + v_addons) >= 49900 then
      v_discount := 10000;
    end if;

    v_subtotal := v_base + v_addons + v_travel + v_surge - v_discount;
    v_gst      := app.scale_bps(v_subtotal, 1800);
    v_roundoff := app.round_up_adjustment(v_subtotal + v_gst);
    v_total    := v_subtotal + v_gst + v_roundoff;

    v_washer := case
      when st in ('draft','pending_payment','confirmed','failed_payment')
      then null
      else ('b0000000-0000-4000-8000-'
            || lpad(((i % 10) + 1)::text, 12, '0'))::uuid
    end;

    v_mode := case when i % 4 = 0 then 'cod' else 'online' end::payment_mode;
    v_paystatus := case
      when st in ('draft','pending_payment') then 'pending'
      when st = 'failed_payment' then 'failed'
      when st in ('cancelled_by_customer','cancelled_by_ops') then 'refunded'
      when v_mode = 'cod' and st not in ('completed','closed') then 'pending'
      else 'paid'
    end::payment_status;

    insert into bookings (
      customer_id, vehicle_id, address_id, zone_id, service_id,
      scheduled_start, scheduled_end, status, washer_id,
      assigned_at,
      base_price_paise, addons_price_paise, travel_fee_paise,
      surge_multiplier_bps, surge_uplift_paise, discount_paise, coupon_id,
      subtotal_paise, gst_paise, round_off_paise, total_paise,
      payment_mode, payment_status,
      supplier_of_record, gst_treatment,
      rating, rated_at, rating_comment
    ) values (
      v_customer, v_vehicle.id, v_address.id, v_zone.id, v_service,
      v_start, v_start + interval '1 hour', st, v_washer,
      case when v_washer is not null then v_start - interval '1 hour' end,
      v_base, v_addons, v_travel,
      v_surge_bps, v_surge, v_discount,
      case when v_discount > 0 then v_coupon end,
      v_subtotal, v_gst, v_roundoff, v_total,
      v_mode, v_paystatus,
      'platform', 'platform_supply',
      case when st in ('completed','closed') then 3 + (i % 3) end,
      case when st in ('completed','closed') then v_start + interval '2 hours' end,
      case when st in ('completed','closed')
           then (array['Spotless, thank you.','On time and thorough.',
                       'Good job, will book again.'])[(i % 3) + 1] end
    )
    returning id into v_booking;

    if v_addon_id is not null then
      insert into booking_addons (booking_id, addon_id, name_snapshot, price_paise)
      values (v_booking, v_addon_id, v_addon_name, v_addons);
    end if;
  end loop;
end $$;

-- Backfill the checklist for every booking that reached the wash itself.
insert into booking_checklist (booking_id, checklist_item_id, label_snapshot,
                              is_mandatory, is_done, done_at)
select b.id, ci.id, ci.label, ci.is_mandatory,
       b.status in ('completed','closed'),
       case when b.status in ('completed','closed')
            then b.scheduled_end end
  from bookings b
  join checklist_items ci on ci.service_id = b.service_id
 where b.status in ('in_progress','completed','closed','disputed');
