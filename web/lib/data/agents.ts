import "server-only";
import { avg, count, eq } from "drizzle-orm";
import { db, isDatabaseConfigured } from "@/lib/db";
import { agentProfiles, agentReviews } from "@/lib/db/schema";
import { getPublicListings } from "@/lib/data/listings";
import type { Listing, SellerType } from "@/lib/types";

/*
  The agent directory, for the website's /agents page and for the app.

  Derived from listings, then enriched. There is an agent_profiles table,
  but almost every listing predates it and belongs to no account, so a
  profile-only directory would be an empty page next to fifty live
  listings. Grouping approved listings by seller name keeps it populated
  today, and the profile join means a real agent account brings its logo
  and its verified mark the moment it has them.

  It holds what the listings prove - how much is live, where, and in what
  price range - and what people who dealt with them said (reviews.ts).
  No sales figures, because Zubia does not record sales.
*/

export const TYPE_LABELS: Record<SellerType, string> = {
  agency: "Agency",
  broker: "Broker",
  developer: "Developer",
  owner: "Owner",
};

/** Professionals only. Someone selling their own house is not an agent. */
export const AGENT_TYPES: SellerType[] = ["agency", "broker", "developer"];

/** How many of an agent's listings are pictured on their card. */
const SHOWN = 3;

export interface Agent {
  /** The seller's name, lower-cased. What listings are grouped by. */
  key: string;
  name: string;
  sellerType: SellerType;
  phone: string | null;
  districts: string[];
  count: number;
  minPrice: number;
  maxPrice: number;
  logoUrl: string | null;
  verified: boolean;
  /** Out of 5, to one decimal. Null until somebody has reviewed them. */
  rating: number | null;
  reviewCount: number;
  /** Listings whose photos stand for their work, first one first. */
  shown: { id: string; title: string; photo: string }[];
}

/** The agent a listing belongs to, or null for owners and the unnamed. */
export function agentKey(l: Listing): string | null {
  if (!AGENT_TYPES.includes(l.sellerType)) return null;
  // No name, no entry: a card reading "Call this agent" with nobody on
  // it is worse than leaving the listing out.
  return l.sellerName?.trim().toLowerCase() || null;
}

type Profiles = Map<string, { logoUrl: string | null; verified: boolean }>;

/** One query for every profile, so the join is a map lookup. */
async function loadProfiles(): Promise<Profiles> {
  if (!isDatabaseConfigured()) return new Map();
  const rows = await db
    .select({
      displayName: agentProfiles.displayName,
      logoUrl: agentProfiles.logoUrl,
      verification: agentProfiles.verification,
    })
    .from(agentProfiles);
  return new Map(
    rows.map((p) => [
      p.displayName.trim().toLowerCase(),
      { logoUrl: p.logoUrl, verified: p.verification === "verified" },
    ]),
  );
}

type Ratings = Map<string, { rating: number; reviewCount: number }>;

/** Every agent's score in one query. Approved reviews only. */
async function loadRatings(): Promise<Ratings> {
  if (!isDatabaseConfigured()) return new Map();
  try {
    const rows = await db
      .select({
        key: agentReviews.agentKey,
        rating: avg(agentReviews.rating),
        reviewCount: count(),
      })
      .from(agentReviews)
      .where(eq(agentReviews.status, "approved"))
      .groupBy(agentReviews.agentKey);
    return new Map(
      rows.map((r) => [
        r.key,
        { rating: Math.round(Number(r.rating) * 10) / 10, reviewCount: r.reviewCount },
      ]),
    );
  } catch (error) {
    // 42P01: migration 003 has not been run. The directory still works.
    const code = (error as { cause?: { code?: string } }).cause?.code;
    if (code !== "42P01") throw error;
    console.error("agent_reviews is missing. Run db/migrations/003_agent_reviews.sql.");
    return new Map();
  }
}

export async function getAgents(): Promise<Agent[]> {
  const listings = await getPublicListings();
  const [profiles, ratings] = await Promise.all([loadProfiles(), loadRatings()]);
  const byKey = new Map<string, Agent>();

  for (const l of listings) {
    const key = agentKey(l);
    if (!key) continue;

    let agent = byKey.get(key);
    if (!agent) {
      const profile = profiles.get(key);
      agent = {
        key,
        name: l.sellerName!.trim(),
        sellerType: l.sellerType,
        phone: null,
        districts: [],
        count: 0,
        minPrice: l.priceUGX,
        maxPrice: l.priceUGX,
        logoUrl: profile?.logoUrl ?? null,
        verified: profile?.verified ?? false,
        rating: ratings.get(key)?.rating ?? null,
        reviewCount: ratings.get(key)?.reviewCount ?? 0,
        shown: [],
      };
      byKey.set(key, agent);
    }

    agent.count += 1;
    agent.phone ??= l.sellerPhone?.trim() || null;
    agent.minPrice = Math.min(agent.minPrice, l.priceUGX);
    agent.maxPrice = Math.max(agent.maxPrice, l.priceUGX);
    if (!agent.districts.includes(l.district)) agent.districts.push(l.district);
    if (l.photos[0] && agent.shown.length < SHOWN) {
      agent.shown.push({ id: l.id, title: l.title, photo: l.photos[0] });
    }
  }

  return [...byKey.values()]
    .map((a) => ({ ...a, districts: a.districts.sort() }))
    // Verified first, then most listings, then alphabetically: a stable
    // order, so the page does not reshuffle between builds.
    .sort(
      (a, b) =>
        Number(b.verified) - Number(a.verified) ||
        b.count - a.count ||
        a.name.localeCompare(b.name),
    );
}
