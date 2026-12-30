import type { Listing, Tenure } from "./types";
import {
  BATHROOM_LABELS,
  listingMoveInTotal,
  moveInIsAssumed,
  UNIT_LABELS,
  UNIT_LOCAL_NAMES,
} from "./uganda";

/** 450000000 -> "UGX 450M", 2500000 -> "UGX 2.5M", 850000 -> "UGX 850K" */
export function formatPriceUGX(amount: number): string {
  const short = (value: number, suffix: string) =>
    `UGX ${Number(value.toFixed(1)).toString()}${suffix}`;

  if (amount >= 1_000_000_000) return short(amount / 1_000_000_000, "B");
  if (amount >= 1_000_000) return short(amount / 1_000_000, "M");
  if (amount >= 1_000) return short(amount / 1_000, "K");
  return `UGX ${amount}`;
}

/** Short label for map pins and dropdowns: 450000000 -> "450M". */
export function formatPriceShort(amount: number): string {
  return formatPriceUGX(amount).replace("UGX ", "");
}

/** Adds "/month" for rentals. */
export function formatListingPrice(listing: Listing): string {
  const price = formatPriceUGX(listing.priceUGX);
  return listing.type === "rent" ? `${price}/month` : price;
}

/**
 * "Single room (muzigo)" for a rental, so the local word is right there.
 * Returns null for anything that isn't a rental with a unit type set.
 */
export function formatUnitType(listing: Listing): string | null {
  if (!listing.unitType) return null;
  const label = UNIT_LABELS[listing.unitType];
  const local = UNIT_LOCAL_NAMES[listing.unitType];
  return local ? `${label} (${local})` : label;
}

/** "Self-contained" / "Shared toilet", or null if the listing doesn't say. */
export function formatBathroom(listing: Listing): string | null {
  return listing.bathroom ? BATHROOM_LABELS[listing.bathroom] : null;
}

/**
 * "UGX 800K to move in". The number a tenant has to raise before they get
 * the keys, which matters more day to day than the monthly rent.
 */
export function formatMoveIn(listing: Listing): string {
  const total = formatPriceUGX(listingMoveInTotal(listing));
  // "about" when the listing never stated its terms. One word, and it
  // is the difference between a quote and an estimate.
  return moveInIsAssumed(listing)
    ? `about ${total} to move in`
    : `${total} to move in`;
}

export const TENURE_LABELS: Record<Tenure, string> = {
  mailo: "Mailo",
  freehold: "Freehold",
  leasehold: "Leasehold",
  kibanja: "Kibanja",
  condominium: "Condominium",
};

/** 50 -> "50 decimals", 100 -> "1 acre", 250 -> "2.5 acres" */
export function formatSize(decimals: number): string {
  if (decimals < 100) return `${decimals} decimals`;
  const acres = Number((decimals / 100).toFixed(2));
  return `${acres} ${acres === 1 ? "acre" : "acres"}`;
}

/**
 * Turns a Ugandan phone number into international digits for WhatsApp and
 * tel: links. "0772 123 456", "+256 772 123456" and "772123456" all become
 * "256772123456". Returns null if it doesn't look like a valid number.
 */
export function normalizeUgPhone(input: string): string | null {
  const digits = input.replace(/\D/g, "");
  if (/^256\d{9}$/.test(digits)) return digits;
  if (/^0\d{9}$/.test(digits)) return `256${digits.slice(1)}`;
  if (/^[37]\d{8}$/.test(digits)) return `256${digits}`;
  return null;
}

/** "256772123456" -> "+256 772 123 456" */
export function formatPhone(international: string): string {
  const m = international.match(/^256(\d{3})(\d{3})(\d{3})$/);
  return m ? `+256 ${m[1]} ${m[2]} ${m[3]}` : `+${international}`;
}

export const TENURE_NOTES: Record<Tenure, string> = {
  mailo: "Land owned in perpetuity, often with occupants (bibanja) on it. Check who lives on the land before you buy.",
  freehold: "Full ownership with no time limit.",
  leasehold: "Held for a set number of years. Check how many years remain on the lease.",
  kibanja: "A right to occupy mailo land. The landlord must consent to a sale.",
  condominium: "A title for one unit in a shared building, plus a share of the common areas.",
};


/**
 * How long a listing has been up, in words.
 *
 * Returns null when there is no date — every listing created before
 * the column was carried through has none, and "Listed NaN days ago"
 * is worse than saying nothing.
 *
 * Past two months it says the month instead of a day count. "Listed
 * 94 days ago" reads as precision nobody needs; "Listed in September"
 * is the thing a buyer actually wants to know.
 */
export function formatListedAge(listing: Listing): string | null {
  if (!listing.createdAt) return null;
  const then = new Date(listing.createdAt);
  if (Number.isNaN(then.getTime())) return null;

  const days = Math.floor((Date.now() - then.getTime()) / 86400000);
  if (days < 0) return null;
  if (days === 0) return "Listed today";
  if (days === 1) return "Listed yesterday";
  if (days < 7) return `Listed ${days} days ago`;
  if (days < 14) return "Listed last week";
  if (days < 60) return `Listed ${Math.floor(days / 7)} weeks ago`;
  return `Listed in ${then.toLocaleDateString("en-GB", { month: "long" })}`;
}

/**
 * The address line. Many titles already end in the area ("Boys'
 * quarters, Munyonyo"), and adding it again printed "Munyonyo, Munyonyo".
 */
export function formatAddress(listing: Listing): string {
  const named = listing.title.toLowerCase().includes(listing.area.toLowerCase());
  return [listing.title, !named && listing.area, listing.district].filter(Boolean).join(", ");
}

/** Two months is where a Ugandan rental starts looking stale. */
export function isStaleListing(listing: Listing): boolean {
  if (!listing.createdAt) return false;
  const then = new Date(listing.createdAt);
  if (Number.isNaN(then.getTime())) return false;
  return Date.now() - then.getTime() > 60 * 86400000;
}

/** The end of the stand-in address of an account made with only a phone. */
export const NO_EMAIL = "@phone.invalid";

/** The email to show or to pass on, or null when there is only a phone. */
export function shownEmail(email: string): string | null {
  return email.endsWith(NO_EMAIL) ? null : email;
}
