import { getPublicListing } from "@/lib/data/listings";
import { TENURE_LABELS, TENURE_NOTES } from "@/lib/format";
import {
  listingMoveInTerms,
  listingMoveInTotal,
  moveInBreakdown,
  moveInIsAssumed,
  moveInWarnings,
  rentVersusTypical,
  UNIT_LABELS,
  UNIT_NOTES,
  BATHROOM_LABELS,
  WATER_LABELS,
  POWER_LABELS,
  BATHROOM_NOTES,
  VIEWING_FEE_WARNING,
} from "@/lib/uganda";
import { notFound, ok } from "../../_lib/respond";

/*
  GET /api/v1/listings/:id

  One listing, with everything the detail screen needs already worked out:
  the move-in cost itemised, the warnings about unusual terms, and the
  plain-language explanations of the room type and the bathroom.

  Those are computed server-side rather than left to the client so the
  Flutter app does not have to reimplement the rules in Dart, where they
  would drift away from the website's.
*/

export async function GET(
  _request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const { id } = await params;
  const listing = await getPublicListing(id);
  if (!listing) return notFound("That listing is not available.");

  const isRent = listing.type === "rent";
  const terms = listingMoveInTerms(listing);
  const typical = rentVersusTypical(listing.unitType, listing.priceUGX);

  return ok({
    listing: {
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
      tenureLabel: listing.tenure && TENURE_LABELS[listing.tenure],
      tenureNote: listing.tenure && TENURE_NOTES[listing.tenure],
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

      unitType: listing.unitType ?? null,
      unitLabel: listing.unitType ? UNIT_LABELS[listing.unitType] : null,
      unitNote: listing.unitType ? UNIT_NOTES[listing.unitType] : null,
      bathroom: listing.bathroom ?? null,
      bathroomLabel: listing.bathroom ? BATHROOM_LABELS[listing.bathroom] : null,
      bathroomNote: listing.bathroom ? BATHROOM_NOTES[listing.bathroom] : null,
      selfContained: isRent ? listing.bathroom === "inside" : null,
      ownKitchen: listing.ownKitchen ?? null,
      water: listing.water ?? null,
      power: listing.power ?? null,

      /*
        Water and power in words, beside the codes.

        unitLabel and bathroomLabel were already sent this way and
        these two were not, so a client showing them had to carry its
        own copy of the mapping - and the codes are not what anyone
        would guess from the outside: the water one is "piped_inside",
        not "piped", and the power one is "own_yaka", not "yaka". A
        hand-written mapping in the app would have printed "piped
        inside" and "own yaka" on screens where the website says "Tap
        inside" and "Own Yaka meter".

        Serving them also means rewording either reaches the phone
        without a store release, which is the whole reason /meta
        serves the rest of the vocabulary.
      */
      waterLabel: listing.water ? WATER_LABELS[listing.water] : null,
      powerLabel: listing.power ? POWER_LABELS[listing.power] : null,
      fenced: listing.fenced ?? null,
    },

    moveIn: isRent
      ? {
          advanceMonths: terms.advanceMonths,
          depositMonths: terms.depositMonths,
          brokerFeeMonths: terms.brokerFeeMonths,
          totalUGX: listingMoveInTotal(listing),
          // Clients need to know these are the usual terms standing in
          // for terms the listing never gave, or they will print an
          // invented figure as a quote.
          assumed: moveInIsAssumed(listing),
          breakdown: moveInBreakdown(listing.priceUGX, terms, moveInIsAssumed(listing)),
          warnings: moveInWarnings(terms),
        }
      : null,

    /** The usual rent for this kind of unit, so a first-timer has a yardstick. */
    typicalRent: typical
      ? { lowUGX: typical.low, highUGX: typical.high, verdict: typical.verdict }
      : null,

    safety: isRent
      ? [
          "See the actual room before you pay anything, and meet the landlord.",
          VIEWING_FEE_WARNING,
          "Get a written tenancy agreement saying the rent, the deposit and how you get the deposit back.",
          "Ask for a receipt for every payment, including the deposit.",
        ]
      : [
          "Visit the property before paying anything.",
          "Search the title at the land registry.",
          'Never send a "booking fee" by Mobile Money to a stranger.',
        ],
  });
}
