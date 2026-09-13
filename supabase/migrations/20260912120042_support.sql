-- Raising and answering a support ticket.
--
-- The RLS policies for these tables have existed since M1 with nothing to
-- exercise them. What was missing is the one thing a ticket system has to get
-- right: a ticket and its first message are one act, and a ticket with no
-- message in it is a row nobody can answer.

create or replace function public.open_ticket(
  p_category   text,
  p_subject    text,
  p_body       text,
  p_booking_id uuid default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user     uuid := app.current_user_id();
  v_ticket   uuid;
  v_priority ticket_priority := 'normal';
  v_open     integer;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;
  if coalesce(trim(p_subject), '') = '' or coalesce(trim(p_body), '') = '' then
    raise exception 'A ticket needs a subject and a message'
      using errcode = 'check_violation';
  end if;

  -- A ticket about somebody else's booking is either a mistake or a probe.
  -- Refused either way, and reported as not found so it is not an oracle.
  if p_booking_id is not null and not exists (
    select 1 from public.bookings
     where id = p_booking_id
       and (customer_id = v_user or washer_id = v_user)
  ) then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  -- Five open tickets is somebody hammering the button, not somebody with
  -- five problems. The limit is generous enough that a real bad day still
  -- gets through.
  select count(*) into v_open
    from public.support_tickets
   where user_id = v_user and status in ('open', 'pending');
  if v_open >= 5 then
    raise exception 'You already have several open tickets'
      using errcode = 'check_violation',
            hint = 'Reply on an existing one instead.';
  end if;

  -- A ticket about a live job is urgent by definition: somebody is standing
  -- next to a car, waiting. Triaging that by hand loses the hour that matters.
  if p_booking_id is not null and exists (
    select 1 from public.bookings
     where id = p_booking_id
       and status in ('washer_en_route', 'washer_arrived', 'in_progress')
  ) then
    v_priority := 'urgent';
  end if;

  insert into public.support_tickets (
    booking_id, user_id, category, subject, status, priority
  ) values (
    p_booking_id, v_user, p_category, trim(p_subject), 'open', v_priority
  )
  returning id into v_ticket;

  insert into public.ticket_messages (ticket_id, sender_id, body)
  values (v_ticket, v_user, trim(p_body));

  return jsonb_build_object(
    'ticket_id', v_ticket,
    'priority', v_priority
  );
end;
$$;

comment on function public.open_ticket(text, text, text, uuid) is
  'Ticket and first message in one transaction. A ticket with no message is a row nobody can answer.';

-- Adds a message to a ticket the caller is part of.
create or replace function public.reply_to_ticket(
  p_ticket_id uuid,
  p_body      text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user   uuid := app.current_user_id();
  v_ticket record;
  v_id     uuid;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;
  if coalesce(trim(p_body), '') = '' then
    raise exception 'A reply needs something in it'
      using errcode = 'check_violation';
  end if;

  select t.* into v_ticket
    from public.support_tickets t where t.id = p_ticket_id for update;
  if not found or (v_ticket.user_id <> v_user and not app.is_admin()) then
    raise exception 'Not found' using errcode = 'no_data_found';
  end if;

  if v_ticket.status = 'closed' then
    raise exception 'This ticket is closed'
      using errcode = 'check_violation',
            hint = 'Open a new one.';
  end if;

  insert into public.ticket_messages (ticket_id, sender_id, body)
  values (p_ticket_id, v_user, trim(p_body))
  returning id into v_id;

  -- A customer replying reopens a resolved ticket. Leaving it resolved
  -- because somebody clicked resolve first is how a complaint gets lost.
  update public.support_tickets
     set status = case
           when app.is_admin() then 'pending'::ticket_status
           else 'open'::ticket_status
         end,
         -- Cleared, because neither of those statuses is a resolution and the
         -- table's own constraint says so. Leaving it set would make a
         -- reopened ticket look resolved to every report that counts them.
         resolved_at = null,
         updated_at = now()
   where id = p_ticket_id;

  return jsonb_build_object('message_id', v_id);
end;
$$;

-- Ops closes a ticket.
create or replace function public.ops_resolve_ticket(
  p_ticket_id uuid,
  p_status    ticket_status
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_before ticket_status;
begin
  perform app.require_admin();
  if p_status not in ('resolved', 'closed', 'open', 'pending') then
    raise exception 'Unknown status' using errcode = 'check_violation';
  end if;

  select status into v_before
    from public.support_tickets where id = p_ticket_id for update;
  if not found then
    raise exception 'No such ticket' using errcode = 'no_data_found';
  end if;

  update public.support_tickets
     set status = p_status,
         resolved_at = case when p_status in ('resolved', 'closed')
                            then now() else null end,
         updated_at = now()
   where id = p_ticket_id;

  perform app.record_admin_action(
    'ticket.status', 'support_ticket', p_ticket_id,
    jsonb_build_object('status', v_before),
    jsonb_build_object('status', p_status)
  );

  return jsonb_build_object('ticket_id', p_ticket_id, 'status', p_status);
end;
$$;

grant execute on function public.open_ticket(text, text, text, uuid)
  to authenticated;
grant execute on function public.reply_to_ticket(uuid, text) to authenticated;
grant execute on function public.ops_resolve_ticket(uuid, ticket_status)
  to authenticated;
