"use client";

import { Loader2 } from "lucide-react";
import { startTransition, useActionState } from "react";
import { startPlanCheckout } from "@/app/(site)/account/billing/actions";

/*
  Buy a plan.

  Sends only the plan id. The price lives in the plans table and is
  read there by the action — a price in a hidden field is a price the
  customer can edit.
*/
export function PlanCheckoutButton({
  planId,
  label,
  className,
}: {
  planId: string;
  label: string;
  className?: string;
}) {
  const [state, action, pending] = useActionState(startPlanCheckout, null);

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        const data = new FormData(e.currentTarget);
        startTransition(() => action(data));
      }}
    >
      <input type="hidden" name="planId" value={planId} />
      <button
        type="submit"
        disabled={pending}
        className={
          className ??
          "flex h-12 w-full items-center justify-center gap-2 rounded-lg bg-action text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:opacity-60"
        }
      >
        {pending && <Loader2 className="size-5 animate-spin" />}
        {label}
      </button>
      {state && !state.ok && (
        <p role="alert" className="mt-2 text-[13px] leading-relaxed text-destructive">
          {state.message}
        </p>
      )}
    </form>
  );
}
