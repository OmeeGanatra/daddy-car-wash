-- Enum types.
--
-- These mirror the Dart enums in packages/dcw_core/lib/src/enums exactly, and
-- booking_status mirrors BookingStateMachine. The pgTAP suite asserts the two
-- sets match, so adding a value on one side without the other fails CI.

create type booking_status as enum (
  'draft',
  'pending_payment',
  'confirmed',
  'assigned',
  'washer_en_route',
  'washer_arrived',
  'in_progress',
  'completed',
  'closed',
  'cancelled_by_customer',
  'cancelled_by_ops',
  'no_show_customer',
  'no_show_washer',
  'failed_payment',
  'disputed'
);

create type user_role       as enum ('customer', 'washer', 'admin');
create type user_status     as enum ('active', 'suspended', 'deleted');
create type vehicle_class   as enum ('hatchback', 'sedan', 'suv', 'luxury', 'bike');
create type payment_mode    as enum ('online', 'cod');

create type payment_status as enum (
  'pending', 'authorized', 'paid', 'refunded', 'partially_refunded', 'failed'
);

create type payment_provider as enum ('razorpay', 'cash');

-- How a washer is engaged. Decides supplier of record, and therefore how GST,
-- TCS §52 and TDS §194-O apply. See DECISIONS.md D010.
create type supply_model as enum ('employee', 'partner');

-- Snapshotted onto every booking so a washer changing engagement type can
-- never retroactively alter an already-issued invoice.
create type supplier_of_record as enum ('platform', 'washer');
create type gst_treatment as enum (
  'platform_supply',  -- employee model: DCW invoices the full value
  'eco_9_5',          -- §9(5): operator pays GST on the washer's behalf
  'eco_tcs'           -- washer supplies; operator withholds TCS and TDS
);

create type washer_status as enum (
  'applied', 'under_review', 'active', 'paused', 'blocked'
);

create type kyc_status    as enum ('pending', 'submitted', 'verified', 'rejected');
create type doc_status    as enum ('pending', 'approved', 'rejected');
create type washer_vehicle_type as enum ('bike', 'scooter', 'van');

create type photo_phase   as enum ('before', 'after', 'damage');
create type photo_angle   as enum ('front', 'rear', 'left', 'right', 'interior', 'other');

create type ledger_direction as enum ('credit', 'debit');
create type coupon_type      as enum ('flat', 'percent');

create type invoice_document_type as enum (
  'tax_invoice',        -- platform is supplier of record
  'eco_supply_invoice', -- issued on the washer's behalf
  'commission_invoice', -- platform invoices the washer for commission
  'credit_note'         -- cancels a previously issued document
);

create type payout_status as enum (
  'pending', 'processing', 'processed', 'reversed', 'failed'
);

create type offer_status as enum (
  'offered', 'accepted', 'declined', 'expired', 'superseded'
);

create type notification_channel as enum ('push', 'sms', 'whatsapp', 'email');
create type notification_status  as enum ('queued', 'sent', 'delivered', 'failed');

create type ticket_status   as enum ('open', 'pending', 'resolved', 'closed');
create type ticket_priority as enum ('low', 'normal', 'high', 'urgent');

create type job_status as enum ('pending', 'running', 'succeeded', 'failed', 'dead');
