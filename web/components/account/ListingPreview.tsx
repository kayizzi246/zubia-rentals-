"use client";

import { ImagePlus, MapPin } from "lucide-react";
import { formatPriceShort } from "@/lib/format";

/*
  The listing as it is being built.

  An agent filling in a form cannot picture the card a renter will
  see, and the gap between the two is where bad listings come from —
  a title that reads fine in a text box and badly on a card, a price
  nobody notices. Showing the card beside the fields closes it.

  Placeholders are grey and obviously placeholders. A preview that
  invents plausible-looking content teaches people their listing is
  further along than it is.
*/
export function ListingPreview({
  title,
  area,
  district,
  priceUGX,
  type,
}: {
  title: string;
  area: string;
  district: string;
  priceUGX: number;
  type: string;
}) {
  const price = priceUGX > 0 ? `UGX ${formatPriceShort(priceUGX)}` : null;
  const place = [area, district].filter(Boolean).join(", ");

  return (
    <div className="w-full max-w-sm">
      <div className="overflow-hidden rounded-2xl bg-white shadow-[0_18px_50px_-18px_rgb(16_41_31/0.55)]">
        <div className="relative flex h-44 items-center justify-center bg-ink/90">
          <span className="absolute left-3 top-3 rounded-full bg-action px-2.5 py-1 text-[11px] font-bold text-ink">
            Draft
          </span>
          <div className="flex flex-col items-center gap-2 text-white/70">
            <ImagePlus className="size-7" aria-hidden="true" />
            <span className="text-[13px]">Your photos go here</span>
          </div>
        </div>

        <div className="space-y-1.5 p-4">
          <p
            className={`font-display text-[21px] font-extrabold leading-tight ${
              price ? "text-ink" : "text-subtle"
            }`}
          >
            {price ?? "Your price"}
            {price && type === "rent" && (
              <span className="text-[15px] font-bold">/month</span>
            )}
          </p>
          <p className={`text-[13.5px] ${title ? "text-ink" : "text-subtle"}`}>
            {title || "Your listing title"}
          </p>
          <p className="flex items-center gap-1.5 text-[13px] text-subtle">
            <MapPin className="size-3.5 shrink-0" aria-hidden="true" />
            {place || "Where it is"}
          </p>
        </div>
      </div>

      <p className="mt-5 font-display text-[17px] font-bold text-white">
        Your listing, as you build it
      </p>
      <p className="mt-1 text-[13.5px] leading-relaxed text-white/80">
        Only you can see this until Zubia has checked it.
      </p>
    </div>
  );
}
