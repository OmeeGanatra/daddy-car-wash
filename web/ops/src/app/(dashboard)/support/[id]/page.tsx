import { notFound } from "next/navigation";
import { createSessionClient } from "@/lib/supabase/session-client";
import { replyToTicket, resolveTicket } from "@/lib/actions/ops";
import { ActionButton, ReasonAction } from "@/components/action-form";
import { Failure, Instant, PageHeader, RowLink, Status } from "@/components/ui";

/**
 * One conversation.
 *
 * The whole thread, oldest first, with the reply box at the bottom — the shape
 * every messaging app has, because it is the shape people already know how to
 * read.
 */

export const dynamic = "force-dynamic";

type Message = {
  id: string;
  sender_id: string;
  body: string;
  created_at: string;
  profiles: { full_name: string | null; role: string } | null;
};

export default async function TicketPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const supabase = await createSessionClient();

  const [ticketResult, messagesResult] = await Promise.all([
    supabase
      .from("support_tickets")
      .select(
        `id, subject, status, priority, category, created_at, resolved_at,
         bookings(id, booking_code),
         customer:profiles!support_tickets_user_id_fkey(id, full_name, phone)`,
      )
      .eq("id", id)
      .maybeSingle(),
    supabase
      .from("ticket_messages")
      .select("id, sender_id, body, created_at, profiles(full_name, role)")
      .eq("ticket_id", id)
      .order("created_at", { ascending: true }),
  ]);

  if (ticketResult.error) return <Failure message={ticketResult.error.message} />;
  if (!ticketResult.data) notFound();

  const ticket = ticketResult.data as unknown as {
    subject: string;
    status: string;
    priority: string;
    category: string;
    created_at: string;
    bookings: { id: string; booking_code: string } | null;
    customer: { id: string; full_name: string | null; phone: string } | null;
  };
  const messages = (messagesResult.data ?? []) as unknown as Message[];

  return (
    <div className="mx-auto max-w-3xl">
      <PageHeader
        title={ticket.subject}
        subtitle={
          <>
            {ticket.customer?.full_name ?? "Unknown"} · {ticket.customer?.phone}
            {ticket.bookings && (
              <>
                {" · "}
                <RowLink href={`/bookings/${ticket.bookings.id}`}>
                  {ticket.bookings.booking_code}
                </RowLink>
              </>
            )}
          </>
        }
        action={
          <div className="flex gap-2">
            <Status value={ticket.priority} />
            <Status value={ticket.status} />
          </div>
        }
      />

      {messagesResult.error ? (
        <Failure message={messagesResult.error.message} />
      ) : (
        <ol className="space-y-3">
          {messages.map((message) => {
            const fromUs = message.profiles?.role === "admin";
            return (
              <li
                key={message.id}
                className={`rounded-lg border p-3 ${
                  fromUs
                    ? "ml-8 border-sky-200 bg-sky-50 dark:border-sky-900 dark:bg-sky-950/30"
                    : "mr-8 border-warm-200 bg-white dark:border-navy-700 dark:bg-navy-800"
                }`}
              >
                <p className="whitespace-pre-wrap text-sm">{message.body}</p>
                <p className="mt-1 text-xs text-warm-500">
                  {message.profiles?.full_name ?? "Unknown"} ·{" "}
                  <Instant at={message.created_at} />
                </p>
              </li>
            );
          })}
        </ol>
      )}

      {ticket.status === "closed" ? (
        <p className="mt-6 text-sm text-warm-500">
          This ticket is closed. The customer cannot reply to it.
        </p>
      ) : (
        <div className="mt-6 space-y-4">
          <ReasonAction
            label="Reply"
            placeholder="Your reply. The customer sees this in their app."
            action={async (body) => {
              "use server";
              return replyToTicket(id, body);
            }}
          />

          <div className="flex flex-wrap gap-2 border-t border-warm-200 pt-4 dark:border-navy-700">
            <ActionButton
              label="Mark resolved"
              action={async () => {
                "use server";
                return resolveTicket(id, "resolved");
              }}
            />
            {/* Closing is separate from resolving, and confirmed, because a
                closed ticket cannot be replied to — the customer's only way
                back is to open a new one and repeat themselves. */}
            <ActionButton
              label="Close"
              tone="danger"
              confirm="Closing stops the customer replying. They would have to open a new ticket and explain again. Close anyway?"
              action={async () => {
                "use server";
                return resolveTicket(id, "closed");
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
