"use client";

import { useState, useTransition } from "react";
import type { ActionResult } from "@/lib/actions/ops";

/**
 * One editable setting.
 *
 * Raw JSON rather than a typed input per key. These values are genuinely
 * heterogeneous — integers, strings, intervals — and a form that guessed the
 * type would quietly coerce `"45 seconds"` into a number and break dispatch.
 * Save only lights up when the text has actually changed.
 */
export function ConfigRow({
  settingKey,
  initial,
  save,
}: {
  settingKey: string;
  initial: string;
  save: (key: string, value: string) => Promise<ActionResult>;
}) {
  const [value, setValue] = useState(initial);
  const [pending, start] = useTransition();
  const [result, setResult] = useState<ActionResult | null>(null);
  const dirty = value !== initial;

  return (
    <div className="flex flex-wrap items-center gap-2">
      <input
        value={value}
        onChange={(event) => {
          setValue(event.target.value);
          setResult(null);
        }}
        aria-label={settingKey}
        spellCheck={false}
        className="w-48 rounded-md border border-warm-300 px-2 py-1 font-mono text-xs dark:border-navy-600 dark:bg-navy-900"
      />
      <button
        type="button"
        disabled={!dirty || pending}
        onClick={() => start(async () => setResult(await save(settingKey, value)))}
        className="rounded-md bg-navy-800 px-2.5 py-1 text-xs font-semibold text-white disabled:opacity-40 dark:bg-cyan-500 dark:text-navy-900"
      >
        {pending ? "Saving…" : "Save"}
      </button>
      {result && !result.ok && (
        <span role="alert" className="w-full text-xs text-rose-600 dark:text-rose-400">
          {result.error}
        </span>
      )}
      {result?.ok && (
        <span role="status" className="text-xs text-emerald-600 dark:text-emerald-400">
          Saved
        </span>
      )}
    </div>
  );
}
