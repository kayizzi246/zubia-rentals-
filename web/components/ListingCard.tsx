"use client";

import { ChevronLeft, ChevronRight, Link2, MoreHorizontal } from "lucide-react";
import Image from "next/image";
import Link from "next/link";
import { useState } from "react";
import { toast } from "sonner";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import {
  formatBathroom,
  formatListingPrice,
  formatMoveIn,
  formatSize,
  formatUnitType,
} from "@/lib/format";
import { toggleSaved, useSavedIds } from "@/lib/saved-store";
import { isSelfContained } from "@/lib/uganda";
import type { Listing, SellerType } from "@/lib/types";
import { ListedAge } from "./ListedAge";
import { TenureBadge } from "./TenureBadge";

interface ListingCardProps {
  listing: Listing;
  /** Outlined when its map pin is selected. */
  highlighted?: boolean;
  onHoverChange?: (id: string | null) => void;
  /** False on a duplicated carousel copy, so the anchor id stays unique. */
  anchor?: boolean;
}

const SELLER_LABELS: Record<SellerType, string> = {
  owner: "Listed by owner",
  broker: "Listed by broker",
  agency: "Listed by agency",
  developer: "Listed by developer",
};

/** On a rental the owner is the landlord, which is the word people use. */
const RENT_SELLER_LABELS: Record<SellerType, string> = {
  ...SELLER_LABELS,
  owner: "Listed by landlord",
};

const TYPE_LABELS = {
  buy: "For sale",
  rent: "For rent",
  land: "Land for sale",
} as const;

/**
 * The one-line summary under the price.
 *
 * For a rental this is the room type and where the bathroom is, because
 * that is what someone decides on. Bed and bath counts are kept for sale
 * listings, where they are how buyers compare houses.
 */
function Facts({ listing }: { listing: Listing }) {
  const parts: React.ReactNode[] = [];

  if (listing.type === "rent") {
    const unitLabel = formatUnitType(listing);
    const bathroomLabel = formatBathroom(listing);
    if (unitLabel) parts.push(<b className="font-bold">{unitLabel}</b>);
    if (bathroomLabel) parts.push(bathroomLabel);
    // A rental with neither field set is older data; fall back to the
    // bedroom count so the card is never blank.
    if (parts.length === 0 && listing.bedrooms !== null)
      parts.push(
        <>
          <b className="font-bold">{listing.bedrooms}</b> bd
        </>,
      );
  } else {
    if (listing.bedrooms !== null)
      parts.push(<><b className="font-bold">{listing.bedrooms}</b> bd</>);
    if (listing.bathrooms !== null)
      parts.push(<><b className="font-bold">{listing.bathrooms}</b> ba</>);
    const [size, ...unit] = formatSize(listing.sizeDecimals).split(" ");
    parts.push(<><b className="font-bold">{size}</b> {unit.join(" ")}</>);
    parts.push(TYPE_LABELS[listing.type]);
  }

  return (
    <p className="text-[13px] text-ink">
      {parts.map((part, i) => (
        <span key={i} className="whitespace-nowrap">
          {i > 0 && <span className="px-1.5 text-subtle/60">|</span>}
          {part}
        </span>
      ))}
    </p>
  );
}

/** Swipe through photos with arrows (on hover) and dots, like the big portals. */
function PhotoCarousel({ listing }: { listing: Listing }) {
  const [index, setIndex] = useState(0);
  const count = listing.photos.length;
  const go = (step: number) => setIndex((i) => (i + step + count) % count);
  /*
    Hover-reveal on a pointer, always-on and thumb-sized on a phone.

    The hover reveal cannot work on touch - there is no hover - so on a
    phone these were a pair of 32px buttons sitting at opacity 0: the
    only way to reach another photo on a card, and invisible. max-sm
    makes them visible and 44px (WCAG 2.5.5) exactly where hover does
    not exist, and leaves the quiet desktop behaviour alone.
  */
  const arrow =
    "absolute top-1/2 z-10 flex size-8 -translate-y-1/2 items-center justify-center rounded-full bg-white/95 text-ink opacity-0 ring-1 ring-line transition-opacity group-hover:opacity-100 focus-visible:opacity-100 max-sm:size-11 max-sm:opacity-100";

  return (
    <div className="relative aspect-[3/2] shrink-0 overflow-hidden bg-surface">
      {count > 0 && (
        <Image
          src={listing.photos[index]}
          alt={`${listing.title}, photo ${index + 1} of ${count}`}
          fill
          quality={85}
          sizes="(min-width: 1024px) 25vw, (min-width: 640px) 50vw, 100vw"
          /*
            The photo eases up a few percent while the card is hovered —
            the one motion cue that makes a grid of these feel alive
            rather than printed. The container clips (overflow-hidden)
            so the growth is a zoom into the frame, not an overflow,
            and the arrows and dots are siblings so they hold still.
            motion-reduce turns it off for anyone who asks the OS to.
          */
          className="object-cover transition-transform duration-500 ease-out group-hover:scale-[1.06] motion-reduce:transition-none motion-reduce:group-hover:scale-100"
        />
      )}
      {count > 1 && (
        <>
          <button type="button" aria-label="Previous photo" onClick={() => go(-1)} className={`${arrow} left-2`}>
            <ChevronLeft className="size-4" />
          </button>
          <button type="button" aria-label="Next photo" onClick={() => go(1)} className={`${arrow} right-2`}>
            <ChevronRight className="size-4" />
          </button>
          <div className="absolute bottom-2 left-1/2 flex -translate-x-1/2 gap-1.5" aria-hidden="true">
            {listing.photos.slice(0, 5).map((_, i) => (
              <span
                key={i}
                className={`size-1.5 rounded-full ring-1 ring-ink/15 ${i === index ? "bg-white" : "bg-white/50"}`}
              />
            ))}
          </div>
        </>
      )}
    </div>
  );
}

function ShareMenu({ listing }: { listing: Listing }) {
  const url = () => `${window.location.origin}/listing/${listing.id}`;

  return (
    <DropdownMenu>
      <DropdownMenuTrigger
        aria-label={`More options for ${listing.title}`}
        className="relative z-10 -mr-1.5 flex size-8 shrink-0 items-center justify-center rounded-full text-primary hover:bg-surface"
      >
        <MoreHorizontal className="size-[18px]" />
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-52">
        <DropdownMenuItem
          onSelect={() => {
            const text = `${listing.title} – ${formatListingPrice(listing)} ${url()}`;
            window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener,noreferrer");
          }}
        >
          <svg viewBox="0 0 24 24" className="size-4" fill="currentColor" aria-hidden="true">
            <path d="M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3z" />
          </svg>
          Share on WhatsApp
        </DropdownMenuItem>
        <DropdownMenuItem
          onSelect={async () => {
            try {
              await navigator.clipboard.writeText(url());
              toast.success("Link copied");
            } catch {
              toast.error("Couldn't copy the link");
            }
          }}
        >
          <Link2 /> Copy link
        </DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}

export function ListingCard({
  listing,
  highlighted = false,
  onHoverChange,
  anchor = true,
}: ListingCardProps) {
  const saved = useSavedIds().includes(listing.id);
  const isRent = listing.type === "rent";

  // "Title checked" is a buyer's concern, so a rental shows whether it is
  // self-contained instead: the thing renters actually look for.
  const tag = listing.featured
    ? "Featured"
    : isRent
      ? isSelfContained(listing.bathroom)
        ? "Self-contained"
        : null
      : listing.titleChecked
        ? "✓ Title checked"
        : null;

  return (
    <article
      id={anchor ? `listing-${listing.id}` : undefined}
      onMouseEnter={() => onHoverChange?.(listing.id)}
      onMouseLeave={() => onHoverChange?.(null)}
      /*
        A shadow, not a border.

        A hairline border draws a box; a shadow lifts the card off the
        page, which is what makes a grid of these read as objects you
        can pick up rather than cells in a table. Two layers: a tight
        one for the edge, a wide soft one for the lift -- a single
        blur does one or the other, never both.

        Built from the ink green rather than black, so the shadow
        matches the rest of the palette instead of greying it.
      */
      className={`group relative flex h-full scroll-mt-4 flex-col overflow-hidden rounded-card bg-white shadow-[0_1px_2px_rgb(16_41_31/0.08),0_8px_20px_-8px_rgb(16_41_31/0.22)] transition-[transform,box-shadow] duration-300 ease-out hover:-translate-y-[3px] hover:shadow-[0_3px_6px_rgb(16_41_31/0.10),0_20px_40px_-12px_rgb(16_41_31/0.34)] motion-reduce:hover:translate-y-0 ${
        highlighted ? "ring-2 ring-primary" : ""
      }`}
    >
      <PhotoCarousel listing={listing} />

      {tag && (
        <span
          className={`absolute left-2.5 top-2.5 z-10 rounded px-2 py-1 text-[11px] font-semibold uppercase tracking-wide ${
            listing.featured ? "bg-clay text-white" : "bg-white/95 text-primary"
          }`}
        >
          {tag}
        </span>
      )}

      {/* Sits above the full-card link so it can be clicked on its own. */}
      <button
        type="button"
        onClick={() => toggleSaved(listing.id)}
        aria-pressed={saved}
        aria-label={saved ? `Remove ${listing.title} from saved` : `Save ${listing.title}`}
        className="absolute right-1 top-1 z-10 flex size-9 items-center justify-center rounded-full text-white transition-transform hover:scale-110 max-sm:size-11"
      >
        <svg
          viewBox="0 0 24 24"
          className="size-[22px]"
          /*
            Clay when saved, a wash of ink when not.

            Clay, not the brand colour. It is the palette's supporting
            hue and the nearest thing it has to the red heart people
            expect here; primary would be the brand doing a job it
            does nowhere else on the card, and it would also collide
            with the green "title checked" mark beside it.

            The wash is the ink green at 32%, so an unsaved heart
            reads as part of the photo's shadow rather than a second
            colour sitting on it.
          */
          fill={saved ? "#A8441F" : "rgba(16,41,31,0.32)"}
          stroke="currentColor"
          strokeWidth="2"
          aria-hidden="true"
        >
          <path d="M12 21s-7-4.35-9.5-8.5C.5 8.5 3 4 7 4c2 0 3.5 1 5 3 1.5-2 3-3 5-3 4 0 6.5 4.5 4.5 8.5C19 16.65 12 21 12 21z" />
        </svg>
      </button>

      <div className="flex flex-1 flex-col space-y-1 px-4 pb-4 pt-3">
        <div className="flex items-center justify-between gap-2">
          {/*
            The price is the one thing people scan a grid of these for,
            so it is set well above everything else on the card rather
            than one step up. 21px against the 13px facts line below it.
          */}
          <p className="font-display text-[21px] font-extrabold leading-tight tracking-[-0.02em] text-ink">
            {formatListingPrice(listing)}
          </p>
          <ShareMenu listing={listing} />
        </div>
        <Facts listing={listing} />

        {/*
          The lump sum needed before moving in. Stating it on the card
          means nobody travels to a viewing only to find the landlord
          wants four months' rent.
        */}
        {isRent && (
          <p className="text-[12px] font-semibold text-clay">
            {formatMoveIn(listing)}
          </p>
        )}

        {/*
          Ink, not subtle. This is the address line, and on a portal
          card the address is read, not skimmed past -- grey put it
          below the seller's name in the visual order, which had it
          backwards.
        */}
        <h3 className="truncate text-[13px] text-ink">
          <Link href={`/listing/${listing.id}`} className="after:absolute after:inset-0">
            {listing.title}, {listing.area}, {listing.district}
          </Link>
        </h3>
        <div className="mt-auto flex items-center justify-between gap-2 pt-2">
          <span className="text-[11px] font-medium uppercase tracking-wide text-subtle">
            {(isRent ? RENT_SELLER_LABELS : SELLER_LABELS)[listing.sellerType]}
            {/*
              How long it has been up. Uganda's listing sites are full
              of adverts reposted for months after the place went, so
              "Listed today" is worth as much as any feature on the
              card -- and an old one is worth knowing before you call.
            */}
            <ListedAge listing={listing} />
          </span>
          {/* Tenure matters to a buyer, not to someone renting a room. */}
          {!isRent && <TenureBadge tenure={listing.tenure} />}
        </div>
      </div>
    </article>
  );
}
