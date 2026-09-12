-- Payments, refunds, ledgers, earnings, payouts and invoices.
--
-- No client role gets INSERT, UPDATE or DELETE on anything in this file. Money
-- moves only through SECURITY DEFINER functions and Edge Functions.

create table payments (
  id                 uuid primary key default gen_random_uuid(),
  booking_id         uuid not null references bookings(id) on delete restrict,
  provider           payment_provider not null,
  razorpay_order_id  text,
  razorpay_payment_id text,
  razorpay_signature text,
  amount_paise       bigint not null,
  status             payment_status not null default 'pending',
  method             text,
  -- Cash handed to a washer: who took it, and whether ops has reconciled it.
  collected_by       uuid references profiles(id) on delete set null,
  reconciled_at      timestamptz,
  raw_response       jsonb,
  idempotency_key    text not null,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),

  constraint payments_amount_positive check (amount_paise > 0),
  constraint payments_cash_has_collector
    check (provider <> 'cash' or collected_by is not null),
  constraint payments_online_has_order
    check (provider <> 'razorpay' or razorpay_order_id is not null)
);
create unique index payments_idempotency_key on payments (idempotency_key);
-- Webhooks retry and can arrive out of order; this is what makes replay safe.
create unique index payments_razorpay_payment_key
  on payments (razorpay_payment_id) where razorpay_payment_id is not null;
create index payments_booking_idx on payments (booking_id);
create index payments_cash_unreconciled_idx on payments (collected_by, created_at)
  where provider = 'cash' and reconciled_at is null;
select app.attach_updated_at('payments');

create table refunds (
  id                uuid primary key default gen_random_uuid(),
  payment_id        uuid not null references payments(id) on delete restrict,
  booking_id        uuid not null references bookings(id) on delete restrict,
  razorpay_refund_id text,
  amount_paise      bigint not null,
  reason            text not null,
  status            text not null default 'pending',
  initiated_by      uuid references profiles(id) on delete set null,
  idempotency_key   text not null,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),

  constraint refunds_amount_positive check (amount_paise > 0),
  constraint refunds_status_known
    check (status in ('pending','processing','processed','failed'))
);
create unique index refunds_idempotency_key on refunds (idempotency_key);
create unique index refunds_razorpay_key
  on refunds (razorpay_refund_id) where razorpay_refund_id is not null;
create index refunds_booking_idx on refunds (booking_id);
select app.attach_updated_at('refunds');

comment on table refunds is
  'A row is written in pending state BEFORE the Razorpay call, and updated from the webhook. A refund that crashes mid-call is therefore visible rather than lost.';

-- ---------------------------------------------------------------------------
-- Customer wallet — append only
-- ---------------------------------------------------------------------------

create table wallet_ledger (
  id                  uuid primary key default gen_random_uuid(),
  user_id             uuid not null references profiles(id) on delete restrict,
  booking_id          uuid references bookings(id) on delete set null,
  direction           ledger_direction not null,
  amount_paise        bigint not null,
  balance_after_paise bigint not null,
  reason              text not null,
  created_at          timestamptz not null default now(),

  constraint wallet_ledger_amount_positive check (amount_paise > 0),
  constraint wallet_ledger_balance_non_negative check (balance_after_paise >= 0)
);
create index wallet_ledger_user_idx on wallet_ledger (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Washer money
-- ---------------------------------------------------------------------------

-- Per-booking breakdown. Which columns are meaningful depends on supply_model,
-- which is snapshotted here so a washer converting between models never
-- rewrites history. See DECISIONS.md D010.
create table washer_earnings (
  id            uuid primary key default gen_random_uuid(),
  washer_id     uuid not null references washer_profiles(user_id) on delete restrict,
  booking_id    uuid not null references bookings(id) on delete restrict,
  supply_model  supply_model not null,

  gross_paise      bigint not null default 0,
  commission_paise bigint not null default 0,
  incentive_paise  bigint not null default 0,
  -- Partner model only: withheld by the platform as e-commerce operator.
  tcs_paise        bigint not null default 0,
  tds_194o_paise   bigint not null default 0,
  gst_on_commission_paise bigint not null default 0,
  net_paise        bigint not null,

  payout_id  uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint washer_earnings_non_negative check (
    gross_paise >= 0 and commission_paise >= 0 and incentive_paise >= 0
    and tcs_paise >= 0 and tds_194o_paise >= 0 and gst_on_commission_paise >= 0
  ),
  -- Withholding only ever applies to partners.
  constraint washer_earnings_withholding_only_for_partners check (
    supply_model = 'partner' or (tcs_paise = 0 and tds_194o_paise = 0)
  )
);
create unique index washer_earnings_booking_key on washer_earnings (booking_id);
create index washer_earnings_washer_idx on washer_earnings (washer_id, created_at desc);
create index washer_earnings_unpaid_idx on washer_earnings (washer_id)
  where payout_id is null;
select app.attach_updated_at('washer_earnings');

-- Append-only running account with each washer.
--
-- This is what makes cash-on-delivery solvable. When a washer collects ₹809 in
-- cash they are holding platform money and owe commission on it, so that job's
-- effect on their payout is NEGATIVE. A gross/commission/net table alone has
-- nowhere to express "the washer owes us", and the weekly payout run would be
-- wrong for every COD job.
create table washer_ledger (
  id                  uuid primary key default gen_random_uuid(),
  washer_id           uuid not null references washer_profiles(user_id) on delete restrict,
  booking_id          uuid references bookings(id) on delete set null,
  direction           ledger_direction not null,
  amount_paise        bigint not null,
  balance_after_paise bigint not null,
  reason              text not null,
  created_at          timestamptz not null default now(),

  constraint washer_ledger_amount_positive check (amount_paise > 0),
  constraint washer_ledger_reason_known check (reason in (
    'job_earning', 'incentive', 'commission', 'cash_collected',
    'tcs_withheld', 'tds_withheld', 'payout', 'adjustment', 'penalty'
  ))
);
create index washer_ledger_washer_idx on washer_ledger (washer_id, created_at desc);

comment on column washer_ledger.balance_after_paise is
  'Signed. Negative means the washer owes the platform, which is the normal state after collecting cash.';

create table payouts (
  id            uuid primary key default gen_random_uuid(),
  washer_id     uuid not null references washer_profiles(user_id) on delete restrict,
  period_start  date not null,
  period_end    date not null,
  amount_paise  bigint not null,
  provider      text,
  provider_payout_id text,
  status        payout_status not null default 'pending',
  utr           text,
  failure_reason text,
  processed_at  timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),

  constraint payouts_period_ordered check (period_end >= period_start),
  constraint payouts_amount_positive check (amount_paise > 0)
);
create unique index payouts_washer_period_key
  on payouts (washer_id, period_start, period_end);
create index payouts_status_idx on payouts (status, created_at);
select app.attach_updated_at('payouts');

alter table washer_earnings
  add constraint washer_earnings_payout_fk
  foreign key (payout_id) references payouts(id) on delete set null;

-- ---------------------------------------------------------------------------
-- Invoices
-- ---------------------------------------------------------------------------

-- Gapless serial allocation, per series per financial year.
--
-- A table counter rather than a Postgres SEQUENCE on purpose: a sequence does
-- not roll back, so an aborted transaction leaves a hole in the series. CGST
-- Rule 46 requires consecutive numbering and gaps are an audit finding.
create table invoice_series (
  series_code    text not null,
  financial_year text not null,
  last_number    integer not null default 0,
  primary key (series_code, financial_year),
  constraint invoice_series_fy_format check (financial_year ~ '^[0-9]{4}-[0-9]{2}$')
);

create or replace function app.next_invoice_number(
  p_series text,
  p_financial_year text
)
returns text
language plpgsql
as $$
declare
  n integer;
begin
  insert into public.invoice_series (series_code, financial_year, last_number)
       values (p_series, p_financial_year, 0)
  on conflict (series_code, financial_year) do nothing;

  update public.invoice_series
     set last_number = last_number + 1
   where series_code = p_series and financial_year = p_financial_year
  returning last_number into n;

  -- Rule 46 caps the whole identifier at 16 characters.
  return p_series || '/' || p_financial_year || '/' || lpad(n::text, 5, '0');
end;
$$;

create table invoices (
  id             uuid primary key default gen_random_uuid(),
  booking_id     uuid not null references bookings(id) on delete restrict,
  document_type  invoice_document_type not null default 'tax_invoice',
  invoice_number text not null,
  series_code    text not null,
  financial_year text not null,

  -- Supplier is the platform or the washer depending on supply model (D010).
  supplier_name  text not null,
  supplier_gstin text,
  supplier_address text,
  recipient_name text not null,
  recipient_gstin text,
  place_of_supply text not null,
  reverse_charge boolean not null default false,

  hsn_sac        text not null default '999713',
  taxable_paise  bigint not null,
  cgst_paise     bigint not null default 0,
  sgst_paise     bigint not null default 0,
  igst_paise     bigint not null default 0,
  round_off_paise bigint not null default 0,
  total_paise    bigint not null,

  -- Set when a credit note cancels this document.
  cancelled_by_invoice_id uuid references invoices(id) on delete set null,

  pdf_storage_path text,
  issued_at      timestamptz not null default now(),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),

  constraint invoices_amounts_non_negative check (
    taxable_paise >= 0 and cgst_paise >= 0 and sgst_paise >= 0
    and igst_paise >= 0 and total_paise >= 0
  ),
  -- Intra-state supplies split CGST/SGST; inter-state use IGST. Never both.
  constraint invoices_tax_split_coherent check (
    (igst_paise = 0) or (cgst_paise = 0 and sgst_paise = 0)
  ),
  constraint invoices_total_reconciles check (
    total_paise = taxable_paise + cgst_paise + sgst_paise + igst_paise
                + round_off_paise
  )
);
create unique index invoices_number_key on invoices (invoice_number);
create index invoices_booking_idx on invoices (booking_id);
create index invoices_fy_idx on invoices (financial_year, series_code, issued_at);
select app.attach_updated_at('invoices');

comment on table invoices is
  'Documents are never deleted or renumbered. A cancelled booking with an issued invoice gets a credit note (D011).';
