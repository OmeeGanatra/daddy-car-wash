-- Claiming push notifications before sending them.
--
-- The API now sends what a request queued the moment that request's write
-- lands, not only on Cloud Scheduler's once-a-minute knock (D152). Several
-- instances can therefore drain the queue at once, and a plain read of
-- `status = 'queued'` would hand each of them the same rows: the washer's phone
-- would ring twice for one offer. A drain claims its rows first instead —
-- SKIP LOCKED, so two claims neither wait on each other nor overlap.
--
-- The claim is a lease, not a status. A drain that dies between sending and
-- settling (an instance stopped mid-batch) leaves its rows queued; five
-- minutes later they are claimable again and go out late rather than never.
-- Five minutes because a drain can outlive the request that started it: the
-- API waits only two seconds for one before answering, and after that the
-- instance's CPU is throttled, so a slow batch can take far longer than it
-- would with a request holding it.

alter table public.notifications add column claimed_until timestamptz;

comment on column public.notifications.claimed_until is
  'While in the future, a push drain holds this row. See public.claim_push_batch.';

create or replace function public.claim_push_batch(p_limit integer default 200)
returns table (
  id uuid,
  user_id uuid,
  booking_id uuid,
  template_key text,
  payload jsonb
)
language sql
volatile
set search_path = public, pg_temp
as $$
  with picked as (
    select n.id
      from public.notifications n
     where n.status = 'queued'
       and n.channel = 'push'
       and (n.claimed_until is null or n.claimed_until < now())
     order by n.created_at
     limit least(greatest(coalesce(p_limit, 200), 0), 500)
       for update skip locked
  ), claimed as (
    update public.notifications n
       set claimed_until = now() + interval '5 minutes'
      from picked
     where n.id = picked.id
    returning n.id, n.user_id, n.booking_id, n.template_key, n.payload,
              n.created_at
  )
  select c.id, c.user_id, c.booking_id, c.template_key, c.payload
    from claimed c
   order by c.created_at;
$$;

comment on function public.claim_push_batch(integer) is
  'Hands a push drain up to p_limit queued notifications that no other drain holds, oldest first, and holds them for five minutes. service_role only.';

-- The sender's alone. Everyone's notifications, and the power to delay them,
-- are nothing a signed-in person should have.
revoke execute on function public.claim_push_batch(integer)
  from public, anon, authenticated;
grant execute on function public.claim_push_batch(integer) to service_role;
