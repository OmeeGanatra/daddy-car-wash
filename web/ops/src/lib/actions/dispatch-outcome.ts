/**
 * What `ops_dispatch_booking` actually did.
 *
 * It returns `{offer_id: null}` when the chain had nobody left to ask — not an
 * error, and audited as `dispatch.exhausted`, but also not what the operator
 * pressed the button for. `app.offer_next` puts it plainly: "Silently failing
 * here would be worse: a customer has paid and nobody is coming."
 *
 * Its own module so it can be tested without importing a "use server" file,
 * which would drag `next/cache` and a Supabase session into the test.
 */
export function describeDispatch(data: unknown): string | null {
  const offerId =
    typeof data === "object" && data !== null && "offer_id" in data
      ? (data as { offer_id: unknown }).offer_id
      : undefined;

  if (offerId) return null;
  return (
    "Nobody was offered it — every eligible washer has already been asked, " +
    "or none is available for that slot. Assign by hand or widen the zone."
  );
}
