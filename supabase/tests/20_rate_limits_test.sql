-- Rate limiting.
--
-- The property that matters is that a burst cannot slip through. Everything
-- else — the retry hint, the pruning — is comfort.

begin;
select plan(14);

-- ===========================================================================
-- Counting
-- ===========================================================================

select is(
  (app.check_rate_limit('test', 'u1', 3) ->> 'allowed')::boolean, true,
  'the first request is allowed');

select is((app.check_rate_limit('test', 'u1', 3) ->> 'count')::integer, 2,
  'the second is counted');

select is((app.check_rate_limit('test', 'u1', 3) ->> 'allowed')::boolean, true,
  'the third is still inside the limit');

select is((app.check_rate_limit('test', 'u1', 3) ->> 'allowed')::boolean, false,
  'the fourth is refused');

select ok(
  (app.check_rate_limit('test', 'u1', 3) ->> 'retry_after_seconds')::integer > 0,
  'and is told how long to wait, so a well-behaved client waits exactly long '
  'enough rather than guessing');

-- ===========================================================================
-- Keys are independent
-- ===========================================================================

select is((app.check_rate_limit('test', 'u2', 3) ->> 'allowed')::boolean, true,
  'a different subject has their own budget');

select is((app.check_rate_limit('other', 'u1', 3) ->> 'allowed')::boolean, true,
  'and so does the same subject on a different endpoint — one function''s '
  'traffic must not exhaust another''s');

-- ===========================================================================
-- The hit is recorded before it is judged
-- ===========================================================================

-- Counting first and inserting after would let two concurrent requests both
-- see room below the limit and both proceed, which is exactly the burst this
-- exists to stop. Asserted by the refused call still being counted.
select is(
  (select count(*)::integer from rate_limit_hits
    where bucket = 'test' and subject = 'u1'),
  5, 'a refused request is still recorded');

select is(
  (app.check_rate_limit('test', 'u1', 3) ->> 'count')::integer, 6,
  'so repeated attempts push the window further out rather than idling at the '
  'limit');

-- ===========================================================================
-- The window
-- ===========================================================================

select is(
  (app.check_rate_limit('windowed', 'u3', 1, interval '1 second')
     ->> 'allowed')::boolean,
  true, 'a short window allows the first');

select is(
  (app.check_rate_limit('windowed', 'u3', 1, interval '1 second')
     ->> 'allowed')::boolean,
  false, 'and refuses the second inside it');

-- Age the hits out rather than sleeping.
update rate_limit_hits set hit_at = hit_at - interval '10 seconds'
 where bucket = 'windowed';

select is(
  (app.check_rate_limit('windowed', 'u3', 1, interval '1 second')
     ->> 'allowed')::boolean,
  true, 'once the window has passed, the budget is back');

-- ===========================================================================
-- Anonymity is not an exemption
-- ===========================================================================

select is(
  (app.check_rate_limit('test', '', 1) ->> 'allowed')::boolean, true,
  'a caller with no identifier is keyed rather than waved through');

select is(
  (app.check_rate_limit('test', '', 1) ->> 'allowed')::boolean, false,
  'and shares one crowded bucket with every other — otherwise omitting the '
  'header the limiter keys on would make it optional');

select * from finish();
rollback;
