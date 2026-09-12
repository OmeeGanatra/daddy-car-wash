-- Invoicing.
--
-- CGST Rule 46 requires consecutive numbering per series per financial year.
-- Gaps are an audit finding, so the numbering is tested directly.

begin;
select plan(17);

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('bc000000-0000-4000-8000-000000000001'::uuid, 'fb_inv_customer_00000',
   '+919876500081', 'Invoice Customer', 'customer');
insert into zones (id, name, boundary) values
  ('bc100000-0000-4000-8000-000000000001'::uuid, 'Inv Zone',
   st_geomfromtext('MULTIPOLYGON(((30.0 3.0,30.1 3.0,30.1 3.1,30.0 3.1,30.0 3.0)))', 4326)::geography);
insert into addresses (id, user_id, line1, city, state, pincode, location)
values ('bc200000-0000-4000-8000-000000000001'::uuid,
  'bc000000-0000-4000-8000-000000000001'::uuid, '1 Road', 'T', 'MH', '400001',
  st_point(30.05, 3.05)::geography);
insert into vehicles (id, user_id, make, model, registration_no, vehicle_class)
values ('bc300000-0000-4000-8000-000000000001'::uuid,
  'bc000000-0000-4000-8000-000000000001'::uuid, 'H', 'C', 'MH88AB8888', 'sedan');
insert into service_categories (id, name, slug) values
  ('bc400000-0000-4000-8000-000000000001'::uuid, 'Inv', 'inv-cat');
insert into services (id, category_id, name, slug, duration_minutes) values
  ('bc500000-0000-4000-8000-000000000001'::uuid,
   'bc400000-0000-4000-8000-000000000001'::uuid, 'Inv Wash', 'inv-wash', 45);

create function pg_temp.mk(st booking_status default 'completed')
returns uuid language plpgsql as $$
declare v_id uuid;
begin
  insert into bookings (
    customer_id, vehicle_id, address_id, zone_id, service_id,
    scheduled_start, scheduled_end, status,
    base_price_paise, subtotal_paise, gst_paise, round_off_paise, total_paise
  ) values (
    'bc000000-0000-4000-8000-000000000001'::uuid,
    'bc300000-0000-4000-8000-000000000001'::uuid,
    'bc200000-0000-4000-8000-000000000001'::uuid,
    'bc100000-0000-4000-8000-000000000001'::uuid,
    'bc500000-0000-4000-8000-000000000001'::uuid,
    now() - interval '1 day', now() - interval '23 hours', st,
    104700, 104700, 18846, 54, 123600
  ) returning id into v_id;
  return v_id;
end $$;

-- ===========================================================================
-- The financial year
-- ===========================================================================
select is(app.financial_year('2026-04-01T06:00:00Z'::timestamptz), '2026-27',
  'April starts a new financial year');
select is(app.financial_year('2027-03-31T06:00:00Z'::timestamptz), '2026-27',
  'March is still the previous one');
select is(app.financial_year('2026-03-31T06:00:00Z'::timestamptz), '2025-26',
  'and the March before that is the year before — a calendar year here would '
  'file April invoices under the wrong series');

-- ===========================================================================
-- Issuing
-- ===========================================================================
create temp table b as select pg_temp.mk() as id;

create temp table first_invoice as
select app.issue_invoice((select id from b)) as r;

select is((select (r ->> 'was_new')::boolean from first_invoice), true,
  'an invoice is issued for a completed booking');

select ok(
  (select r ->> 'invoice_number' from first_invoice) like 'DCW/%',
  'numbered in the DCW series'
);

select is(
  (select taxable_paise from invoices where booking_id = (select id from b)),
  104700::bigint, 'the taxable value is the booking subtotal');

select is(
  (select cgst_paise + sgst_paise from invoices
    where booking_id = (select id from b)),
  18846::bigint, 'CGST and SGST together equal the GST charged');

select ok(
  (select abs(cgst_paise - sgst_paise) <= 1 from invoices
    where booking_id = (select id from b)),
  'split evenly, with any odd paisa landing deterministically'
);

select is(
  (select igst_paise from invoices where booking_id = (select id from b)),
  0::bigint, 'IGST is zero for an intra-state supply');

select ok(
  (select total_paise = taxable_paise + cgst_paise + sgst_paise + igst_paise
                      + round_off_paise
     from invoices where booking_id = (select id from b)),
  'and the document reconciles against its own lines'
);

-- ===========================================================================
-- Numbering
-- ===========================================================================
select is(
  (app.issue_invoice((select id from b)) ->> 'was_new')::boolean,
  false, 'a retried issue does not burn a second serial');

select is(
  (select count(*)::int from invoices where booking_id = (select id from b)),
  1, 'and does not create a second document');

-- Consecutive, with no gaps.
create temp table more as
select app.issue_invoice(pg_temp.mk()) ->> 'invoice_number' as n
  from generate_series(1, 3);

select is(
  (select count(distinct n)::int from more), 3,
  'each invoice gets its own number');

select is(
  (select max(last_number) from invoice_series where series_code = 'DCW'),
  4, 'the counter advanced exactly once per document — no gaps (Rule 46)');

-- ===========================================================================
-- Credit notes
-- ===========================================================================
select is(
  (app.issue_credit_note((select id from b), 123600, 'cancelled')
    ->> 'was_new')::boolean,
  true, 'a cancelled booking gets a credit note');

select ok(
  (select cancelled_by_invoice_id is not null from invoices
    where booking_id = (select id from b)
      and document_type = 'tax_invoice'),
  'which points back at the invoice it cancels, rather than deleting it'
);

-- ===========================================================================
-- What must not be invoiced
-- ===========================================================================
select throws_ok(
  format($$ select app.issue_invoice(%L) $$, pg_temp.mk('confirmed')),
  '23514', null,
  'an invoice is issued on completion, not on booking'
);

select * from finish();
rollback;
