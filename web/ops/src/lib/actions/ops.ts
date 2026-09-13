"use server";

import { revalidatePath } from "next/cache";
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

export type ActionResult = { ok: true } | { ok: false; error: string };

async function call(
  fn: string,
  params: Record<string, unknown>,
  revalidate: string,
): Promise<ActionResult> {
  const supabase = await createSessionClient();
  const { error } = await supabase.rpc(fn, params);
  if (error) return { ok: false, error: error.message };
  revalidatePath(revalidate);
  return { ok: true };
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
  return call("ops_dispatch_booking", { p_booking_id: bookingId }, "/dispatch");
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
