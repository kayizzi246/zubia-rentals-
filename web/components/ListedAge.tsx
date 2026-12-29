"use client";

import { useEffect, useState } from "react";
import { formatListedAge, isStaleListing } from "@/lib/format";
import type { Listing } from "@/lib/types";

/*
  "Listed 3 days ago", computed after hydration.

  It has to be: the answer depends on Date.now(), and the cards are
  prerendered. Baking a day count into prerendered HTML means a page
  built on Tuesday still says "Listed today" on Friday — and this label
  exists precisely because Uganda's listing sites are full of adverts
  reposted long after the place has gone. A stale freshness signal is
  worse than none.

  Renders nothing until it knows. One line of secondary meta appearing
  a frame late is unnoticeable; a wrong date is not.
*/
export function ListedAge({ listing }: { listing: Listing }) {
  const [label, setLabel] = useState<string | null>(null);
  const [stale, setStale] = useState(false);

  useEffect(() => {
    setLabel(formatListedAge(listing));
    setStale(isStaleListing(listing));
  }, [listing]);

  if (!label) return null;

  // "Listed by owner · 2 days ago": the line already opens with the word.
  return (
    <>
      {" · "}
      <span className={stale ? "text-clay" : undefined}>{label.replace(/^Listed /, "")}</span>
    </>
  );
}
