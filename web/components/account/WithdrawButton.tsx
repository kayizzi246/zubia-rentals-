"use client";

import { useState } from "react";
import { withdrawOwnListing } from "@/app/(site)/account/listings/actions";

/*
  Withdraw, with a confirm step inline rather than a dialog.

  Taking a listing off the site is not destructive — it archives, and
  the row and its enquiries survive — but it is not nothing either, and
  a single click next to "View on the site" is easy to hit by accident.
  Two clicks, no modal.
*/
export function WithdrawButton({ id }: { id: string }) {
  const [confirming, setConfirming] = useState(false);

  if (!confirming) {
    return (
      <button
        type="button"
        onClick={() => setConfirming(true)}
        className="text-[13px] font-semibold text-subtle hover:text-destructive hover:underline"
      >
        Withdraw
      </button>
    );
  }

  return (
    <form action={withdrawOwnListing} className="flex items-center gap-2">
      <input type="hidden" name="id" value={id} />
      <span className="text-[12.5px] text-ink">Take it off the site?</span>
      <button
        type="submit"
        className="rounded px-2 py-0.5 text-[13px] font-bold text-destructive hover:underline"
      >
        Yes, withdraw
      </button>
      <button
        type="button"
        onClick={() => setConfirming(false)}
        className="rounded px-2 py-0.5 text-[13px] font-semibold text-subtle hover:underline"
      >
        Keep it
      </button>
    </form>
  );
}
