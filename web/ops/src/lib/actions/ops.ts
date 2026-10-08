"use server";

import { revalidatePath } from "next/cache";
import { describeDispatch } from "@/lib/actions/dispatch-outcome";
import { createSessionClient } from "@/lib/supabase/session-client";

/**
 * Every mutation the console makes.
 *
 * All of them are RPCs, never table writes: the rules about who may assign a
 * washer, what a rejection needs and which config keys exist live in Postgres
 * where they can be tested, not in a form handler where they can be forgotten.
 *
 * The return shape is deliberately a result rather than a throw. A server
 * action that throws renders the error boundary and loses the page the
 * operator was working on; one that returns tells them what happened and
 * leaves everything else where it was.
 */

/**
 * `note` is for an action that ran, was audited, and still did not do what the
 * operator wanted — dispatch finding nobody to ask, say. Distinct from `error`
 * because nothing went wrong, and distinct from a plain success because
 * "Done" would be a lie.
 */
export type ActionResult =
  | { ok: true; note?: string }
  | { ok: false; error: string };

async function call(
  fn: string,
  params: Record<string, unknown>,
  revalidate: string,
  describe?: (data: unknown) => string | null,
): Promise<ActionResult> {
  const supabase = await createSessionClient();
  const { data, error } = await supabase.rpc(fn, params);
  if (error) return { ok: false, error: error.message };
  revalidatePath(revalidate);
  const note = describe?.(data);
  return note ? { ok: true, note } : { ok: true };
}

export async function assignWasher(
  bookingId: string,
  washerId: string,
  reason: string,
): Promise<ActionResult> {
  return call(
    "ops_assign_washer",
    { p_booking_id: bookingId, p_washer_id: washerId, p_reason: reason },
    `/bookings/${bookingId}`,
  );
}

export async function unassignWasher(
  bookingId: string,
  reason: string,
): Promise<ActionResult> {
  return call(
    "ops_unassign_washer",
    { p_booking_id: bookingId, p_reason: reason },
    `/bookings/${bookingId}`,
  );
}

export async function dispatchBooking(
  bookingId: string,
): Promise<ActionResult> {
  return call(
    "ops_dispatch_booking",
    { p_booking_id: bookingId },
    "/dispatch",
    describeDispatch,
  );
}

export async function setWasherStatus(
  washerId: string,
  status: string,
  reason: string,
): Promise<ActionResult> {
  return call(
    "ops_set_washer_status",
    { p_washer_id: washerId, p_status: status, p_reason: reason },
    `/washers/${washerId}`,
  );
}

/**
 * Verify and approve in one step: active, identity verified by the admin doing
 * it, and areas and hours if the washer has none, so they are offered jobs
 * straight away. Setting the status alone left dispatch passing them over (D157).
 */
export async function approveWasher(washerId: string): Promise<ActionResult> {
  return call(
    "ops_approve_washer",
    { p_washer_id: washerId },
    `/washers/${washerId}`,
  );
}

export async function reviewDocument(
  documentId: string,
  approve: boolean,
  reason: string,
): Promise<ActionResult> {
  return call(
    "ops_review_document",
    { p_document_id: documentId, p_approve: approve, p_reason: reason },
    "/washers",
  );
}

export async function setConfig(
  key: string,
  value: string,
): Promise<ActionResult> {
  let parsed: unknown;
  try {
    parsed = JSON.parse(value);
  } catch {
    // Checked here so the operator is told which value is malformed, rather
    // than Postgres rejecting the whole statement with a parse error that
    // names no key.
    return { ok: false, error: `${key} must be valid JSON. Got: ${value}` };
  }
  return call("ops_set_config", { p_key: key, p_value: parsed }, "/config");
}

export async function replyToTicket(
  ticketId: string,
  body: string,
): Promise<ActionResult> {
  return call(
    "reply_to_ticket",
    { p_ticket_id: ticketId, p_body: body },
    `/support/${ticketId}`,
  );
}

export async function resolveTicket(
  ticketId: string,
  status: string,
): Promise<ActionResult> {
  return call(
    "ops_resolve_ticket",
    { p_ticket_id: ticketId, p_status: status },
    `/support/${ticketId}`,
  );
}
