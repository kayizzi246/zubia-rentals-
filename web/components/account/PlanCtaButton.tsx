"use client";

import { useState } from "react";
import { JoinDialog } from "@/components/account/JoinDialog";

/*
  A pricing CTA that opens the join flow in place.

  It replaced two different behaviours: the paid plans posted straight
  to Pesapal checkout, which fails for anyone not signed in, and the
  free plan linked to the contact form. Both ended the journey
  somewhere other than "you now have an account on this plan".

  Signed-in people are a separate case and are handled by the caller,
  which renders a plain link to checkout for them instead.
*/
export function PlanCtaButton({
  planId,
  planName,
  label,
  className,
}: {
  /** Null for the free plan: nothing to pay for, but still a signup. */
  planId: string | null;
  planName: string;
  label: string;
  className: string;
}) {
  const [open, setOpen] = useState(false);

  return (
    <>
      <button type="button" onClick={() => setOpen(true)} className={className}>
        {label}
      </button>
      <JoinDialog
        open={open}
        onOpenChange={setOpen}
        planId={planId}
        planName={planName}
      />
    </>
  );
}
