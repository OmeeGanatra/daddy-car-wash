-- Hindi display names on the quote the client reads.
--
-- Only `public.quote_booking` changes. `app.quote_booking` is the pricing
-- implementation and `create_booking` calls it inside the insert transaction
-- (D027); a translation has nothing to do with what anybody is charged, and
-- touching that function to add one would put a display concern inside the
-- thing that must not drift. So the wrapper — which exists precisely because
-- it is the client boundary — attaches the names on the way out.
--
-- The English keys are untouched and the `_hi` ones are null when there is no
-- translation, so a reader that does not know about them behaves exactly as
-- before.

create or replace function public.quote_booking(
  p_service_id      uuid,
  p_vehicle_id      uuid,
  p_address_id      uuid,
  p_addon_ids       uuid[],
  p_scheduled_start timestamptz,
  p_coupon_code     text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_user  uuid := app.current_user_id();
  v_quote jsonb;
  v_addons jsonb;
begin
  if v_user is null then
    raise exception 'Not signed in' using errcode = 'insufficient_privilege';
  end if;

  v_quote := app.quote_booking(
    v_user, p_service_id, p_vehicle_id, p_address_id,
    p_addon_ids, p_scheduled_start, p_coupon_code
  );

  -- Add-on lines keep their order and their amounts; only a `label_hi` is
  -- added beside each `label`. jsonb_agg over the array with ordinality
  -- rather than a rewrite, so a line whose add-on has since been deleted
  -- still comes through with the label the quote computed.
  select jsonb_agg(
           line || jsonb_build_object('label_hi', a.name_hi)
           order by ordinality
         )
    into v_addons
    from jsonb_array_elements(v_quote -> 'addons')
           with ordinality as e(line, ordinality)
    left join public.addons a on a.id = (e.line ->> 'addon_id')::uuid;

  return v_quote
    || jsonb_build_object(
         'service_name_hi',
         (select s.name_hi from public.services s where s.id = p_service_id),
         'zone_name_hi',
         (select z.name_hi from public.zones z
           where z.id = (v_quote ->> 'zone_id')::uuid),
         'addons', coalesce(v_addons, v_quote -> 'addons')
       );
end;
$$;

comment on function public.quote_booking is
  'The client boundary for pricing. Delegates every figure to app.quote_booking and attaches Hindi display names, which are null when untranslated.';
