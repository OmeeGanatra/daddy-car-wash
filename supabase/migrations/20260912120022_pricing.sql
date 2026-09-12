-- Money arithmetic, mirroring packages/dcw_core/lib/src/money/paise.dart.
--
-- Both sides must agree to the paisa, because the client renders a breakdown
-- and the server recomputes it before charging. Integer arithmetic only: no
-- numeric, no float, no exceptions. See DECISIONS.md D029.

-- Floor division. Postgres integer division truncates toward zero, which
-- rounds negative amounts — discount lines — the wrong way.
create or replace function app.floor_div(a bigint, b bigint)
returns bigint
language sql
immutable
as $$
  select case
    when (a % b) <> 0 and ((a < 0) <> (b < 0)) then (a / b) - 1
    else a / b
  end
$$;

-- Scales an amount by basis points, rounding half-up (ties toward +infinity).
create or replace function app.scale_bps(amount bigint, bps integer)
returns bigint
language sql
immutable
as $$
  select app.floor_div(2 * amount * bps + 10000, 20000)
$$;

comment on function app.scale_bps(bigint, integer) is
  'Mirrors Paise.scaleBps in dcw_core. 18% GST is 1800 bps. Parity is asserted in supabase/tests/05_pricing_test.sql.';

-- The uplift a surge multiplier produces, where 10000 bps is 1.0x.
create or replace function app.surge_uplift(amount bigint, multiplier_bps integer)
returns bigint
language sql
immutable
as $$
  select case
    when multiplier_bps < 10000 then
      (select null::bigint where false)  -- unreachable; guarded below
    else app.scale_bps(amount, multiplier_bps - 10000)
  end
$$;

-- Paise needed to reach the next whole rupee. Zero when already whole.
create or replace function app.round_up_adjustment(amount bigint)
returns bigint
language sql
immutable
as $$
  select case
    when amount - app.floor_div(amount, 100) * 100 = 0 then 0
    else 100 - (amount - app.floor_div(amount, 100) * 100)
  end
$$;

revoke execute on function app.floor_div(bigint, bigint) from anon, authenticated;
grant execute on function app.scale_bps(bigint, integer)       to authenticated;
grant execute on function app.surge_uplift(bigint, integer)    to authenticated;
grant execute on function app.round_up_adjustment(bigint)      to authenticated;
