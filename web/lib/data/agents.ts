import "server-only";
import { db, isDatabaseConfigured } from "@/lib/db";
import { agentProfiles } from "@/lib/db/schema";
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

  It holds only what the listings prove: how much is live, where, and in
  what price range. No ratings and no sales figures, because Zubia
  records neither, and both are things people choose an agent on.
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

export async function getAgents(): Promise<Agent[]> {
  const listings = await getPublicListings();
  const profiles = await loadProfiles();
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
