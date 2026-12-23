"use client";

import { Loader2, Rocket, ShieldCheck } from "lucide-react";
import { startTransition, useActionState, useState } from "react";
import { startExtraCheckout } from "@/app/(site)/account/billing/actions";
import { BOOSTS } from "@/lib/billing/extras";

/*
  Boost and title check, on the agent's own listing row.

  Here rather than on /pricing because both attach to one listing, and
  a price list cannot know which. Sending someone to /pricing to buy a
  boost would mean asking them which listing afterwards, on a page that
  has already taken their money.

  The form sends an extra id and a listing id. The price comes from
  lib/billing/extras.ts and the ownership check from the action — this
  component decides nothing.
*/
export function ListingExtras({
  listingId,
  boostedUntil,
  titleChecked,
  titleCheckOrdered,
}: {
  listingId: string;
  boostedUntil: Date | null;
  titleChecked: boolean;
  titleCheckOrdered: boolean;
}) {
  const [state, action, pending] = useActionState(startExtraCheckout, null);
  const [open, setOpen] = useState(false);

  const boostLive = boostedUntil !== null && boostedUntil > new Date();

  function buy(extraId: string) {
    const data = new FormData();
    data.set("extraId", extraId);
    data.set("listingId", listingId);
    startTransition(() => action(data));
  }

  return (
    <div className="mt-3 border-t border-line pt-3">
      <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
        {boostLive ? (
          <span className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-clay">
            <Rocket className="size-4" />
            Boosted until{" "}
            {boostedUntil!.toLocaleDateString("en-GB", {
              day: "numeric",
              month: "short",
            })}
          </span>
        ) : null}

        <button
          type="button"
          onClick={() => setOpen((v) => !v)}
          className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-primary hover:underline"
        >
          <Rocket className="size-4" />
          {boostLive ? "Extend boost" : "Boost this listing"}
        </button>

        {titleChecked ? (
          <span className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-primary">
            <ShieldCheck className="size-4" />
            Title checked
          </span>
        ) : titleCheckOrdered ? (
          /*
            Ordered, not done. The badge goes on when somebody at Zubia
            has actually searched the registry — saying "checked" here
            because money arrived would make the badge a receipt.
          */
          <span className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-subtle">
            <ShieldCheck className="size-4" />
            Title check in progress
          </span>
        ) : (
          <button
            type="button"
            disabled={pending}
            onClick={() => buy("title_check")}
            className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-primary hover:underline disabled:opacity-60"
          >
            {pending ? <Loader2 className="size-4 animate-spin" /> : <ShieldCheck className="size-4" />}
            Order a title check
          </button>
        )}
      </div>

      {open && (
        <div className="mt-3 flex flex-wrap gap-2">
          {BOOSTS.map((b) => (
            <button
              key={b.id}
              type="button"
              disabled={pending}
              onClick={() => buy(b.id)}
              className="rounded-lg border-2 border-line px-3 py-2 text-left transition-colors hover:border-primary disabled:opacity-60"
            >
              <span className="block text-[13px] font-bold text-ink">
                {b.days} days
              </span>
              <span className="block text-[12px] text-subtle">
                UGX {b.priceUgx.toLocaleString("en-UG")}
              </span>
            </button>
          ))}
        </div>
      )}

      {state && !state.ok && (
        <p role="alert" className="mt-2 text-[13px] leading-relaxed text-destructive">
          {state.message}
        </p>
      )}
    </div>
  );
}
