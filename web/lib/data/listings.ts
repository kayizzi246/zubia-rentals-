import "server-only";
import { and, desc, eq, gt, isNull, or } from "drizzle-orm";
import { cacheLife, cacheTag } from "next/cache";
import { db, isDatabaseConfigured } from "@/lib/db";
import { rowToListing } from "@/lib/db/rows";
import { listings } from "@/lib/db/schema";
import { SAMPLE_LISTINGS } from "@/lib/sample-listings";
import type { Listing } from "@/lib/types";

/** Tag the admin uses to refresh public pages after a change. */
export const LISTINGS_TAG = "listings";

/*
  Sample listings, stamped with a plausible age.

  The sample set is hand-written data with no createdAt on it, because
  nothing needed one until the app started showing "listed 33 days ago"
  on every card. Without this the deployed site - which has no
  DATABASE_URL and so serves the samples - sends createdAt: null for
  every listing, and the age never appears on any screen.

  Staggered off the current time rather than written into the file as
  fixed dates, so the demo does not slowly turn into a wall of "listed
  2 years ago". The offset is derived from the listing's position, so
  it is stable for the life of the cache entry and the same listing
  does not jump about between two requests.

  Real rows from Postgres carry their own createdAt and never come
  through here.
*/
function datedSamples(): Listing[] {
  const now = Date.now();
  const day = 86_400_000;

  return SAMPLE_LISTINGS.map((listing, i) => ({
    ...listing,
    // 2 to 61 days, spread so the list does not read as one batch
    // posted on the same afternoon.
    createdAt: new Date(now - (2 + ((i * 7) % 60)) * day).toISOString(),
  }));
}

/** One approved listing, or undefined if it doesn't exist or isn't live. */
export async function getPublicListing(id: string): Promise<Listing | undefined> {
  return (await getPublicListings()).find((l) => l.id === id);
}

/**
 * Approved listings for the public site. Cached so pages stay static and
 * fast, which matters a great deal on a slow Ugandan connection; the admin
 * refreshes the cache whenever a listing changes.
 *
 * Falls back to sample data until DATABASE_URL is set, so the site runs
 * straight after a clone.
 */
export async function getPublicListings(): Promise<Listing[]> {
  "use cache";
  cacheTag(LISTINGS_TAG);
  cacheLife("hours");

  if (!isDatabaseConfigured()) return datedSamples();

  try {
    const rows = await db
      .select()
      .from(listings)
      /*
        Approved AND not expired. expires_at was added with the agent
        flow so a paid listing can lapse; filtering only on status left
        a lapsed listing public forever, which wastes a buyer's trip and
        quietly gives away what somebody stopped paying for.

        isNull passes the listings that predate the column — those never
        expire, which is what they were before.
      */
      .where(
        and(
          eq(listings.status, "approved"),
          or(isNull(listings.expiresAt), gt(listings.expiresAt, new Date())),
        ),
      )
      .orderBy(desc(listings.featured), desc(listings.createdAt))
      .limit(500); // TODO: paginate once there are more listings.

    return rows.map(rowToListing);
  } catch (error) {
    // A database that is down must not take the whole site with it. An empty
    // list renders the "nothing matches" state instead of a crash.
    console.error(
      "Could not load listings from Postgres:",
      error instanceof Error ? error.message : error,
    );
    return [];
  }
}
