-- Support, notifications, audit and runtime configuration.

create table support_tickets (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid references bookings(id) on delete set null,
  user_id     uuid not null references profiles(id) on delete restrict,
  category    text not null,
  subject     text not null,
  status      ticket_status not null default 'open',
  priority    ticket_priority not null default 'normal',
  assigned_to uuid references profiles(id) on delete set null,
  resolved_at timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),

  constraint support_tickets_resolution_consistent check (
    (status in ('resolved','closed')) = (resolved_at is not null)
  )
);
create index support_tickets_queue_idx on support_tickets (status, priority, created_at);
create index support_tickets_user_idx  on support_tickets (user_id, created_at desc);
select app.attach_updated_at('support_tickets');

create table ticket_messages (
  id          uuid primary key default gen_random_uuid(),
  ticket_id   uuid not null references support_tickets(id) on delete cascade,
  sender_id   uuid not null references profiles(id) on delete restrict,
  body        text not null,
  attachments jsonb not null default '[]',
  created_at  timestamptz not null default now()
);
create index ticket_messages_ticket_idx on ticket_messages (ticket_id, created_at);

-- ---------------------------------------------------------------------------
-- Notifications
-- ---------------------------------------------------------------------------

-- Copy lives in the database, not in the app bundle, so support can fix a
-- confusing message without shipping a release to two app stores.
create table notification_templates (
  key         text primary key,
  channel     notification_channel not null default 'push',
  category    text not null,
  -- Transactional messages ignore preferences and quiet hours; marketing does
  -- not. DPDP consent makes this a legal distinction, not a courtesy.
  is_transactional boolean not null default true,
  priority    text not null default 'normal',
  title_en    text not null,
  body_en     text not null,
  title_hi    text,
  body_hi     text,
  deep_link   text,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),

  constraint notification_templates_priority_known
    check (priority in ('low','normal','high','time_sensitive')),
  constraint notification_templates_audience_known
    check (category in ('booking','money','schedule','lifecycle','washer','admin','marketing'))
);
select app.attach_updated_at('notification_templates');

create table notification_preferences (
  user_id    uuid not null references profiles(id) on delete cascade,
  category   text not null,
  is_enabled boolean not null default true,
  primary key (user_id, category)
);

create table notifications (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references profiles(id) on delete cascade,
  booking_id   uuid references bookings(id) on delete set null,
  channel      notification_channel not null,
  template_key text not null references notification_templates(key) on delete restrict,
  payload      jsonb not null default '{}',
  status       notification_status not null default 'queued',
  sent_at      timestamptz,
  delivered_at timestamptz,
  opened_at    timestamptz,
  error        text,
  created_at   timestamptz not null default now()
);
create index notifications_user_idx    on notifications (user_id, created_at desc);
create index notifications_pending_idx on notifications (status, created_at)
  where status = 'queued';
create index notifications_booking_idx on notifications (booking_id);

-- ---------------------------------------------------------------------------
-- Audit and configuration
-- ---------------------------------------------------------------------------

create table audit_log (
  id          uuid primary key default gen_random_uuid(),
  actor_id    uuid references profiles(id) on delete set null,
  actor_role  user_role,
  action      text not null,
  entity_type text not null,
  entity_id   uuid,
  before      jsonb,
  after       jsonb,
  ip          inet,
  user_agent  text,
  created_at  timestamptz not null default now()
);
create index audit_log_entity_idx on audit_log (entity_type, entity_id, created_at desc);
create index audit_log_actor_idx  on audit_log (actor_id, created_at desc);

comment on table audit_log is
  'Append only. UPDATE and DELETE are revoked from every role including service_role, so an Edge Function cannot rewrite it either.';

create table app_config (
  key        text primary key,
  value      jsonb not null,
  description text,
  updated_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
select app.attach_updated_at('app_config');

-- Policy values the spec insists must not be hardcoded.
insert into app_config (key, value, description) values
  ('gst_rate_bps',              '1800',  'GST on services, basis points.'),
  ('invoice_rounding',          '"ceil"', 'ceil | half_up. D007; CGST §170 prefers half_up.'),
  ('cancellation_free_hours',   '2',     'Free cancellation window before the slot.'),
  ('cancellation_refund_inside_window_bps', '7500', 'Refund inside the window, before dispatch.'),
  ('cancellation_refund_en_route_bps',      '5000', 'Refund once the washer is en route.'),
  ('cancellation_refund_arrived_bps',       '0',    'Refund once the washer has arrived.'),
  ('ops_cancellation_wallet_credit_paise',  '10000','Goodwill credit when we cancel. ₹100.'),
  ('cod_max_paise',             '200000','COD unavailable above this. ₹2000.'),
  ('cod_block_after_no_shows',  '2',     'Block COD after this many customer no-shows.'),
  ('auto_assign_lead_minutes',  '90',    'Start dispatch this long before the slot.'),
  ('offer_window_seconds',      '45',    'How long a washer has to accept.'),
  ('offer_max_declines',        '3',     'Escalate to ops after this many declines.'),
  ('booking_lead_time_minutes', '60',    'Minimum notice for a bookable slot.'),
  ('geofence_radius_metres',    '150',   'Arrival check radius.'),
  ('geofence_max_accuracy_metres', '100','Reject a GPS fix worse than this rather than failing the washer.'),
  ('reschedule_free_limit',     '1',     'Free reschedules per booking. D008.'),
  ('washer_commission_bps',     '2500',  'Platform commission from a partner washer.'),
  ('location_retention_days',   '7',     'Washer location history retention.');
