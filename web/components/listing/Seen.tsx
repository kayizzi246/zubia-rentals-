"use client";

import { useEffect } from "react";
import type { StatKind } from "@/lib/data/my-listings";

/** Tells the server, for the agent's numbers. Outlives leaving the page. */
export function countSeen(listingId: string, kind: StatKind) {
  void fetch(`/api/v1/listings/${encodeURIComponent(listingId)}/seen`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ kind }),
    keepalive: true,
  }).catch(() => {});
}

/** Counts the visit. Shows nothing. */
export function Seen({ listingId }: { listingId: string }) {
  useEffect(() => countSeen(listingId, "view"), [listingId]);
  return null;
}

/** A WhatsApp or call link that counts the tap. */
export function ContactLink({
  listingId,
  kind,
  ...rest
}: { listingId: string; kind: StatKind } & React.ComponentProps<"a">) {
  return <a {...rest} onClick={() => countSeen(listingId, kind)} />;
}
