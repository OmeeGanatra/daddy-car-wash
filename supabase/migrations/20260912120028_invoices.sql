-- Issuing invoices.
--
-- CGST Rule 46 requires a consecutive serial per series per financial year,
-- and gaps are an audit finding. Numbers therefore come from a table counter
-- allocated inside the issuing transaction: a Postgres SEQUENCE does not roll
-- back, so an aborted transaction would leave a hole.
--
-- Documents are never deleted or renumbered. A cancelled booking that already
-- has an invoice gets a credit note. See DECISIONS.md D011.

-- India's financial year runs April to March, so the 2026-27 year covers
-- April 2026 through March 2027.
create or replace function app.financial_year(p_at timestamptz default now())
returns text
language sql
immutable
as $$
  select case
    when extract(month from (p_at at time zone 'Asia/Kolkata')) >= 4
    then to_char(p_at at time zone 'Asia/Kolkata', 'YYYY') || '-' ||
         to_char((p_at at time zone 'Asia/Kolkata') + interval '1 year', 'YY')
    else to_char((p_at at time zone 'Asia/Kolkata') - interval '1 year', 'YYYY')
         || '-' || to_char(p_at at time zone 'Asia/Kolkata', 'YY')
  end
$$;

comment on function app.financial_year(timestamptz) is
  'India''s FY runs April to March. A calendar year here would put April invoices in the wrong series.';

-- Issues the customer's tax invoice for a booking.
create or replace function app.issue_invoice(p_booking_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_booking   record;
  v_customer  record;
  v_fy        text;
  v_number    text;
  v_invoice   record;
  v_half_gst  bigint;
  v_supplier_name text;
  v_supplier_gstin text;
begin
  select b.* into v_booking
    from public.bookings b where b.id = p_booking_id for update;
  if not found then
    raise exception 'Booking not found' using errcode = 'no_data_found';
  end if;

  if v_booking.status not in ('completed', 'closed') then
    raise exception 'An invoice is issued on completion, not before'
      using errcode = 'check_violation';
  end if;

  -- Idempotent: a retried job must not burn a second serial, which would
  -- leave the first one unaccounted for.
  select i.* into v_invoice
    from public.invoices i
   where i.booking_id = p_booking_id
     and i.document_type = 'tax_invoice';
  if found then
    return jsonb_build_object(
      'invoice_id', v_invoice.id,
      'invoice_number', v_invoice.invoice_number,
      'was_new', false
    );
  end if;

  select p.full_name, p.email into v_customer
    from public.profiles p where p.id = v_booking.customer_id;

  -- Who the supplier is depends on the booking's snapshotted tax posture,
  -- not on the washer's current engagement type. See D010.
  if v_booking.supplier_of_record = 'platform' then
    v_supplier_name := coalesce(
      (select value #>> '{}' from public.app_config where key = 'legal_name'),
      'Daddy Car Wash');
    v_supplier_gstin :=
      (select value #>> '{}' from public.app_config where key = 'gstin');
  else
    select coalesce(p.full_name, 'Washer'), w.gstin
      into v_supplier_name, v_supplier_gstin
      from public.washer_profiles w
      join public.profiles p on p.id = w.user_id
     where w.user_id = v_booking.washer_id;
  end if;

  v_fy := app.financial_year();
  v_number := app.next_invoice_number('DCW', v_fy);

  -- Intra-state supply splits GST evenly into CGST and SGST. Every booking is
  -- performed at the customer's address in Maharashtra, so IGST never arises
  -- while we operate in one state — but the split is computed rather than
  -- assumed, so the remainder lands somewhere deterministic.
  v_half_gst := v_booking.gst_paise / 2;

  insert into public.invoices (
    booking_id, document_type, invoice_number, series_code, financial_year,
    supplier_name, supplier_gstin, recipient_name, place_of_supply,
    hsn_sac, taxable_paise, cgst_paise, sgst_paise, igst_paise,
    round_off_paise, total_paise
  ) values (
    p_booking_id, 'tax_invoice', v_number, 'DCW', v_fy,
    v_supplier_name, v_supplier_gstin,
    coalesce(v_customer.full_name, 'Customer'), '27',
    v_booking.sac_code, v_booking.subtotal_paise,
    v_half_gst, v_booking.gst_paise - v_half_gst, 0,
    v_booking.round_off_paise, v_booking.total_paise
  )
  returning * into v_invoice;

  return jsonb_build_object(
    'invoice_id', v_invoice.id,
    'invoice_number', v_invoice.invoice_number,
    'was_new', true
  );
end;
$$;

-- Cancels an issued invoice with a credit note, never by deleting it.
create or replace function app.issue_credit_note(
  p_booking_id uuid,
  p_amount_paise bigint,
  p_reason text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_original record;
  v_fy       text;
  v_number   text;
  v_note     record;
  v_half_gst bigint;
  v_gst      bigint;
  v_taxable  bigint;
begin
  select i.* into v_original
    from public.invoices i
   where i.booking_id = p_booking_id and i.document_type = 'tax_invoice';
  if not found then
    raise exception 'No invoice to credit' using errcode = 'no_data_found';
  end if;

  if v_original.cancelled_by_invoice_id is not null then
    return jsonb_build_object(
      'credit_note_id', v_original.cancelled_by_invoice_id,
      'was_new', false
    );
  end if;

  -- The credit carries tax in the same proportion as the original, so a
  -- partial refund does not silently return the full GST.
  v_taxable := app.scale_bps(
    p_amount_paise,
    -- Cast: the ratio is computed in bigint, and scale_bps takes basis points
    -- as an integer.
    (case when v_original.total_paise = 0 then 0
          else (v_original.taxable_paise * 10000) / v_original.total_paise
     end)::integer
  );
  v_gst := p_amount_paise - v_taxable;
  v_half_gst := v_gst / 2;

  v_fy := app.financial_year();
  v_number := app.next_invoice_number('DCWCN', v_fy);

  insert into public.invoices (
    booking_id, document_type, invoice_number, series_code, financial_year,
    supplier_name, supplier_gstin, recipient_name, place_of_supply,
    hsn_sac, taxable_paise, cgst_paise, sgst_paise, igst_paise, total_paise
  ) values (
    p_booking_id, 'credit_note', v_number, 'DCWCN', v_fy,
    v_original.supplier_name, v_original.supplier_gstin,
    v_original.recipient_name, v_original.place_of_supply,
    v_original.hsn_sac, v_taxable, v_half_gst, v_gst - v_half_gst, 0,
    p_amount_paise
  )
  returning * into v_note;

  update public.invoices
     set cancelled_by_invoice_id = v_note.id
   where id = v_original.id;

  return jsonb_build_object(
    'credit_note_id', v_note.id,
    'invoice_number', v_note.invoice_number,
    'was_new', true
  );
end;
$$;

revoke execute on function app.issue_invoice(uuid) from anon, authenticated;
revoke execute on function app.issue_credit_note(uuid, bigint, text)
  from anon, authenticated;

insert into app_config (key, value, description) values
  ('legal_name', '"Daddy Car Wash Private Limited"',
   'Supplier name printed on invoices.'),
  ('gstin', 'null',
   'Our GSTIN. Null until registration completes; invoices show it once set.')
on conflict (key) do nothing;
