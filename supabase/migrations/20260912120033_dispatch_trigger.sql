-- Dispatch the moment a booking is confirmed.
--
-- Without this the only thing that starts a chain is the two-minute cron, so a
-- customer who has just paid waits up to two minutes before any washer is even
-- asked. The cron stays as the safety net for bookings whose chain was
-- exhausted, or whose confirmation happened while this trigger was not yet in
-- place.

create or replace function app.dispatch_on_confirm()
returns trigger
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if new.status = 'confirmed'
     and old.status is distinct from 'confirmed'
     and new.washer_id is null then
    begin
      perform app.offer_next(new.id);
    exception
      -- Dispatch is best-effort and this trigger fires inside the transaction
      -- that recorded a payment. A dispatch failure must never roll that back:
      -- money has moved, and the cron will pick the booking up within two
      -- minutes. Losing the payment to make the offer prompt would be an
      -- extraordinarily bad trade.
      when others then
        insert into public.booking_events (
          booking_id, from_status, to_status, reason
        ) values (
          new.id, old.status, new.status,
          'Immediate dispatch failed: ' || sqlerrm
        );
    end;
  end if;
  return new;
end;
$$;

-- AFTER, so the booking's new status is visible to app.offer_next's own read.
-- A BEFORE trigger would offer a booking that is still `pending_payment` as far
-- as the row is concerned, and offer_next would correctly refuse to dispatch
-- it — silently doing nothing at all.
create trigger dispatch_on_confirm
  after update of status on bookings
  for each row execute function app.dispatch_on_confirm();

comment on function app.dispatch_on_confirm() is
  'Best-effort. Swallows its own failures so a dispatch problem can never roll back the payment transaction it fires inside.';
