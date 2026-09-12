-- What ops can do, and the record of them doing it.
--
-- Every one of these is a SECURITY DEFINER function rather than an UPDATE from
-- the console, for the reason stated in the build spec: business logic that
-- touches money, assignment or state transitions lives in Postgres. A console
-- that could UPDATE bookings directly is a console whose next bug assigns a
-- washer to a cancelled job, and an audit trail that depends on the caller
-- remembering to write one is an audit trail with gaps exactly where it
-- matters.

-- ---------------------------------------------------------------------------
-- Audit
-- ---------------------------------------------------------------------------

create or replace function app.record_admin_action(
  p_action      text,
  p_entity_type text,
  p_entity_id   uuid,
  p_before      jsonb default null,
  p_after       jsonb default null
)
returns void
language sql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
  insert into public.audit_log (
    actor_id, actor_role, action, entity_type, entity_id, before, after
  ) values (
    app.current_user_id(), app.current_role(), p_action, p_entity_type,
    p_entity_id, p_before, p_after
  )
$$;

-- Raises unless the caller is an admin.
--
-- Called first in every function below. RLS already protects the tables, but
-- these run as definer and so bypass it — the check has to be explicit or
-- SECURITY DEFINER quietly becomes SECURITY DISABLED.
create or replace function app.require_admin()
returns void
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if not app.is_admin() then
    raise exception 'Admins only' using errcode = 'insufficient_privilege';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Assignment
-- ---------------------------------------------------------------------------

-- Puts a washer on a booking by hand.
--
-- For the case dispatch cannot solve: a chain that ran out of candidates, a
-- VIP customer, a washer who phoned in. It still respects the exclusion
-- constraint, so ops cannot double-book someone by insisting.
create or replace function public.ops_assign_washer(
  p_booking_id uuid,
  p_washer_id  uuid,
  p_reason     text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking record;
begin
  perform app.require_admin();

  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id for update;
  if not found then
    raise exception 'No such booking' using errcode = 'no_data_found';
  end if;

  if v_booking.status not in ('confirmed', 'assigned') then
    raise exception 'A % booking cannot be assigned', v_booking.status
      using errcode = 'check_violation';
  end if;

  if not exists (
    select 1 from public.washer_profiles
     where user_id = p_washer_id and status = 'active'
  ) then
    raise exception 'That washer is not active' using errcode = 'check_violation';
  end if;

  update public.bookings
     set washer_id = p_washer_id,
         status = 'assigned',
         assigned_at = now()
   where id = p_booking_id;

  -- Any live offer is now moot. Left standing, the washer it was made to
  -- could accept a job that already has someone on it and hit a constraint
  -- error they cannot make sense of.
  update public.booking_offers
     set status = 'superseded', responded_at = now()
   where booking_id = p_booking_id and status = 'offered';

  perform app.record_admin_action(
    'booking.assign', 'booking', p_booking_id,
    jsonb_build_object('washer_id', v_booking.washer_id,
                       'status', v_booking.status),
    jsonb_build_object('washer_id', p_washer_id, 'status', 'assigned',
                       'reason', p_reason)
  );

  return jsonb_build_object('booking_id', p_booking_id, 'status', 'assigned');
end;
$$;

-- Takes a washer off a booking and puts it back into dispatch.
create or replace function public.ops_unassign_washer(
  p_booking_id uuid,
  p_reason     text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking record;
begin
  perform app.require_admin();
  if coalesce(trim(p_reason), '') = '' then
    -- Required, not optional. An unassignment with no reason is the row
    -- somebody stares at three weeks later during a dispute.
    raise exception 'A reason is required' using errcode = 'check_violation';
  end if;

  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id for update;
  if not found or v_booking.washer_id is null then
    raise exception 'No washer is assigned' using errcode = 'no_data_found';
  end if;

  update public.bookings
     set washer_id = null, status = 'confirmed', assigned_at = null
   where id = p_booking_id;

  perform app.record_admin_action(
    'booking.unassign', 'booking', p_booking_id,
    jsonb_build_object('washer_id', v_booking.washer_id,
                       'status', v_booking.status),
    jsonb_build_object('reason', p_reason)
  );

  -- Straight back into the chain rather than waiting for the sweeper: the
  -- customer's slot has not moved.
  perform app.offer_next(p_booking_id);

  return jsonb_build_object('booking_id', p_booking_id, 'status', 'confirmed');
end;
$$;

-- Starts, or restarts, the offer chain for a booking.
create or replace function public.ops_dispatch_booking(p_booking_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_offer uuid;
begin
  perform app.require_admin();
  v_offer := app.offer_next(p_booking_id);
  perform app.record_admin_action(
    'booking.dispatch', 'booking', p_booking_id, null,
    jsonb_build_object('offer_id', v_offer)
  );
  return jsonb_build_object('offer_id', v_offer);
end;
$$;

-- ---------------------------------------------------------------------------
-- Supply
-- ---------------------------------------------------------------------------

create or replace function public.ops_set_washer_status(
  p_washer_id uuid,
  p_status    washer_status,
  p_reason    text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_before washer_status;
  v_live   integer;
begin
  perform app.require_admin();

  select status into v_before
    from public.washer_profiles where user_id = p_washer_id for update;
  if not found then
    raise exception 'No such washer' using errcode = 'no_data_found';
  end if;

  if p_status in ('blocked', 'paused') then
    -- Blocking someone mid-wash would leave a customer with a half-washed car
    -- and no way to finish. Ops must move the job first.
    select count(*) into v_live
      from public.bookings
     where washer_id = p_washer_id
       and status in ('assigned','washer_en_route','washer_arrived','in_progress');
    if v_live > 0 then
      raise exception
        'That washer has % live job(s). Reassign them first.', v_live
        using errcode = 'check_violation';
    end if;
  end if;

  update public.washer_profiles
     set status = p_status where user_id = p_washer_id;

  perform app.record_admin_action(
    'washer.status', 'washer', p_washer_id,
    jsonb_build_object('status', v_before),
    jsonb_build_object('status', p_status, 'reason', p_reason)
  );

  return jsonb_build_object('washer_id', p_washer_id, 'status', p_status);
end;
$$;

create or replace function public.ops_review_document(
  p_document_id uuid,
  p_approve     boolean,
  p_reason      text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_doc record;
begin
  perform app.require_admin();
  if not p_approve and coalesce(trim(p_reason), '') = '' then
    raise exception 'A rejection needs a reason the washer can act on'
      using errcode = 'check_violation';
  end if;

  select * into v_doc
    from public.washer_documents where id = p_document_id for update;
  if not found then
    raise exception 'No such document' using errcode = 'no_data_found';
  end if;

  update public.washer_documents
     -- Cast explicitly: a CASE over two string literals is text, and Postgres
     -- will not coerce it into the enum on its own.
     set status = (case when p_approve then 'approved' else 'rejected' end)::doc_status,
         reviewed_by = app.current_user_id(),
         reviewed_at = now(),
         reject_reason = case when p_approve then null else p_reason end
   where id = p_document_id;

  perform app.record_admin_action(
    case when p_approve then 'document.approve' else 'document.reject' end,
    'washer_document', p_document_id,
    jsonb_build_object('status', v_doc.status),
    jsonb_build_object('reason', p_reason)
  );

  perform app.notify(
    v_doc.washer_id,
    case when p_approve then 'document_approved' else 'document_rejected' end,
    null,
    jsonb_build_object('document', v_doc.doc_type, 'reason', p_reason)
  );

  return jsonb_build_object('document_id', p_document_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Configuration
-- ---------------------------------------------------------------------------

-- Changes a policy value, with the old one kept.
--
-- These are the numbers that decide refunds and surge. A console that wrote
-- app_config directly would let one mistyped key change what every customer is
-- charged with nothing to point at afterwards.
create or replace function public.ops_set_config(
  p_key   text,
  p_value jsonb
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_before jsonb;
begin
  perform app.require_admin();

  select value into v_before
    from public.app_config where key = p_key for update;
  if not found then
    -- Deliberately no insert. A typo'd key would otherwise create a setting
    -- nothing reads, and look like it worked.
    raise exception 'No such setting: %', p_key using errcode = 'no_data_found';
  end if;

  update public.app_config
     set value = p_value, updated_by = app.current_user_id(), updated_at = now()
   where key = p_key;

  perform app.record_admin_action(
    'config.set', 'app_config', null,
    jsonb_build_object('key', p_key, 'value', v_before),
    jsonb_build_object('key', p_key, 'value', p_value)
  );

  return jsonb_build_object('key', p_key, 'value', p_value);
end;
$$;

-- ---------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------

revoke all on function app.record_admin_action(text, text, uuid, jsonb, jsonb)
  from public, anon, authenticated;
revoke all on function app.require_admin() from public, anon;

grant execute on function
  public.ops_assign_washer(uuid, uuid, text),
  public.ops_unassign_washer(uuid, text),
  public.ops_dispatch_booking(uuid),
  public.ops_set_washer_status(uuid, washer_status, text),
  public.ops_review_document(uuid, boolean, text),
  public.ops_set_config(text, jsonb)
  to authenticated;
