-- Row Level Security.
--
-- Every table in `public` gets RLS enabled. A table without a policy is
-- unreadable rather than wide open, which is the failure mode we want.
--
-- RLS is only half the story: it filters rows, not columns, and it does not
-- apply to service_role at all. Column-level protection and append-only
-- enforcement are done with GRANTs in the next migration.

do $$
declare t record;
begin
  for t in
    select tablename from pg_tables where schemaname = 'public'
  loop
    execute format('alter table public.%I enable row level security', t.tablename);
    execute format('alter table public.%I force row level security', t.tablename);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Identity
-- ---------------------------------------------------------------------------

create policy profiles_select_self on profiles for select to authenticated
  using (id = app.current_user_id() or app.is_admin());

create policy profiles_update_self on profiles for update to authenticated
  using (id = app.current_user_id())
  with check (id = app.current_user_id());

create policy profiles_admin_all on profiles for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy device_tokens_own on device_tokens for all to authenticated
  using (user_id = app.current_user_id())
  with check (user_id = app.current_user_id());

-- ---------------------------------------------------------------------------
-- Customer-owned records
-- ---------------------------------------------------------------------------

create policy addresses_own on addresses for all to authenticated
  using (user_id = app.current_user_id() or app.is_admin())
  with check (user_id = app.current_user_id());

create policy vehicles_own on vehicles for all to authenticated
  using (user_id = app.current_user_id() or app.is_admin())
  with check (user_id = app.current_user_id());

-- ---------------------------------------------------------------------------
-- Catalogue — readable by everyone signed in, writable only by admin
-- ---------------------------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array[
    'service_categories','services','service_prices','addons',
    'service_addons','checklist_items','zones','slots'
  ] loop
    execute format(
      'create policy %I_read on public.%I for select to authenticated using (true)',
      t, t);
    execute format(
      'create policy %I_admin_write on public.%I for all to authenticated
         using (app.is_admin()) with check (app.is_admin())', t, t);
  end loop;
end $$;

-- Coupons are readable so the funnel can validate a code, but redemptions are
-- private to the user who made them.
create policy coupons_read on coupons for select to authenticated
  using (is_active or app.is_admin());
create policy coupons_admin_write on coupons for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy coupon_redemptions_own on coupon_redemptions for select to authenticated
  using (user_id = app.current_user_id() or app.is_admin());

-- ---------------------------------------------------------------------------
-- Bookings
-- ---------------------------------------------------------------------------

-- A customer sees their own. A washer sees jobs assigned to them, plus any
-- booking they currently hold a live offer on. Admin sees everything.
create policy bookings_select on bookings for select to authenticated
  using (
    customer_id = app.current_user_id()
    or washer_id = app.current_user_id()
    or app.has_live_offer(id)
    or app.is_admin()
  );

-- Customers create their own drafts. Everything after that — status, washer,
-- totals, payment_status — moves only through SECURITY DEFINER functions, so
-- there is deliberately no UPDATE policy for customers or washers at all.
create policy bookings_insert_own on bookings for insert to authenticated
  with check (customer_id = app.current_user_id() and status = 'draft');

create policy bookings_admin_all on bookings for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy booking_addons_read on booking_addons for select to authenticated
  using (app.owns_booking(booking_id) or app.is_assigned_washer(booking_id)
         or app.is_admin());

create policy booking_events_read on booking_events for select to authenticated
  using (app.owns_booking(booking_id) or app.is_assigned_washer(booking_id)
         or app.is_admin());

create policy booking_transitions_read on booking_transitions
  for select to authenticated using (true);

create policy booking_photos_read on booking_photos for select to authenticated
  using (app.owns_booking(booking_id) or app.is_assigned_washer(booking_id)
         or app.is_admin());

create policy booking_photos_insert on booking_photos for insert to authenticated
  with check (app.is_assigned_washer(booking_id) or app.owns_booking(booking_id));

create policy booking_checklist_read on booking_checklist for select to authenticated
  using (app.owns_booking(booking_id) or app.is_assigned_washer(booking_id)
         or app.is_admin());

create policy booking_checklist_washer_update on booking_checklist
  for update to authenticated
  using (app.is_assigned_washer(booking_id))
  with check (app.is_assigned_washer(booking_id));

create policy booking_offers_own on booking_offers for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());

-- ---------------------------------------------------------------------------
-- Supply
-- ---------------------------------------------------------------------------

create policy washer_profiles_self on washer_profiles for select to authenticated
  using (user_id = app.current_user_id() or app.is_admin());

create policy washer_profiles_admin on washer_profiles for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy washer_zones_self on washer_zones for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());
create policy washer_zones_admin on washer_zones for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy washer_documents_self on washer_documents for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());
create policy washer_documents_upload on washer_documents for insert to authenticated
  with check (washer_id = app.current_user_id());
create policy washer_documents_admin on washer_documents for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy washer_availability_self on washer_availability for all to authenticated
  using (washer_id = app.current_user_id() or app.is_admin())
  with check (washer_id = app.current_user_id() or app.is_admin());

create policy washer_shifts_self on washer_shifts for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());
create policy washer_shifts_admin on washer_shifts for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

-- A washer writes their own breadcrumbs and reads nobody's.
create policy washer_locations_insert_self on washer_locations
  for insert to authenticated
  with check (washer_id = app.current_user_id());
create policy washer_locations_admin_read on washer_locations
  for select to authenticated using (app.is_admin());

-- ---------------------------------------------------------------------------
-- Money — read own, never write
-- ---------------------------------------------------------------------------

create policy payments_read on payments for select to authenticated
  using (app.owns_booking(booking_id) or app.is_admin());

create policy refunds_read on refunds for select to authenticated
  using (app.owns_booking(booking_id) or app.is_admin());

create policy wallet_ledger_read on wallet_ledger for select to authenticated
  using (user_id = app.current_user_id() or app.is_admin());

create policy washer_earnings_read on washer_earnings for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());

create policy washer_ledger_read on washer_ledger for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());

create policy payouts_read on payouts for select to authenticated
  using (washer_id = app.current_user_id() or app.is_admin());

create policy invoices_read on invoices for select to authenticated
  using (app.owns_booking(booking_id) or app.is_admin());

-- invoice_series is an internal counter. Admin may look; nobody may touch.
create policy invoice_series_admin_read on invoice_series
  for select to authenticated using (app.is_admin());

-- ---------------------------------------------------------------------------
-- Support, notifications, audit, config
-- ---------------------------------------------------------------------------

create policy support_tickets_own on support_tickets for select to authenticated
  using (user_id = app.current_user_id() or app.is_admin());
create policy support_tickets_create on support_tickets for insert to authenticated
  with check (user_id = app.current_user_id());
create policy support_tickets_admin on support_tickets for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

create policy ticket_messages_participant on ticket_messages
  for select to authenticated
  using (
    exists (select 1 from support_tickets t
             where t.id = ticket_id
               and (t.user_id = app.current_user_id() or app.is_admin()))
  );
create policy ticket_messages_send on ticket_messages for insert to authenticated
  with check (sender_id = app.current_user_id());

create policy notifications_own on notifications for select to authenticated
  using (user_id = app.current_user_id() or app.is_admin());

create policy notification_templates_read on notification_templates
  for select to authenticated using (is_active or app.is_admin());
create policy notification_templates_admin on notification_templates
  for all to authenticated using (app.is_admin()) with check (app.is_admin());

create policy notification_preferences_own on notification_preferences
  for all to authenticated
  using (user_id = app.current_user_id())
  with check (user_id = app.current_user_id());

-- Audit is readable by admin only, and writable by nobody.
create policy audit_log_admin_read on audit_log for select to authenticated
  using (app.is_admin());

create policy app_config_read on app_config for select to authenticated
  using (true);
create policy app_config_admin_write on app_config for all to authenticated
  using (app.is_admin()) with check (app.is_admin());

-- Infra tables are service-side only; no policy means no client access.
