import { agentKey } from "@/lib/data/agents";
import { getPublicListings } from "@/lib/data/listings";
import {
  applyFilters,
  DEFAULT_FILTERS,
  parseFilters,
  type SearchFilters,
} from "@/lib/search";
import {
  listingMoveInTotal,
  listingMoveInTerms,
  rentVersusTypical,
  UNIT_LABELS,
} from "@/lib/uganda";
import type { Listing } from "@/lib/types";
import { intParam, ok } from "../_lib/respond";

/*
  GET /api/v1/listings

  The search, for the Flutter app. It takes exactly the same query
  parameters as the website's /search URL, so a link shared from the app and
  one shared from the web mean the same thing:

    ?type=rent&unit=single_room&sc=1&movein=500000&district=Kampala
    &min=100000&max=400000&q=kireka&sort=price-asc&limit=20&offset=0

  Filtering reuses lib/search.ts rather than rewriting the rules in SQL, so
  the app and the website can never disagree about what "self-contained"
  means. That reads from the same cached listing set the web pages use.

  One addition the website's URL does not have: ?seller=<name> returns
  everything one agent has live, for sale and to rent together, and the
  other filters are ignored.
*/

/**
 * The listing as the API returns it.
 *
 * moveInTotalUGX is computed here on purpose: it is the number Ugandan
 * renters actually decide on, and working it out server-side means the
 * mobile app, the website and any future client all show the same figure.
 */
/**
 * The same shape the detail endpoint sends.
 *
 * rentVersusTypical returns { low, high }, and the detail route renames
 * those to lowUGX/highUGX before sending them. Passing its raw result
 * through here would have given the same field two different names
 * depending on which endpoint you asked, which is the kind of thing a
 * client only discovers in production.
 */
function typicalRentPayload(listing: Listing) {
  const t = rentVersusTypical(listing.unitType, listing.priceUGX);
  if (!t) return null;
  return { lowUGX: t.low, highUGX: t.high, verdict: t.verdict };
}

function toApiListing(listing: Listing) {
  const isRent = listing.type === "rent";
  const terms = listingMoveInTerms(listing);

  return {
    id: listing.id,
    type: listing.type,
    title: listing.title,
    priceUGX: listing.priceUGX,
    area: listing.area,
    district: listing.district,
    bedrooms: listing.bedrooms,
    bathrooms: listing.bathrooms,
    sizeDecimals: listing.sizeDecimals,
    tenure: listing.tenure,
    titleChecked: listing.titleChecked,
    sellerType: listing.sellerType,
    sellerName: listing.sellerName ?? null,
    sellerPhone: listing.sellerPhone ?? null,
    featured: listing.featured,
    photos: listing.photos,
    lat: listing.lat,
    lng: listing.lng,
    description: listing.description,

    /*
      When it was put up, as an ISO timestamp.

      The app shows "listed 33 days ago" on every card, and age is the
      one fact a renter uses to guess whether a listing is still real.
      It is sent raw rather than as a phrase so the client can word it
      in its own language, and so a cached response does not freeze the
      number at whatever it was when the cache was filled.

      Optional on the type, so it is null for any listing that predates
      the column rather than a wrong date.
    */
    createdAt: listing.createdAt ?? null,

    // Rental fields. Null on sale and land listings.
    unitType: listing.unitType ?? null,

    /*
      The unit in words, decided here rather than in each client.

      The app was already asking for this field and the API was not
      sending it, so its fallback ran on every single rental card: the
      raw code with its underscores stripped. That put "bq" on the card
      where the website says "Boys' quarters" - the same listing,
      described in a way nobody outside the office would recognise.

      It is the same rule the /meta endpoint serves its labels by, so
      rewording a unit type changes the phone and the website together.
    */
    unitLabel: listing.unitType ? UNIT_LABELS[listing.unitType] : null,
    bathroom: listing.bathroom ?? null,
    selfContained: isRent ? listing.bathroom === "inside" : null,
    ownKitchen: listing.ownKitchen ?? null,
    water: listing.water ?? null,
    power: listing.power ?? null,
    fenced: listing.fenced ?? null,
    /*
      How this rent sits against what the unit type normally asks.

      Only the detail endpoint computed this, so the "Good price"
      badge the search card draws could never appear in search - the
      one place it is useful, where somebody is comparing listings
      against each other.
    */
    typicalRent: isRent ? typicalRentPayload(listing) : null,

    moveIn: isRent
      ? {
          advanceMonths: terms.advanceMonths,
          depositMonths: terms.depositMonths,
          brokerFeeMonths: terms.brokerFeeMonths,
          totalUGX: listingMoveInTotal(listing),
        }
      : null,
  };
}

export type ApiListing = ReturnType<typeof toApiListing>;

export async function GET(request: Request) {
  const url = new URL(request.url);
  const params = url.searchParams;

  // parseFilters ignores anything invalid and falls back to defaults, so a
  // malformed query returns sensible results rather than an error.
  const filters: SearchFilters = {
    ...DEFAULT_FILTERS,
    ...parseFilters(params),
  };

  const live = await getPublicListings();
  const seller = params.get("seller")?.trim().toLowerCase();
  const all = seller
    ? live.filter((l) => agentKey(l) === seller)
    : applyFilters(live, filters);

  const limit = intParam(params, "limit", 20, 100);
  // offset is zero-based, so it needs its own parse: intParam treats 0 as
  // missing and would send every request back to page one.
  const rawOffset = Number(params.get("offset") ?? 0);
  const offset =
    Number.isInteger(rawOffset) && rawOffset >= 0
      ? Math.min(rawOffset, 10_000)
      : 0;

  const page = all.slice(offset, offset + limit);

  return ok({
    listings: page.map(toApiListing),
    total: all.length,
    limit,
    offset,
    hasMore: offset + page.length < all.length,
  });
}
