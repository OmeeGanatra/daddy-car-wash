import Link from "next/link";

/**
 * The console's shared furniture.
 *
 * Deliberately small and unstyled-by-default. An ops console earns its keep by
 * showing a lot of true information densely; a component library that makes
 * everything a card with 24px of padding fits four rows on a screen.
 */

export function PageHeader({
  title,
  subtitle,
  action,
}: {
  title: string;
  subtitle?: React.ReactNode;
  action?: React.ReactNode;
}) {
  return (
    <div className="mb-6 flex items-start justify-between gap-4">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">{title}</h1>
        {subtitle && (
          <p className="mt-1 text-sm text-warm-600 dark:text-navy-200">
            {subtitle}
          </p>
        )}
      </div>
      {action}
    </div>
  );
}

/** Money, always from paise. Never a float, never a rupee input. */
export function Money({ paise }: { paise: number }) {
  const rupees = Math.abs(paise) / 100;
  return (
    <span className="tabular-nums">
      {paise < 0 ? "−" : ""}₹
      {rupees.toLocaleString("en-IN", {
        minimumFractionDigits: rupees % 1 === 0 ? 0 : 2,
        maximumFractionDigits: 2,
      })}
    </span>
  );
}

/**
 * An instant, in IST.
 *
 * Ops sit in India and every operational question — "was that before the
 * slot?" — is asked in local time. Rendering UTC would make every reader do
 * the arithmetic, and some of them would get it wrong.
 */
export function Instant({
  at,
  withDate = true,
}: {
  at: string | null | undefined;
  withDate?: boolean;
}) {
  if (!at) return <span className="text-warm-400">—</span>;
  const date = new Date(at);
  return (
    <time dateTime={at} className="tabular-nums">
      {date.toLocaleString("en-IN", {
        timeZone: "Asia/Kolkata",
        day: withDate ? "2-digit" : undefined,
        month: withDate ? "short" : undefined,
        hour: "2-digit",
        minute: "2-digit",
        hour12: true,
      })}
    </time>
  );
}

const STATUS_TONE: Record<string, string> = {
  completed: "bg-emerald-100 text-emerald-800 dark:bg-emerald-900/40 dark:text-emerald-200",
  closed: "bg-emerald-100 text-emerald-800 dark:bg-emerald-900/40 dark:text-emerald-200",
  in_progress: "bg-sky-100 text-sky-800 dark:bg-sky-900/40 dark:text-sky-200",
  washer_arrived: "bg-sky-100 text-sky-800 dark:bg-sky-900/40 dark:text-sky-200",
  washer_en_route: "bg-sky-100 text-sky-800 dark:bg-sky-900/40 dark:text-sky-200",
  assigned: "bg-indigo-100 text-indigo-800 dark:bg-indigo-900/40 dark:text-indigo-200",
  confirmed: "bg-indigo-100 text-indigo-800 dark:bg-indigo-900/40 dark:text-indigo-200",
  pending_payment: "bg-amber-100 text-amber-900 dark:bg-amber-900/40 dark:text-amber-200",
  disputed: "bg-amber-100 text-amber-900 dark:bg-amber-900/40 dark:text-amber-200",
};

/**
 * A status, as a word first.
 *
 * The colour is a second channel, never the only one: an ops console read at
 * speed under fluorescent light by someone who may be colour blind has to work
 * from the text.
 */
export function Status({ value }: { value: string }) {
  const tone =
    STATUS_TONE[value] ??
    "bg-rose-100 text-rose-800 dark:bg-rose-900/40 dark:text-rose-200";
  return (
    <span
      className={`inline-block whitespace-nowrap rounded px-1.5 py-0.5 text-xs font-medium ${tone}`}
    >
      {value.replaceAll("_", " ")}
    </span>
  );
}

export function Empty({ children }: { children: React.ReactNode }) {
  return (
    <div className="rounded-lg border border-dashed border-warm-300 p-8 text-center text-sm text-warm-600 dark:border-navy-600 dark:text-navy-200">
      {children}
    </div>
  );
}

/**
 * A failure, stated plainly.
 *
 * Ops consoles that render an error as an empty table teach their users that
 * the business had no bookings today.
 *
 * An empty message gets a fallback rather than an empty line. Not every
 * failure arrives as a PostgrestError with something to say — a dropped
 * connection during a deploy produced a red box with no text in it, which
 * tells an operator neither what broke nor what to put in the ticket.
 */
export function Failure({ message }: { message: string }) {
  const detail = message.trim() || "No detail came back with the error.";
  return (
    <div
      role="alert"
      className="rounded-lg border border-rose-300 bg-rose-50 p-4 text-sm text-rose-900 dark:border-rose-800 dark:bg-rose-950/40 dark:text-rose-200"
    >
      <p className="font-semibold">Could not load this.</p>
      <p className="mt-1 font-mono text-xs">{detail}</p>
    </div>
  );
}

export function Table({ children }: { children: React.ReactNode }) {
  return (
    <div className="overflow-x-auto rounded-lg border border-warm-200 dark:border-navy-700">
      <table className="w-full text-sm">{children}</table>
    </div>
  );
}

export function Th({
  children,
  align = "left",
}: {
  children?: React.ReactNode;
  align?: "left" | "right";
}) {
  return (
    <th
      scope="col"
      className={`whitespace-nowrap border-b border-warm-200 bg-warm-100 px-3 py-2 text-xs font-semibold uppercase tracking-wide text-warm-600 dark:border-navy-700 dark:bg-navy-800 dark:text-navy-200 ${
        align === "right" ? "text-right" : "text-left"
      }`}
    >
      {children}
    </th>
  );
}

export function Td({
  children,
  align = "left",
}: {
  children?: React.ReactNode;
  align?: "left" | "right";
}) {
  return (
    <td
      className={`border-b border-warm-100 px-3 py-2 align-top dark:border-navy-800 ${
        align === "right" ? "text-right tabular-nums" : ""
      }`}
    >
      {children}
    </td>
  );
}

export function RowLink({
  href,
  children,
}: {
  href: string;
  children: React.ReactNode;
}) {
  return (
    <Link href={href} className="font-medium text-sky-700 hover:underline dark:text-cyan-400">
      {children}
    </Link>
  );
}
