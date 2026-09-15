"use client";

import { useState, useTransition } from "react";
import type { ActionResult } from "@/lib/actions/ops";

/**
 * A button that runs an ops action and says what happened.
 *
 * Pending state matters more here than in most UI: these actions assign real
 * washers to real jobs, and an operator who cannot tell whether their click
 * registered clicks again. Double-assigning is not harmful — the server is
 * idempotent about it — but "did that work?" is a question an ops tool should
 * never leave unanswered.
 *
 * Which is also why a result carrying a `note` is shown in amber instead of
 * "Done" in green: dispatch can run cleanly and offer the job to nobody, and
 * an operator told "Done" moves on from a booking that still has no washer.
 */
export function ActionButton({
  label,
  action,
  confirm,
  tone = "default",
  disabled = false,
}: {
  label: string;
  action: () => Promise<ActionResult>;
  confirm?: string;
  tone?: "default" | "danger";
  disabled?: boolean;
}) {
  const [pending, start] = useTransition();
  const [result, setResult] = useState<ActionResult | null>(null);

  return (
    <span className="inline-flex items-center gap-2">
      <button
        type="button"
        disabled={pending || disabled}
        onClick={() => {
          if (confirm && !window.confirm(confirm)) return;
          setResult(null);
          start(async () => setResult(await action()));
        }}
        className={`rounded-md px-3 py-1.5 text-sm font-medium disabled:opacity-50 ${
          tone === "danger"
            ? "bg-rose-600 text-white hover:bg-rose-700"
            : "border border-warm-300 hover:bg-warm-100 dark:border-navy-600 dark:hover:bg-navy-700"
        }`}
      >
        {pending ? "Working…" : label}
      </button>
      {result && !result.ok && (
        <span role="alert" className="text-xs text-rose-600 dark:text-rose-400">
          {result.error}
        </span>
      )}
      {result?.ok && result.note && (
        <span role="status" className="text-xs text-amber-700 dark:text-amber-400">
          {result.note}
        </span>
      )}
      {result?.ok && !result.note && (
        <span role="status" className="text-xs text-emerald-600 dark:text-emerald-400">
          Done
        </span>
      )}
    </span>
  );
}

/**
 * The same, with a required reason.
 *
 * The reason field is not decoration: the server refuses several of these
 * without one, and collecting it here means the operator is not told "a reason
 * is required" after the fact.
 */
export function ReasonAction({
  label,
  placeholder,
  action,
  tone = "default",
}: {
  label: string;
  placeholder: string;
  action: (reason: string) => Promise<ActionResult>;
  tone?: "default" | "danger";
}) {
  const [reason, setReason] = useState("");
  const [pending, start] = useTransition();
  const [result, setResult] = useState<ActionResult | null>(null);

  return (
    <div className="flex flex-wrap items-center gap-2">
      <input
        value={reason}
        onChange={(event) => setReason(event.target.value)}
        placeholder={placeholder}
        aria-label={placeholder}
        className="min-w-56 flex-1 rounded-md border border-warm-300 px-3 py-1.5 text-sm dark:border-navy-600 dark:bg-navy-800"
      />
      <button
        type="button"
        disabled={pending || reason.trim().length === 0}
        onClick={() => {
          setResult(null);
          start(async () => {
            const outcome = await action(reason.trim());
            setResult(outcome);
            if (outcome.ok) setReason("");
          });
        }}
        className={`rounded-md px-3 py-1.5 text-sm font-medium disabled:opacity-50 ${
          tone === "danger"
            ? "bg-rose-600 text-white hover:bg-rose-700"
            : "bg-navy-800 text-white dark:bg-cyan-500 dark:text-navy-900"
        }`}
      >
        {pending ? "Working…" : label}
      </button>
      {result && !result.ok && (
        <span role="alert" className="w-full text-xs text-rose-600 dark:text-rose-400">
          {result.error}
        </span>
      )}
      {result?.ok && result.note && (
        <span role="status" className="w-full text-xs text-amber-700 dark:text-amber-400">
          {result.note}
        </span>
      )}
      {result?.ok && !result.note && (
        <span role="status" className="w-full text-xs text-emerald-600 dark:text-emerald-400">
          Done.
        </span>
      )}
    </div>
  );
}
