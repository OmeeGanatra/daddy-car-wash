-- Reconciliation can now name the order it wants checked.
--
-- `stale_pending_payments` took the order id from `payments`, and a booking
-- that is stuck awaiting payment is precisely one with no payments row. So the
-- column was null for every booking the function exists to find, and
-- `enqueue_payment_reconciliation` queued a provider check with nothing to
-- check — the worker could ask Razorpay about a booking only by knowing an
-- order id it had not been given.
--
-- `payment_orders` has the id from the moment the checkout starts, which is
-- the whole window this sweep covers. A payments row is still preferred when
-- one exists: a payment that was recorded is a better answer about which order
-- actually went through than the last one we opened.
--
-- The most recent order wins when several exist. A customer who backs out and
-- starts again gets a second order, and the live one is the one worth asking
-- about.

create or replace function app.stale_pending_payments(
  p_older_than interval default interval '10 minutes'
)
returns table (booking_id uuid, booking_code text, razorpay_order_id text,
               total_paise bigint, created_at timestamptz)
language sql
stable
as $$
  select b.id,
         b.booking_code,
         coalesce(p.razorpay_order_id, o.razorpay_order_id),
         b.total_paise,
         b.created_at
    from public.bookings b
    left join public.payments p on p.booking_id = b.id
    left join lateral (
      select po.razorpay_order_id
        from public.payment_orders po
       where po.booking_id = b.id
       order by po.created_at desc
       limit 1
    ) o on true
   where b.status = 'pending_payment'
     and b.created_at < now() - p_older_than
   order by b.created_at
$$;

revoke execute on function app.stale_pending_payments(interval)
  from anon, authenticated;

-- Dropped rather than left to rot. It was added one migration ago to report
-- orders created and never paid for, and reconciliation now answers that
-- question through the function above — which has a caller. An admin-only
-- reporting function nobody calls is dead code with a grant on it.
drop function if exists app.abandoned_payment_orders(interval);
