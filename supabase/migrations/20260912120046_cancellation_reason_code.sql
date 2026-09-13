-- The cancellation quote returns a reason CODE alongside its sentence.
--
-- The sentence is English and always will be: Postgres has no string
-- catalogue, and the app is the only thing that knows what language the reader
-- wants. The app now switches on the code and writes the sentence itself.
--
-- `reason` stays. Two things still want it: the refunds row records why money
-- went back, and the ops console reads that column. Neither is a customer, and
-- both are better served by a sentence than by a token.
--
-- One wording is fixed on the way past. "half the amount is refunded" was
-- hardcoded beside a rate that `app_config` can change — set
-- `cancellation_refund_en_route_bps` to 6000 and the sentence became a lie.
-- The sheet shows the exact rupees underneath it, so the words only have to
-- say why.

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
  v_code     text;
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
    v_code := 'arrived';
    v_reason := 'Your washer has already arrived, so this booking is not refundable.';
  elsif v_booking.status = 'washer_en_route' then
    v_bps := coalesce(
      (v_terms -> 'cancellation_refund_en_route_bps' #>> '{}')::int, 5000);
    v_code := 'en_route';
    v_reason := 'Your washer is already on the way, so part of the amount is retained.';
  elsif v_booking.scheduled_start - now() >= v_free_gap then
    v_bps := 10000;
    v_code := 'free_window';
    v_reason := 'Free cancellation — you are refunded in full.';
  else
    v_bps := coalesce(
      (v_terms -> 'cancellation_refund_inside_window_bps' #>> '{}')::int, 7500);
    v_code := 'inside_window';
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
    'reason_code', v_code,
    'reason', v_reason
  );
end;
$$;

grant execute on function public.quote_cancellation(uuid) to authenticated;
