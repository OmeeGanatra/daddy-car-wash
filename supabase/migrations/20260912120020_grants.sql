-- Privileges.
--
-- This migration carries the guarantees RLS cannot provide:
--
--   * RLS filters rows, never columns. Stopping a customer from editing their
--     own booking's total requires a column-level GRANT.
--   * RLS does not apply to service_role at all. "Append only, including ops"
--     therefore has to be a REVOKE, or any Edge Function could rewrite history.

-- ---------------------------------------------------------------------------
-- Baseline: nothing is readable or writable unless granted below.
-- ---------------------------------------------------------------------------

revoke all on all tables    in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema public from anon, authenticated;
revoke all on all routines  in schema app    from anon, authenticated;

-- `private` is unreachable. Not by anon, not by authenticated, not by
-- service_role. The only way in is a SECURITY DEFINER function owned by
-- postgres. This is what makes the OTP in private.booking_secrets actually
-- secret rather than merely unlisted. See DECISIONS.md D012.
revoke all on all tables in schema private from anon, authenticated, service_role;
revoke all on schema private            from anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Read access. RLS narrows these to the caller's own rows.
-- ---------------------------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array[
    'profiles','device_tokens','addresses','vehicles',
    'service_categories','services','service_prices','addons','service_addons',
    'checklist_items','zones','slots','coupons','coupon_redemptions',
    'bookings','booking_addons','booking_events','booking_transitions',
    'booking_photos','booking_checklist','booking_offers',
    'washer_profiles','washer_zones','washer_documents','washer_availability',
    'washer_shifts','washer_locations',
    'payments','refunds','wallet_ledger','washer_earnings','washer_ledger',
    'payouts','invoices','invoice_series',
    'support_tickets','ticket_messages','notifications',
    'notification_templates','notification_preferences','audit_log','app_config'
  ] loop
    execute format('grant select on public.%I to authenticated', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Write access, granted narrowly.
-- ---------------------------------------------------------------------------

grant insert, update, delete on addresses, vehicles, device_tokens
  to authenticated;
grant insert, update on notification_preferences to authenticated;
grant insert on support_tickets, ticket_messages to authenticated;
grant insert on booking_photos to authenticated;
grant insert on washer_documents to authenticated;
grant insert on washer_locations to authenticated;
grant insert, update, delete on washer_availability to authenticated;

-- A customer may update their own name, avatar, email and locale. Not their
-- role, status, phone, or referral code — a customer must not be able to make
-- themselves an admin, and RLS alone cannot stop them.
grant update (full_name, avatar_url, email, locale) on profiles to authenticated;

-- A customer creates a draft booking and may edit only what belongs to the
-- funnel. Status, washer, every money column and payment_status are absent
-- from this list on purpose: they move only through SECURITY DEFINER
-- functions, so no client can set its own price.
grant insert on bookings to authenticated;
grant update (
  vehicle_id, address_id, service_id, slot_id,
  scheduled_start, scheduled_end, customer_notes
) on bookings to authenticated;

grant update (is_done, done_at) on booking_checklist to authenticated;

-- ---------------------------------------------------------------------------
-- Append-only tables
-- ---------------------------------------------------------------------------

-- No role may alter or erase history — service_role included, because an Edge
-- Function running as service_role bypasses RLS entirely but not grants.
do $$
declare t text;
begin
  foreach t in array array[
    'booking_events','audit_log','wallet_ledger','washer_ledger'
  ] loop
    execute format(
      'revoke update, delete, truncate on public.%I from anon, authenticated, service_role',
      t);
  end loop;
end $$;

-- Money tables take no client writes at all. Reads are already narrowed by RLS.
do $$
declare t text;
begin
  foreach t in array array[
    'payments','refunds','washer_earnings','payouts','invoices','invoice_series'
  ] loop
    execute format(
      'revoke insert, update, delete on public.%I from anon, authenticated', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Helper functions
-- ---------------------------------------------------------------------------

grant execute on function app.current_user_id()          to authenticated;
grant execute on function app.current_role()             to authenticated;
grant execute on function app.is_admin()                 to authenticated;
grant execute on function app.is_assigned_washer(uuid)   to authenticated;
grant execute on function app.has_live_offer(uuid)       to authenticated;
grant execute on function app.owns_booking(uuid)         to authenticated;
grant execute on function app.washer_may_see_full_address(uuid) to authenticated;
grant execute on function app.zone_for_point(geography)  to authenticated;

-- Internal machinery stays internal.
revoke execute on function app.claim_jobs(text, integer)      from anon, authenticated;
revoke execute on function app.fail_job(uuid, text)           from anon, authenticated;
revoke execute on function app.next_invoice_number(text,text) from anon, authenticated;
revoke execute on function app.attach_updated_at(regclass)    from anon, authenticated;
revoke execute on function app.roll_location_partitions(integer) from anon, authenticated;
revoke execute on function app.ensure_location_partition(date)   from anon, authenticated;
