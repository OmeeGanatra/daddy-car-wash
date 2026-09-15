import { describe, expect, it } from "vitest";

import { describeDispatch } from "./dispatch-outcome";

/**
 * The dispatch button used to say "Done" whether or not anybody was offered
 * the job. `ops_dispatch_booking` returns `{offer_id: null}` in that case and
 * the console threw the return value away — so an operator cleared the row off
 * their screen and nobody was coming.
 */
describe("what dispatch did", () => {
  it("says nothing when an offer actually went out", () => {
    // Nothing to add: "Done" is the truth, and a note would be noise on the
    // one path that worked.
    expect(describeDispatch({ offer_id: "0f6a…" })).toBeNull();
  });

  it("says so when the chain had nobody left to ask", () => {
    const note = describeDispatch({ offer_id: null });

    expect(note).not.toBeNull();
    expect(note).toMatch(/nobody was offered/i);
    // And what to do about it, because the booking is still unassigned.
    expect(note).toMatch(/by hand|widen/i);
  });

  it("does not trust the shape it is handed", () => {
    // A server action's return crosses a serialisation boundary. Treating an
    // unreadable answer as success is the failure this whole function exists
    // to prevent, so anything unrecognisable is reported rather than assumed.
    for (const odd of [null, undefined, {}, "offer_id", 42, []]) {
      expect(describeDispatch(odd)).not.toBeNull();
    }
  });
});
