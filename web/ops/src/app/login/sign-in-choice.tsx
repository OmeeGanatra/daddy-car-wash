"use client";

import { useState } from "react";
import { EmailSignIn } from "@/app/login/email-sign-in";
import { PhoneSignIn } from "@/app/login/phone-sign-in";

/** Email by default; phone for an admin who would rather get a code. */
export function SignInChoice() {
  const [method, setMethod] = useState<"email" | "phone">("email");
  const tab = (active: boolean) =>
    `flex-1 rounded-md px-3 py-1.5 text-sm font-medium ${
      active ? "bg-white shadow-sm dark:bg-navy-700" : "text-warm-600 dark:text-navy-200"
    }`;
  return (
    <div className="mt-8">
      <div className="flex gap-1 rounded-lg bg-warm-100 p-1 dark:bg-navy-900" role="tablist">
        <button type="button" role="tab" aria-selected={method === "email"}
          className={tab(method === "email")} onClick={() => setMethod("email")}>Email</button>
        <button type="button" role="tab" aria-selected={method === "phone"}
          className={tab(method === "phone")} onClick={() => setMethod("phone")}>Phone</button>
      </div>
      {method === "email" ? <EmailSignIn /> : <PhoneSignIn />}
    </div>
  );
}
