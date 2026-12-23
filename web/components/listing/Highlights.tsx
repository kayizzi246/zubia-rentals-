import {
  Droplets,
  Fence,
  Home,
  Plug,
  Ruler,
  ShieldCheck,
  ShowerHead,
  UtensilsCrossed,
} from "lucide-react";
import { formatSize } from "@/lib/format";
import { isSelfContained, UNIT_LABELS } from "@/lib/uganda";
import type { Listing } from "@/lib/types";

/*
  What's good about this place, in chips.

  The description is whatever the seller typed, and sellers type a
  paragraph. Every fact in it that Zubia actually knows is already in
  the database — so the things a Ugandan renter decides on (is the
  bathroom inside, is there piped water, is the power in my own name,
  is the compound fenced) can be read in two seconds instead of mined
  out of prose.

  Nothing new is stored and nothing is inferred. A chip appears only
  when the column says so; a missing column means no chip, never a
  guess. Showing "no fence" would be the same invention as showing
  "fenced" when nobody said.
*/

interface Highlight {
  icon: typeof Home;
  label: string;
  /** The one or two that deserve the brand colour. */
  strong?: boolean;
}

function highlightsFor(listing: Listing): Highlight[] {
  const out: Highlight[] = [];

  // The trust mark first: it is the reason this site exists.
  if (listing.titleChecked) {
    out.push({ icon: ShieldCheck, label: "Title checked", strong: true });
  }

  if (listing.type === "rent") {
    if (listing.unitType) {
      out.push({ icon: Home, label: UNIT_LABELS[listing.unitType] });
    }
    if (isSelfContained(listing.bathroom)) {
      // The single most decisive fact in a Ugandan rental advert.
      out.push({ icon: ShowerHead, label: "Self-contained", strong: true });
    }
    if (listing.ownKitchen) {
      out.push({ icon: UtensilsCrossed, label: "Own kitchen" });
    }
    if (listing.water === "piped_inside") {
      out.push({ icon: Droplets, label: "Piped water inside" });
    } else if (listing.water === "piped_yard") {
      out.push({ icon: Droplets, label: "Water in the yard" });
    }
    if (listing.power === "own_yaka") {
      // Your own meter means you pay for your own units, which is the
      // difference between a predictable bill and somebody else's.
      out.push({ icon: Plug, label: "Own Yaka meter" });
    } else if (listing.power === "included") {
      out.push({ icon: Plug, label: "Power included" });
    }
    if (listing.fenced) out.push({ icon: Fence, label: "Fenced compound" });
  } else {
    if (listing.bedrooms) {
      out.push({ icon: Home, label: `${listing.bedrooms} bedrooms` });
    }
    if (listing.sizeDecimals > 0) {
      out.push({ icon: Ruler, label: formatSize(listing.sizeDecimals) });
    }
    if (listing.fenced) out.push({ icon: Fence, label: "Fenced" });
  }

  return out;
}

export function Highlights({ listing }: { listing: Listing }) {
  const items = highlightsFor(listing);
  if (items.length === 0) return null;

  return (
    <ul className="flex flex-wrap gap-2">
      {items.map((h) => (
        <li
          key={h.label}
          className={`inline-flex items-center gap-1.5 rounded-full border px-3 py-1.5 text-[13px] font-semibold ${
            h.strong
              ? "border-primary/30 bg-primary-tint text-primary"
              : "border-line bg-white text-ink"
          }`}
        >
          <h.icon className="size-3.5" aria-hidden="true" />
          {h.label}
        </li>
      ))}
    </ul>
  );
}
