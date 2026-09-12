-- Cancellation and refunds.
--
-- The tiers mirror CancellationPolicy in dcw_core exactly, and the pgTAP suite
-- asserts the two agree. The client shows the figure before the customer
-- confirms; this computes the one that is actually acted on.

create or replace function app.cancellation_terms()
returns jsonb
language sql
stable
as $$
  select jsonb_object_agg(key, value)
    from public.app_config
   where key in (
     'cancellation_free_hours',
     'cancellation_refund_inside_window_bps',
     'cancellation_refund_en_route_bps',
     'cancellation_refund_arrived_bps',
     'ops_cancellation_wallet_credit_paise'
   )
$$;

-- Works out what cancelling a booking would refund, without doing it.
create or replace function public.quote_cancellation(p_booking_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user     uuid := app.current_user_id();
  v_booking  record;
  v_terms    jsonb := app.cancellation_terms();
  v_bps      integer;
  v_reason   text;
  v_refund   bigint;
  v_free_gap interval;
begin
  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id
     and (b.customer_id = v_user or app.is_admin());
  if not found then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  if v_booking.status in ('completed','closed','cancelled_by_customer',
                          'cancelled_by_ops','no_show_customer',
                          'no_show_washer') then
    raise exception 'This booking can no longer be cancelled'
      using errcode = 'check_violation';
  end if;

  v_free_gap := make_interval(
    hours => coalesce((v_terms -> 'cancellation_free_hours' #>> '{}')::int, 2)
  );

  -- Progress beats the clock: a washer already at the door is a cost we have
  -- incurred whatever the slot time says.
  if v_booking.status in ('washer_arrived', 'in_progress') then
    v_bps := coalesce(
      (v_terms -> 'cancellation_refund_arrived_bps' #>> '{}')::int, 0);
    v_reason := 'Your washer has already arrived, so this booking is not refundable.';
  elsif v_booking.status = 'washer_en_route' then
    v_bps := coalesce(
      (v_terms -> 'cancellation_refund_en_route_bps' #>> '{}')::int, 5000);
    v_reason := 'Your washer is already on the way, so half the amount is refunded.';
  elsif v_booking.scheduled_start - now() >= v_free_gap then
    v_bps := 10000;
    v_reason := 'Free cancellation — you are refunded in full.';
  else
    v_bps := coalesce(
      (v_terms -> 'cancellation_refund_inside_window_bps' #>> '{}')::int, 7500);
    v_reason := 'This is inside the free cancellation window, so a portion is retained.';
  end if;

  v_refund := app.scale_bps(v_booking.total_paise, v_bps);

  return jsonb_build_object(
    'booking_id', v_booking.id,
    'total_paise', v_booking.total_paise,
    'refund_bps', v_bps,
    'refund_paise', v_refund,
    -- Derived, never computed separately: a fee and a refund each rounded on
    -- their own do not add back up to the total.
    'fee_paise', v_booking.total_paise - v_refund,
    'wallet_credit_paise', 0,
    'reason', v_reason
  );
end;
$$;

grant execute on function public.quote_cancellation(uuid) to authenticated;

-- ---------------------------------------------------------------------------

-- Cancels a booking and records the refund that is owed.
-- 
-- The refunds row is written in `pending` BEFORE any provider call, so a
-- refund that crashes mid-flight is visible rather than lost. The provider
-- call itself happens in a job, and the webhook moves the row to processed.
create or replace function public.cancel_booking(
  p_booking_id uuid,
  p_reason     text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user      uuid := app.current_user_id();
  v_is_admin  boolean := app.is_admin();
  v_booking   record;
  v_quote     jsonb;
  v_refund    bigint;
  v_credit    bigint := 0;
  v_payment   record;
  v_new_status booking_status;
  v_balance   bigint;
begin
  select b.* into v_booking
    from public.bookings b
   where b.id = p_booking_id
     and (b.customer_id = v_user or v_is_admin)
   for update;
  if not found then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  v_quote := public.quote_cancellation(p_booking_id);

  if v_is_admin and v_booking.customer_id <> v_user then
    -- We cancelled. The customer is made whole and then some, whatever the
    -- timing: our failure is never their cost.
    v_new_status := 'cancelled_by_ops';
    v_refund := v_booking.total_paise;
    v_credit := coalesce(
      (app.cancellation_terms() -> 'ops_cancellation_wallet_credit_paise'
        #>> '{}')::bigint, 10000);
  else
    v_new_status := 'cancelled_by_customer';
    v_refund := (v_quote ->> 'refund_paise')::bigint;
  end if;

  -- ---- release the slot ----------------------------------------------------
  if v_booking.slot_id is not null then
    update public.slots
       set booked_count = greatest(booked_count - 1, 0)
     where id = v_booking.slot_id;
  end if;

  -- ---- the coupon ----------------------------------------------------------
  -- Released before dispatch, consumed after: `en_route` is the point where
  -- real cost is incurred. Voided rather than deleted, so redemption
  -- analytics stay honest. See DECISIONS.md D009.
  if v_booking.status in ('draft','pending_payment','confirmed','assigned',
                          'failed_payment')
     or v_new_status = 'cancelled_by_ops' then
    update public.coupon_redemptions
       set voided_at = now(),
           void_reason = 'booking cancelled before dispatch'
     where booking_id = p_booking_id and voided_at is null;
  end if;

  -- ---- the refund ----------------------------------------------------------
  if v_refund > 0 then
    select p.* into v_payment
      from public.payments p
     where p.booking_id = p_booking_id
       and p.status = 'paid'
     order by p.created_at desc
     limit 1;

    if found then
      insert into public.refunds (
        payment_id, booking_id, amount_paise, reason, status,
        initiated_by, idempotency_key
      ) values (
        v_payment.id, p_booking_id, v_refund,
        coalesce(p_reason, v_quote ->> 'reason'), 'pending',
        v_user, 'refund:' || p_booking_id::text
      )
      -- A double-tapped cancel must not open two refunds.
      on conflict (idempotency_key) do nothing;
    end if;
  end if;

  -- ---- goodwill ------------------------------------------------------------
  if v_credit > 0 then
    select coalesce(
      (select balance_after_paise from public.wallet_ledger
        where user_id = v_booking.customer_id
        order by created_at desc limit 1), 0) into v_balance;

    insert into public.wallet_ledger (
      user_id, booking_id, direction, amount_paise,
      balance_after_paise, reason
    ) values (
      v_booking.customer_id, p_booking_id, 'credit', v_credit,
      v_balance + v_credit, 'goodwill: cancelled by us'
    );
  end if;

  -- ---- the transition ------------------------------------------------------
  update public.bookings
     set status = v_new_status,
         cancelled_by = v_user,
         cancellation_reason = p_reason,
         cancellation_fee_paise = v_booking.total_paise - v_refund,
         payment_status = case
           when v_refund >= v_booking.total_paise then 'refunded'::payment_status
           when v_refund > 0 then 'partially_refunded'::payment_status
           else payment_status
         end
   where id = p_booking_id;

  return jsonb_build_object(
    'booking_id', p_booking_id,
    'status', v_new_status,
    'refund_paise', v_refund,
    'fee_paise', v_booking.total_paise - v_refund,
    'wallet_credit_paise', v_credit,
    'reason', v_quote ->> 'reason'
  );
end;
$$;

grant execute on function public.cancel_booking(uuid, text) to authenticated;
