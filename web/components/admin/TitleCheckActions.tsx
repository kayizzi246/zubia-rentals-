"use client";

import { useState, useTransition } from "react";
import { toast } from "sonner";
import { completeTitleCheck, refuseTitleCheck } from "@/app/admin/actions";
import { Button } from "@/components/ui/button";

/*
  The two honest endings to a paid title check.

  Either the title stands and the badge goes on, or it does not and the
  money goes back. There is no button for "paid, and nothing happened".

  Refusing asks for a reason because the agent has to be told
  something, and "your title check was refused" on its own is a support
  call rather than an answer.
*/
export function TitleCheckActions({
  listingId,
  paymentId,
}: {
  listingId: string;
  paymentId: string;
}) {
  const [pending, start] = useTransition();
  const [refusing, setRefusing] = useState(false);
  const [reason, setReason] = useState("");

  if (refusing) {
    return (
      <div className="w-full max-w-sm space-y-2">
        <label htmlFor={`why-${paymentId}`} className="text-sm font-semibold text-ink">
          Why is it refused?
        </label>
        <textarea
          id={`why-${paymentId}`}
          rows={2}
          value={reason}
          onChange={(e) => setReason(e.target.value)}
          placeholder="e.g. The title is in a different name to the seller."
          className="w-full rounded-lg border-2 border-line bg-white px-3 py-2 text-sm text-ink placeholder:text-subtle focus:border-primary focus:outline-none"
        />
        <div className="flex gap-2">
          <Button
            size="sm"
            variant="destructive"
            disabled={pending || reason.trim().length < 5}
            onClick={() =>
              start(async () => {
                const r = await refuseTitleCheck(paymentId, reason);
                r.ok ? toast.success(r.message) : toast.error(r.message);
                if (r.ok) setRefusing(false);
              })
            }
          >
            Refuse and refund
          </Button>
          <Button size="sm" variant="ghost" onClick={() => setRefusing(false)}>
            Cancel
          </Button>
        </div>
        {/*
          Said plainly: this records the decision, it does not move
          money. Pesapal refunds are a separate API and a separate
          decision, and implying otherwise would leave somebody
          believing they had been paid back.
        */}
        <p className="text-xs leading-relaxed text-subtle">
          This records the refusal. Sending the money back is done in
          Pesapal.
        </p>
      </div>
    );
  }

  return (
    <div className="flex shrink-0 gap-2">
      <Button
        size="sm"
        disabled={pending}
        onClick={() =>
          start(async () => {
            const r = await completeTitleCheck(listingId);
            r.ok ? toast.success(r.message) : toast.error(r.message);
          })
        }
      >
        Title checks out
      </Button>
      <Button size="sm" variant="outline" onClick={() => setRefusing(true)}>
        It doesn&apos;t
      </Button>
    </div>
  );
}
