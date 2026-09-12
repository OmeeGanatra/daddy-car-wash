-- Recording payments.
--
-- The webhook is the source of truth, not the client callback. A client can
-- die between paying and telling us; a webhook retries. Everything here is
-- therefore idempotent and order-independent: Razorpay does not guarantee
-- that `order.paid` arrives after `payment.captured`, and both may arrive
-- twice.

create or replace function app.record_payment(
  p_booking_id        uuid,
  p_razorpay_order_id text,
  p_razorpay_payment_id text,
  p_amount_paise      bigint,
  p_status            payment_status,
  p_method            text default null,
  p_signature         text default null,
  p_raw               jsonb default '{}'
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking   record;
  v_payment   record;
  v_inserted  boolean := false;
begin
  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id for update;
  if not found then
    raise exception 'Booking not found' using errcode = 'no_data_found';
  end if;

  -- Idempotent on the provider's payment id. A retried webhook, or the client
  -- callback racing the webhook, must not create a second payment row.
  insert into public.payments (
    booking_id, provider, razorpay_order_id, razorpay_payment_id,
    razorpay_signature, amount_paise, status, method, raw_response,
    idempotency_key
  ) values (
    p_booking_id, 'razorpay', p_razorpay_order_id, p_razorpay_payment_id,
    p_signature, p_amount_paise, p_status, p_method, p_raw,
    'rzp:' || p_razorpay_payment_id
  )
  on conflict (idempotency_key) do nothing;

  get diagnostics v_inserted = row_count;

  select p.* into v_payment
    from public.payments p
   where p.razorpay_payment_id = p_razorpay_payment_id;

  -- A later event for the same payment may carry a better status — authorized
  -- then captured, say. Never move backwards.
  if not v_inserted and v_payment.status <> p_status then
    update public.payments
       set status = case
             when v_payment.status = 'paid' then v_payment.status
             else p_status
           end,
           method = coalesce(p_method, method),
           raw_response = p_raw
     where id = v_payment.id
    returning * into v_payment;
  end if;

  -- ---- move the booking ----------------------------------------------------
  if p_status = 'paid' then
    -- Guarded: the booking may already be confirmed because the client
    -- callback got here first, and an illegal transition would raise.
    if v_booking.status = 'pending_payment' then
      update public.bookings
         set status = 'confirmed', payment_status = 'paid'
       where id = p_booking_id;
    elsif v_booking.payment_status <> 'paid' then
      update public.bookings set payment_status = 'paid'
       where id = p_booking_id;
    end if;
  elsif p_status = 'failed' and v_booking.status = 'pending_payment' then
    update public.bookings
       set status = 'failed_payment', payment_status = 'failed'
     where id = p_booking_id;
  end if;

  return jsonb_build_object(
    'payment_id', v_payment.id,
    'was_new', v_inserted,
    'status', v_payment.status
  );
end;
$$;

revoke execute on function app.record_payment(
  uuid, text, text, bigint, payment_status, text, text, jsonb
) from anon, authenticated;

comment on function app.record_payment is
  'Idempotent on the provider payment id and safe in any event order. Callable only by service_role, from the webhook.';

-- ---------------------------------------------------------------------------
-- Reconciliation
-- ---------------------------------------------------------------------------

-- Bookings stuck awaiting payment past the point where a webhook should have
-- arrived.
--
-- The client dying mid-payment is not an edge case, it is a phone running out
-- of battery in a basement. Without this they sit in pending_payment forever,
-- holding a slot nobody can book.
create or replace function app.stale_pending_payments(
  p_older_than interval default interval '10 minutes'
)
returns table (booking_id uuid, booking_code text, razorpay_order_id text,
               total_paise bigint, created_at timestamptz)
language sql
stable
as $$
  select b.id, b.booking_code, p.razorpay_order_id, b.total_paise, b.created_at
    from public.bookings b
    left join public.payments p on p.booking_id = b.id
   where b.status = 'pending_payment'
     and b.created_at < now() - p_older_than
   order by b.created_at
$$;

-- Abandons a booking whose payment never completed, releasing its slot.
create or replace function app.abandon_unpaid_booking(p_booking_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking record;
begin
  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id for update;
  if not found or v_booking.status <> 'pending_payment' then
    return;
  end if;

  if v_booking.slot_id is not null then
    update public.slots
       set booked_count = greatest(booked_count - 1, 0)
     where id = v_booking.slot_id;
  end if;

  -- The coupon goes back: nothing was ever charged.
  update public.coupon_redemptions
     set voided_at = now(), void_reason = 'payment never completed'
   where booking_id = p_booking_id and voided_at is null;

  update public.bookings
     set status = 'failed_payment', payment_status = 'failed'
   where id = p_booking_id;
end;
$$;

revoke execute on function app.stale_pending_payments(interval)
  from anon, authenticated;
revoke execute on function app.abandon_unpaid_booking(uuid)
  from anon, authenticated;
