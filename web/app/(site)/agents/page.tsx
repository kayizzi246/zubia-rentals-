import type { Metadata } from "next";
import Form from "next/form";
import Link from "next/link";
import { eq } from "drizzle-orm";
import { BadgeCheck, Phone, Search } from "lucide-react";
import { db, isDatabaseConfigured } from "@/lib/db";
import { agentProfiles } from "@/lib/db/schema";
import { getPublicListings } from "@/lib/data/listings";
import { formatPriceShort } from "@/lib/format";
import { DISTRICTS } from "@/lib/search";
import type { Listing, SellerType } from "@/lib/types";

/*
  Rendered per request, not prerendered.

  The page reads searchParams for the filters and queries agent_profiles
  live. Under Cache Components that combination cannot be prerendered,
  and the alternative -- wrapping it in Suspense -- would mean a
  directory that pops in after an empty shell, on connections where that
  gap is long.
*/
export const instant = false;

export const metadata: Metadata = {
  title: "Find an agent | Zubia",
  description:
    "Agencies, brokers and developers with property listed on Zubia, the districts each one works in and what they list.",
};

/*
  The directory is derived from listings, then enriched.

  There is an agent_profiles table now, but almost every listing on the
  site predates it and belongs to no account — so a profile-only
  directory would be an empty page next to fifty live listings. Grouping
  approved listings by seller name keeps it populated today, and the
  profile join means a real agent account brings its logo, its verified
  mark and its own name the moment it has one.

  WHAT THIS PAGE DELIBERATELY DOES NOT SHOW

  The portal this is modelled on puts a star rating and "47 sales last
  12 months" on every card. Zubia records neither: no reviews, and no
  completed transactions — the site lists property, it does not close
  deals. Printing a rating would be inventing reviews, and a sales
  figure would be inventing a track record. Both are the sort of thing
  people choose an agent on.

  So the card carries only what the listings actually prove: how much
  is live, where, in what price range, and whether Zubia has verified
  the account. Those are real, and they are checkable.
*/

const TYPE_LABELS: Record<SellerType, string> = {
  agency: "Agency",
  broker: "Broker",
  developer: "Developer",
  owner: "Owner",
};

/** Professionals only. Someone selling their own house is not an agent. */
const AGENT_TYPES: SellerType[] = ["agency", "broker", "developer"];

interface Agent {
  key: string;
  name: string;
  sellerType: SellerType;
  phone: string | null;
  districts: string[];
  types: Set<Listing["type"]>;
  count: number;
  minPrice: number;
  maxPrice: number;
  logoUrl: string | null;
  verified: boolean;
}

function buildDirectory(
  listings: Listing[],
  profiles: Map<string, { logoUrl: string | null; verified: boolean }>,
): Agent[] {
  const byName = new Map<string, Agent>();

  for (const l of listings) {
    if (!AGENT_TYPES.includes(l.sellerType)) continue;
    const name = l.sellerName?.trim();
    // No name, no entry: a card reading "Call this agent" with nobody
    // on it is worse than leaving the listing out.
    if (!name) continue;

    const key = name.toLowerCase();
    const found = byName.get(key);

    if (found) {
      found.count += 1;
      found.phone ??= l.sellerPhone?.trim() || null;
      if (!found.districts.includes(l.district)) found.districts.push(l.district);
      found.types.add(l.type);
      found.minPrice = Math.min(found.minPrice, l.priceUGX);
      found.maxPrice = Math.max(found.maxPrice, l.priceUGX);
      continue;
    }

    const profile = profiles.get(key);
    byName.set(key, {
      key,
      name,
      sellerType: l.sellerType,
      phone: l.sellerPhone?.trim() || null,
      districts: [l.district],
      types: new Set([l.type]),
      count: 1,
      minPrice: l.priceUGX,
      maxPrice: l.priceUGX,
      logoUrl: profile?.logoUrl ?? null,
      verified: profile?.verified ?? false,
    });
  }

  return [...byName.values()]
    .map((a) => ({ ...a, districts: a.districts.sort() }))
    // Verified first, then most listings, then alphabetically — a
    // stable order, so the page does not reshuffle between builds.
    .sort(
      (a, b) =>
        Number(b.verified) - Number(a.verified) ||
        b.count - a.count ||
        a.name.localeCompare(b.name),
    );
}

/** A deterministic tint for the initials circle, so an agent without a
 *  logo still looks like themselves rather than like everyone else. */
const TINTS = [
  "bg-primary-tint text-primary",
  "bg-clay-tint text-clay",
  "bg-sand text-ink",
  "bg-warning-tint text-warning",
];
function tintFor(key: string) {
  let n = 0;
  for (const ch of key) n = (n + ch.charCodeAt(0)) % 997;
  return TINTS[n % TINTS.length];
}
function initials(name: string) {
  return name
    .split(/\s+/)
    .slice(0, 2)
    .map((w) => w[0]?.toUpperCase() ?? "")
    .join("");
}

const CHIP =
  "flex h-10 shrink-0 items-center rounded-full border-2 px-4 text-[13px] font-bold transition-colors";

export default async function AgentsPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  const params = await searchParams;
  const q = String(params.q ?? "").trim().toLowerCase();
  const district = String(params.district ?? "");
  const kind = String(params.kind ?? "");
  const verifiedOnly = params.verified === "1";

  const listings = await getPublicListings();

  // One query for every profile, keyed by display name, so the join is
  // a map lookup rather than a query per agent.
  const profileRows = isDatabaseConfigured()
    ? await db
        .select({
          displayName: agentProfiles.displayName,
          logoUrl: agentProfiles.logoUrl,
          verification: agentProfiles.verification,
        })
        .from(agentProfiles)
    : [];
  const profiles = new Map(
    profileRows.map((p) => [
      p.displayName.trim().toLowerCase(),
      { logoUrl: p.logoUrl, verified: p.verification === "verified" },
    ]),
  );

  const all = buildDirectory(listings, profiles);
  const agents = all.filter(
    (a) =>
      (!q || a.name.toLowerCase().includes(q)) &&
      (!district || a.districts.includes(district)) &&
      (!kind || a.sellerType === kind) &&
      (!verifiedOnly || a.verified),
  );

  /** Keeps the other filters while changing one. */
  function href(patch: Record<string, string | null>) {
    const next = new URLSearchParams();
    if (q) next.set("q", q);
    if (district) next.set("district", district);
    if (kind) next.set("kind", kind);
    if (verifiedOnly) next.set("verified", "1");
    for (const [k, v] of Object.entries(patch)) {
      if (v === null) next.delete(k);
      else next.set(k, v);
    }
    const s = next.toString();
    return s ? `/agents?${s}` : "/agents";
  }

  /*
    max-w-5xl, narrower than the listing pages on purpose. These cards
    are four short lines of text; at 1500px they stretch into a mostly
    empty box with the name at one end and the Call button at the
    other. A directory is read down the page, not across it.
  */
  return (
    <main className="mx-auto w-full max-w-5xl flex-1 px-4 sm:px-6 lg:px-8 py-8">
      <h1 className="font-display text-[22px] font-black tracking-[-0.02em] text-ink md:text-[26px]">
        Estate agents in Uganda
      </h1>

      {/*
        Search and filters stick; the heading does not.

        top-16 because the site header is itself sticky at h-16 — two
        sticky blocks both claiming top-0 would overlap, and the lower
        one would slide under the upper one on scroll.

        The heading is deliberately left to scroll away. Sticking it
        too would cost another 40px of a phone screen to repeat a
        sentence the reader has already read; what they need within
        reach is the controls, not the title.

        The negative margins match the page gutter at every breakpoint,
        so the white band spans the full column. Out of step with the
        gutter, the band insets and cards show through at the edges as
        they scroll beneath it.
      */}
      <div className="sticky top-16 z-20 -mx-4 border-b border-line bg-white/95 px-4 pb-3 pt-3 backdrop-blur supports-[backdrop-filter]:bg-white/80 sm:-mx-6 sm:px-6 lg:-mx-8 lg:px-8">
        {/* A plain GET form, so it works before JavaScript does. */}
        <Form action="/agents" role="search" className="flex flex-wrap gap-2">
        {district && <input type="hidden" name="district" value={district} />}
        {kind && <input type="hidden" name="kind" value={kind} />}
        {verifiedOnly && <input type="hidden" name="verified" value="1" />}
        <label htmlFor="agent-q" className="sr-only">
          Agent or agency name
        </label>
        <input
          id="agent-q"
          name="q"
          type="search"
          defaultValue={q}
          placeholder="Agent or agency name"
          className="h-11 min-w-0 flex-1 rounded-full border-2 border-line bg-white px-4 text-[14px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none sm:max-w-sm"
        />
        <button
          type="submit"
          className="inline-flex h-11 shrink-0 items-center gap-2 rounded-lg bg-primary px-5 text-[14px] font-bold text-white hover:bg-primary-dark"
        >
          <Search className="size-4" />
          Find agent
        </button>
        </Form>

        {/*
          One scrolling row rather than wrapping. Nine chips wrapped to
          three lines on a phone would make the sticky block taller
          than the cards under it.
        */}
        <div className="no-scrollbar mt-2.5 flex gap-2 overflow-x-auto">
        <Link
          href={href({ kind: null })}
          className={`${CHIP} ${!kind ? "border-primary bg-primary/10 text-primary" : "border-line bg-white text-ink hover:border-ink/40"}`}
        >
          All
        </Link>
        {(["agency", "broker", "developer"] as SellerType[]).map((t) => (
          <Link
            key={t}
            href={href({ kind: kind === t ? null : t })}
            className={`${CHIP} ${kind === t ? "border-primary bg-primary/10 text-primary" : "border-line bg-white text-ink hover:border-ink/40"}`}
          >
            {TYPE_LABELS[t]}
          </Link>
        ))}
        <Link
          href={href({ verified: verifiedOnly ? null : "1" })}
          className={`${CHIP} gap-1.5 ${verifiedOnly ? "border-primary bg-primary/10 text-primary" : "border-line bg-white text-ink hover:border-ink/40"}`}
        >
          <BadgeCheck className="size-4" />
          Verified
        </Link>
        {DISTRICTS.map((d) => (
          <Link
            key={d}
            href={href({ district: district === d ? null : d })}
            className={`${CHIP} ${district === d ? "border-primary bg-primary/10 text-primary" : "border-line bg-white text-ink hover:border-ink/40"}`}
          >
            {d}
          </Link>
        ))}
        </div>
      </div>

      <p className="mt-4 text-[13px] font-semibold text-ink" aria-live="polite">
        {agents.length} {agents.length === 1 ? "agent" : "agents"} found
      </p>

      {agents.length === 0 ? (
        <div className="mt-6 rounded-card border border-line bg-surface p-10 text-center">
          <p className="font-display text-lg font-bold text-ink">
            No agents match that
          </p>
          <p className="mx-auto mt-2 max-w-md text-[13px] leading-relaxed text-ink">
            {all.length === 0
              ? "This page fills up as agencies, brokers and developers post listings."
              : "Try a different district, or clear the filters."}
          </p>
          <Link
            href="/agents"
            className="mt-5 inline-flex min-h-11 items-center rounded-lg bg-action px-5 text-[14px] font-bold text-ink hover:bg-action-dark hover:text-white"
          >
            {all.length === 0 ? "Browse listings" : "Clear filters"}
          </Link>
        </div>
      ) : (
        <ul className="mt-5 grid gap-3 md:grid-cols-2">
          {agents.map((a) => (
            <li
              key={a.key}
              className="flex gap-4 rounded-card bg-white p-4 shadow-[0_1px_2px_rgb(16_41_31/0.08),0_8px_20px_-8px_rgb(16_41_31/0.22)]"
            >
              <div
                className={`flex size-20 shrink-0 items-center justify-center overflow-hidden rounded-full font-display text-[22px] font-black ${tintFor(a.key)}`}
              >
                {/* Initials, not a stock photo. A face that is not
                    theirs is worse than no face. */}
                {a.logoUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img src={a.logoUrl} alt="" className="size-full object-cover" />
                ) : (
                  initials(a.name)
                )}
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="rounded bg-surface px-1.5 py-0.5 text-[10px] font-bold uppercase tracking-[0.1em] text-subtle">
                    {TYPE_LABELS[a.sellerType]}
                  </span>
                  {a.verified && (
                    <span className="inline-flex items-center gap-1 text-[11px] font-bold text-primary">
                      <BadgeCheck className="size-3.5" />
                      Verified
                    </span>
                  )}
                </div>

                <p className="mt-1 font-display text-[17px] font-extrabold leading-tight text-ink">
                  {a.name}
                </p>

                <p className="mt-1.5 text-[12.5px] text-ink">
                  UGX {formatPriceShort(a.minPrice)}
                  {a.maxPrice !== a.minPrice && ` – ${formatPriceShort(a.maxPrice)}`}{" "}
                  <span className="text-subtle">price range</span>
                </p>
                <p className="text-[12.5px] text-ink">
                  {a.count} live {a.count === 1 ? "listing" : "listings"}
                </p>
                <p className="text-[12.5px] text-clay">
                  {a.districts.join(", ")}
                </p>

                {a.phone ? (
                  <a
                    href={`tel:+${a.phone}`}
                    className="mt-2.5 inline-flex min-h-10 items-center gap-2 rounded-lg bg-action px-4 text-[13px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
                  >
                    <Phone className="size-3.5" aria-hidden="true" />
                    Call
                  </a>
                ) : (
                  <p className="mt-2.5 text-[12.5px] text-subtle">
                    No phone number on file.
                  </p>
                )}
              </div>
            </li>
          ))}
        </ul>
      )}
    </main>
  );
}
