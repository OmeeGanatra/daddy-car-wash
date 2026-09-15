import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";

import { Failure, Instant, Money, Status } from "./ui";

/**
 * How the console writes the two things an operator reads off every screen.
 *
 * Rendered to a string rather than into a DOM: these are pure functions of
 * their props, and a browser environment would buy nothing but a slower suite.
 */
function render(node: React.ReactElement): string {
  // The markup carries React's comment separators between text nodes; they
  // tell a reader nothing about what the operator sees.
  return renderToStaticMarkup(node).replace(/<!-- -->/g, "");
}

function text(node: React.ReactElement): string {
  // Entities decoded as well as tags stripped: React escapes the quotes in a
  // Postgres error, and a browser shows them as quotes. A helper that claims
  // to be what the operator reads has to do the same.
  return render(node)
    .replace(/<[^>]+>/g, "")
    .replace(/&quot;/g, '"')
    .replace(/&#x27;|&#39;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&amp;/g, "&");
}

describe("money", () => {
  it("is written in rupees, grouped the Indian way", () => {
    // 12,34,567 rather than 1,234,567. An operator reconciling against a bank
    // statement is reading lakhs.
    expect(text(<Money paise={123456700} />)).toBe("₹12,34,567");
  });

  it("shows paise only when there are some", () => {
    // A column of ₹1,236.00 next to ₹927.00 is harder to scan than one of
    // whole rupees, and most totals are whole.
    expect(text(<Money paise={123600} />)).toBe("₹1,236");
    expect(text(<Money paise={123646} />)).toBe("₹1,236.46");
  });

  it("puts the sign before the symbol, not inside the number", () => {
    // "−₹309", never "₹-309".
    expect(text(<Money paise={-30900} />)).toBe("−₹309");
  });

  it("writes zero as zero", () => {
    expect(text(<Money paise={0} />)).toBe("₹0");
  });

  it("lines the digits up", () => {
    // Proportional digits in a money column make two equal amounts look
    // different lengths.
    expect(render(<Money paise={123600} />)).toContain("tabular-nums");
  });
});

describe("an instant", () => {
  // 2026-09-14T09:30:00Z is 15:00 IST the same day.
  const utc = "2026-09-14T09:30:00Z";

  it("is written in IST, because that is where ops sit", () => {
    // Rendering UTC would make every reader do the arithmetic, and some of
    // them would get it wrong on the question that matters: was this before
    // the slot?
    const written = text(<Instant at={utc} />);

    expect(written).toContain("3:00");
    expect(written).not.toContain("9:30");
  });

  it("can leave the date off when the column already says it", () => {
    const withDate = text(<Instant at={utc} />);
    const withoutDate = text(<Instant at={utc} withDate={false} />);

    expect(withoutDate.length).toBeLessThan(withDate.length);
    expect(withoutDate).toContain("3:00");
  });

  it("says so with a dash rather than printing an epoch", () => {
    // A null timestamp means "has not happened yet". Formatting it would
    // print 1 Jan 1970, which reads as data corruption; leaving the cell
    // blank reads as a rendering bug. A dash is the third thing.
    for (const missing of [null, undefined]) {
      expect(text(<Instant at={missing} />).trim()).toBe("—");
    }
  });
});

describe("a status", () => {
  it("is readable rather than a wire value", () => {
    expect(text(<Status value="washer_en_route" />)).toBe("washer en route");
  });

  it("still shows a status nobody has styled yet", () => {
    // A value added server-side must appear, in whatever tone, rather than
    // vanishing because the console has not been redeployed.
    expect(text(<Status value="some_new_state" />)).toBe("some new state");
  });
});

describe("a failure", () => {
  it("repeats what went wrong, so it can go in a ticket", () => {
    expect(text(<Failure message='relation "bookings" does not exist' />))
      .toContain('relation "bookings" does not exist');
  });

  it("says something even when the error did not", () => {
    // Seen once on the first request after a deploy restarted the database:
    // a red box with no text in it, which tells an operator neither what
    // broke nor what to report.
    for (const empty of ["", "   "]) {
      const written = text(<Failure message={empty} />);
      expect(written).toContain("Could not load this.");
      expect(written).toContain("No detail came back");
    }
  });

  it("is announced, not just coloured", () => {
    // Red on its own is invisible to a screen reader and to an operator who
    // does not distinguish it.
    expect(render(<Failure message="boom" />)).toContain('role="alert"');
  });
});
