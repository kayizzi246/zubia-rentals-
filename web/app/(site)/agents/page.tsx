import type { Metadata } from "next";
import Link from "next/link";
import { Phone } from "lucide-react";
import { getPublicListings } from "@/lib/data/listings";
import type { Listing, SellerType } from "@/lib/types";

export const metadata: Metadata = {
  title: "Find an agent | Zubia",
  description:
    "Agencies and brokers with homes, rentals and land listed on Zubia, and the districts each one works in.",
};

/*
  The directory is derived, not stored.

  There is no agents table. Every professional on Zubia is already on
  the listings they posted, so this page groups approved listings by
  seller and counts them. That means it can never drift out of date or
  show someone with nothing to offer: an agent appears here because
  they have live listings, and disappears when they do not.

  It also means what you see is limited to what a listing carries - a
  name, a phone and a district. No photo, no blurb, no star rating. A
  rating invented out of listing counts would be worse than none.
*/

/** Only the professionals. An owner selling their own house is not an agent. */
const AGENT_TYPES: SellerType[] = ["agency", "broker"];

const TYPE_LABELS: Record<string, string> = {
  agency: "Agency",
  broker: "Broker",
};

interface Agent {
  name: string;
  sellerType: SellerType;
  phone: string | null;
  districts: string[];
  count: number;
}

function buildDirectory(listings: Listing[]): Agent[] {
  const byName = new Map<string, Agent>();

  for (const l of listings) {
    if (!AGENT_TYPES.includes(l.sellerType)) continue;

    const name = l.sellerName?.trim();
    // No name, no entry. A card reading "Call this agent" with nobody
    // on it is worse than leaving the listing out of the directory.
    if (!name) continue;

    // Keyed case-insensitively so "Kampala Homes" and "kampala homes"
    // are one agent, but the first spelling seen is the one shown.
    const key = name.toLowerCase();
    const found = byName.get(key);

    if (found) {
      found.count += 1;
      found.phone ??= l.sellerPhone?.trim() || null;
      if (!found.districts.includes(l.district)) {
        found.districts.push(l.district);
      }
      continue;
    }

    byName.set(key, {
      name,
      sellerType: l.sellerType,
      phone: l.sellerPhone?.trim() || null,
      districts: [l.district],
      count: 1,
    });
  }

  return [...byName.values()]
    .map((a) => ({ ...a, districts: a.districts.sort() }))
    // Most listings first, then alphabetically so the order is stable
    // between builds rather than following insertion order.
    .sort((a, b) => b.count - a.count || a.name.localeCompare(b.name));
}

export default async function AgentsPage() {
  const agents = buildDirectory(await getPublicListings());

  return (
    <main className="mx-auto w-full max-w-[1500px] flex-1 px-4 py-8 md:py-10">
      <h1 className="font-display text-3xl font-extrabold tracking-tight text-ink">
        Find an agent
      </h1>
      <p className="mt-2 max-w-2xl text-[15px] leading-relaxed text-subtle">
        Agencies and brokers with property listed on Zubia right now.
        Everyone here has live listings, and the districts shown are the
        ones they are actually working in.
      </p>

      {agents.length === 0 ? (
        <div className="mt-8 rounded-card border border-line bg-surface p-8 text-center">
          <p className="font-display text-lg font-bold text-ink">
            No agents listed yet
          </p>
          <p className="mx-auto mt-2 max-w-md text-[14px] text-subtle">
            This page fills up as agencies and brokers post listings.
            Browse what is on the market in the meantime.
          </p>
          <Link
            href="/search"
            className="mt-5 inline-flex min-h-11 items-center rounded-lg bg-action px-5 text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
          >
            Browse listings
          </Link>
        </div>
      ) : (
        <ul className="mt-8 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {agents.map((agent) => (
            <li
              key={agent.name}
              className="flex flex-col rounded-card border border-line bg-white p-5"
            >
              <p className="text-[11px] font-semibold uppercase tracking-[0.12em] text-clay">
                {TYPE_LABELS[agent.sellerType] ?? agent.sellerType}
              </p>
              <p className="mt-1 font-display text-lg font-bold text-ink">
                {agent.name}
              </p>
              <p className="mt-1 text-[13px] text-subtle">
                {agent.count} live {agent.count === 1 ? "listing" : "listings"}
              </p>
              <p className="mt-2 text-[13px] leading-relaxed text-subtle">
                {agent.districts.join(", ")}
              </p>

              {agent.phone ? (
                <a
                  href={`tel:+${agent.phone}`}
                  className="mt-4 inline-flex min-h-11 items-center justify-center gap-2 rounded-lg bg-action px-4 text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
                >
                  <Phone className="size-4" aria-hidden="true" />
                  Call {agent.name}
                </a>
              ) : (
                /*
                  Shown rather than hidden. An agent with no number on
                  file is a gap in the data, and a card that silently
                  drops its only action looks broken instead.
                */
                <p className="mt-4 text-[13px] text-subtle">
                  No phone number on file.
                </p>
              )}
            </li>
          ))}
        </ul>
      )}
    </main>
  );
}
