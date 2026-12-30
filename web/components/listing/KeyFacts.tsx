import {
  Bath,
  BedDouble,
  Calculator,
  DoorOpen,
  Droplets,
  Fence,
  Plug,
  Ruler,
  ScrollText,
  ShowerHead,
  UtensilsCrossed,
} from "lucide-react";
import { formatPriceUGX, formatSize, TENURE_LABELS } from "@/lib/format";
import {
  BATHROOM_LABELS,
  POWER_LABELS,
  UNIT_LABELS,
  WATER_LABELS,
} from "@/lib/uganda";
import type { Listing } from "@/lib/types";

/*
  Everything measurable about a place, once.

  This replaces three things that said the same: a line of beds and
  baths, a row of chips, and a table of up to twelve rows. The bedroom
  count was on the page four times. What the page already shows
  elsewhere (the area, who listed it, whether it is for sale) is not
  repeated here either.

  A fact appears only when the listing states it. A missing column means
  no tile, never a guess: "no kitchen" and "nobody said" are different.
*/

interface Fact {
  icon: typeof Bath;
  value: string;
  label: string;
}

function factsFor(l: Listing): Fact[] {
  const out: Fact[] = [];
  const add = (icon: Fact["icon"], label: string, value?: string | null) => {
    if (value) out.push({ icon, label, value });
  };

  if (l.type === "rent") {
    add(DoorOpen, "Room type", l.unitType && UNIT_LABELS[l.unitType]);
    add(ShowerHead, "Bathroom", l.bathroom && BATHROOM_LABELS[l.bathroom]);
    if (l.ownKitchen != null) {
      add(UtensilsCrossed, "Kitchen", l.ownKitchen ? "Own kitchen" : "None");
    }
    // Water and power are daily running costs, and a shared meter
    // changes what the place really costs.
    add(Droplets, "Water", l.water && WATER_LABELS[l.water]);
    add(Plug, "Electricity", l.power && POWER_LABELS[l.power]);
  } else {
    if (l.bedrooms !== null) add(BedDouble, "Bedrooms", String(l.bedrooms));
    if (l.bathrooms !== null) add(Bath, "Bathrooms", String(l.bathrooms));
    if (l.sizeDecimals > 0) {
      // "50" over "Decimals", like the bedrooms beside it.
      const [size, unit] = formatSize(l.sizeDecimals).split(" ");
      add(Ruler, unit === "decimals" ? "Decimals" : unit === "acre" ? "Acre" : "Acres", size);
      // How land is compared. Not on a house, where most of the price
      // is the building.
      if (l.type === "land") {
        add(
          Calculator,
          "Per decimal",
          formatPriceUGX(Math.round(l.priceUGX / l.sizeDecimals)),
        );
      }
    }
    add(ScrollText, "Tenure", l.tenure && TENURE_LABELS[l.tenure]);
  }
  if (l.fenced != null) {
    add(Fence, "Compound", l.fenced ? "Fenced" : "Open");
  }

  return out;
}

export function KeyFacts({ listing }: { listing: Listing }) {
  const facts = factsFor(listing);
  if (facts.length === 0) return null;

  // Four across leaves one alone on a second row when there are five or
  // six, so those go three across.
  const cols = facts.length > 4 ? "sm:grid-cols-3" : "sm:grid-cols-4";

  return (
    <dl
      className={`grid grid-cols-2 gap-x-3 gap-y-5 rounded-card bg-white p-4 shadow-card sm:gap-x-4 sm:p-5 ${facts.length === 3 ? "sm:grid-cols-3" : cols}`}
    >
      {facts.map((f) => (
        <div key={f.label} className="flex min-w-0 items-center gap-2.5 sm:gap-3">
          <span className="flex size-10 shrink-0 sm:size-11 items-center justify-center rounded-full bg-primary-tint text-primary">
            <f.icon className="size-5" aria-hidden="true" />
          </span>
          {/* Value first to the eye, label first to a screen reader. */}
          <div className="flex min-w-0 flex-col-reverse">
            <dt className="text-sm text-subtle">{f.label}</dt>
            <dd className="font-display text-base font-extrabold sm:text-lg leading-tight tracking-[-0.01em] text-ink">
              {f.value}
            </dd>
          </div>
        </div>
      ))}
    </dl>
  );
}
