-- Razorpay orders we have created, so a payment can be tied to its booking
-- before anybody has paid.
--
-- `create-payment-order` used to call Razorpay and record nothing. The link
-- existed only inside Razorpay's `notes`, which meant two things: an order
-- created and abandoned left no trace to reconcile against, and the client
-- callback had no way to prove that the order it was reporting belonged to the
-- booking it named. Without that proof the callback endpoint cannot exist,
-- because a signature only attests that Razorpay produced an order/payment
-- pair — not that the pair has anything to do with *this* customer's booking.

create table payment_orders (
  id                uuid primary key default gen_random_uuid(),
  booking_id        uuid not null references bookings(id) on delete cascade,
  razorpay_order_id text not null,
  amount_paise      bigint not null,
  created_at        timestamptz not null default now(),

  constraint payment_orders_amount_positive check (amount_paise > 0)
);

-- One row per Razorpay order. A retried create call upserts rather than
-- duplicating; a customer who backs out and starts again gets a second order,
-- which is correct and is why this is not unique on booking_id.
create unique index payment_orders_order_key
  on payment_orders (razorpay_order_id);
create index payment_orders_booking_idx
  on payment_orders (booking_id, created_at desc);

alter table payment_orders enable row level security;
alter table payment_orders force row level security;

-- Read-only, and only your own: the app needs this to resume a payment it
-- started before the phone slept. Nothing may write here through a client
-- role — orders are created by the Edge Function under service_role, which
-- bypasses RLS. Money never moves on a policy.
create policy payment_orders_read_own on payment_orders
  for select to authenticated
  using (
    exists (
      select 1 from public.bookings b
       where b.id = payment_orders.booking_id
         and b.customer_id = app.current_user_id()
    )
    or app.is_admin()
  );

-- RLS narrows a grant; it does not create one. Without this the read policy
-- above is inert and the app cannot see its own orders at all — which is
-- exactly what the pgTAP test caught before this line existed.
grant select on payment_orders to authenticated;

comment on table payment_orders is
  'Razorpay orders we created. Written only by create-payment-order under '
  'service_role; readable by the booking owner so a started payment can be '
  'resumed, and by admins for reconciliation.';

-- Orders that were created and never paid for, past the point where a webhook
-- should have settled it. The sibling of the stuck-booking sweep in
-- 20260912120027_payments.sql, from the other direction: that one asks which
-- bookings are waiting, this one asks what we asked Razorpay for and never
-- heard about again.
create or replace function app.abandoned_payment_orders(
  p_older_than interval default interval '30 minutes'
)
returns table (
  booking_id        uuid,
  booking_code      text,
  razorpay_order_id text,
  amount_paise      bigint,
  created_at        timestamptz
)
language sql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
  select o.booking_id, b.booking_code, o.razorpay_order_id,
         o.amount_paise, o.created_at
    from public.payment_orders o
    join public.bookings b on b.id = o.booking_id
   where o.created_at < now() - p_older_than
     and b.status in ('pending_payment', 'failed_payment')
     and not exists (
       select 1 from public.payments p
        where p.razorpay_order_id = o.razorpay_order_id
          and p.status = 'paid'
     )
   order by o.created_at;
$$;

revoke execute on function app.abandoned_payment_orders(interval)
  from anon, authenticated;

comment on function app.abandoned_payment_orders is
  'Orders created but never paid. Ops and reconciliation only.';
