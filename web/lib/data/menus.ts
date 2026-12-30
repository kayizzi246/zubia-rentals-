import "server-only";
import { cacheLife, cacheTag } from "next/cache";
import { AGENT_TYPES, agentKey } from "@/lib/data/agents";
import { getPublicListings, LISTINGS_TAG } from "@/lib/data/listings";
import { formatListingPrice, TENURE_LABELS } from "@/lib/format";
import { applyFilters, DISTRICTS, parseFilters } from "@/lib/search";
import type { Listing, ListingType, Tenure } from "@/lib/types";
import { UNIT_LABELS, UNIT_LOCAL_NAMES, UNIT_TYPES } from "@/lib/uganda";

/*
  What the header's menus hold.

  Every search in here is run against the live listings first, and one
  that finds nothing is left out. So the number beside a link is the
  number of results on the page it opens, and no menu item leads to an
  empty page.
*/

export interface MenuLink {
  label: string;
  href: string;
  /** Results behind the link. */
  count?: number;
  /** A few grey words under it. */
  note?: string;
}

export interface MenuColumn {
  title: string;
  links: MenuLink[];
}

export interface Menu {
  label: string;
  href: string;
  columns: MenuColumn[];
  /** A real listing, with its photo. */
  card?: { href: string; photo: string; title: string; note: string };
  /** A panel of words where there is no listing to show. */
  promo?: { title: string; note: string };
  cta: { label: string; href: string };
  /** Short guides along the foot of the panel. */
  guides: MenuLink[];
}

const AREAS_SHOWN = 7;

export async function getMenus(): Promise<Menu[]> {
  "use cache";
  cacheTag(LISTINGS_TAG);
  cacheLife("hours");

  const listings = await getPublicListings();

  /** A search link with its live count, or null when it finds nothing. */
  function search(label: string, query: string, note?: string): MenuLink | null {
    const count = applyFilters(listings, parseFilters(new URLSearchParams(query))).length;
    return count > 0 ? { label, href: `/search?${query}`, count, note } : null;
  }

  function column(title: string, links: (MenuLink | null)[]): MenuColumn {
    return { title, links: links.filter((l): l is MenuLink => l !== null) };
  }

  /** The areas with the most to look at, busiest first. */
  function areas(type: ListingType): MenuColumn {
    const names = [...new Set(listings.filter((l) => l.type === type).map((l) => l.area))];
    const links = names
      .map((a) => search(a, `type=${type}&q=${encodeURIComponent(a)}`))
      .filter((l): l is MenuLink => l !== null)
      .sort((a, b) => b.count! - a.count! || a.label.localeCompare(b.label));
    return { title: "Popular areas", links: links.slice(0, AREAS_SHOWN) };
  }

  /** Featured listings come first in the list, so this is one of those. */
  function card(type: ListingType): Menu["card"] {
    const l: Listing | undefined = listings.find((x) => x.type === type && x.photos[0]);
    return l && {
      href: `/listing/${l.id}`,
      photo: l.photos[0],
      title: formatListingPrice(l),
      note: l.title,
    };
  }

  function seeAll(type: ListingType, one: string, many: string): Menu["cta"] {
    const n = listings.filter((l) => l.type === type).length;
    return {
      label: n === 0 ? `Search ${many}` : `See all ${n} ${n === 1 ? one : many}`,
      href: `/search?type=${type}`,
    };
  }

  // Agents, counted the way the directory counts them.
  const agents = new Map<string, { name: string; kind: string; count: number; districts: Set<string> }>();
  for (const l of listings) {
    const key = agentKey(l);
    if (!key) continue;
    const a = agents.get(key) ?? {
      name: l.sellerName!.trim(),
      kind: l.sellerType,
      count: 0,
      districts: new Set<string>(),
    };
    a.count += 1;
    a.districts.add(l.district);
    agents.set(key, a);
  }
  const agentList = [...agents.values()];
  const agentLink = (label: string, href: string, count: number): MenuLink | null =>
    count > 0 ? { label, href, count } : null;
  const KINDS: Record<string, string> = {
    agency: "Agencies",
    broker: "Brokers",
    developer: "Developers",
  };

  const menus: Menu[] = [
    {
      label: "Buy",
      href: "/search?type=buy",
      columns: [
        column("Bedrooms", [
          search("2 or more", "type=buy&beds=2"),
          search("3 or more", "type=buy&beds=3"),
          search("4 or more", "type=buy&beds=4"),
          search("5 or more", "type=buy&beds=5"),
        ]),
        areas("buy"),
        column("Price", [
          search("Under UGX 200M", "type=buy&max=200000000"),
          search("UGX 200M to 500M", "type=buy&min=200000000&max=500000000"),
          search("UGX 500M to 1B", "type=buy&min=500000000&max=1000000000"),
          search("Over UGX 1B", "type=buy&min=1000000000"),
        ]),
        column("Quick picks", [
          search("Title checked", "type=buy&title=1"),
          search("From the owner", "type=buy&seller=owner"),
          search("From developers", "type=buy&seller=developer"),
          search("Condominiums", "type=buy&tenure=condominium"),
          search("Lowest price first", "type=buy&sort=price-asc"),
        ]),
      ],
      card: card("buy"),
      cta: seeAll("buy", "home", "homes"),
      guides: [
        { label: "Buying safely", href: "/help#buying" },
        { label: "Types of tenure", href: "/help#tenure" },
      ],
    },
    {
      label: "Rent",
      href: "/search?type=rent",
      columns: [
        column(
          "Room type",
          UNIT_TYPES.map((u) =>
            // The other local names are too long for one line.
            search(UNIT_LABELS[u], `type=rent&unit=${u}`, u === "single_room" ? UNIT_LOCAL_NAMES[u] : undefined),
          ),
        ),
        areas("rent"),
        column("Rent a month", [
          search("Under UGX 300K", "type=rent&max=300000"),
          search("UGX 300K to 800K", "type=rent&min=300000&max=800000"),
          search("UGX 800K to 1.5M", "type=rent&min=800000&max=1500000"),
          search("Over UGX 1.5M", "type=rent&min=1500000"),
        ]),
        column("Quick picks", [
          search("Self-contained", "type=rent&sc=1"),
          search("From the landlord", "type=rent&seller=owner"),
          search("Move in with UGX 500K", "type=rent&movein=500000"),
          search("Move in with UGX 1.2M", "type=rent&movein=1200000"),
          search("Cheapest first", "type=rent&sort=price-asc"),
        ]),
      ],
      card: card("rent"),
      cta: seeAll("rent", "rental", "rentals"),
      guides: [
        { label: "Renting safely", href: "/help#renting" },
        { label: "What it costs to move in", href: "/help#cost" },
        { label: "Room types explained", href: "/help#rooms" },
      ],
    },
    {
      label: "Land",
      href: "/search?type=land",
      columns: [
        column(
          "Tenure",
          (Object.keys(TENURE_LABELS) as Tenure[]).map((t) =>
            search(TENURE_LABELS[t], `type=land&tenure=${t}`),
          ),
        ),
        areas("land"),
        column("Price", [
          search("Under UGX 50M", "type=land&max=50000000"),
          search("UGX 50M to 100M", "type=land&min=50000000&max=100000000"),
          search("UGX 100M to 200M", "type=land&min=100000000&max=200000000"),
          search("Over UGX 200M", "type=land&min=200000000"),
        ]),
        column("Quick picks", [
          search("Title checked", "type=land&title=1"),
          search("From the owner", "type=land&seller=owner"),
          search("Biggest plots first", "type=land&sort=size-desc"),
          search("Lowest price first", "type=land&sort=price-asc"),
        ]),
      ],
      card: card("land"),
      cta: seeAll("land", "plot", "plots"),
      guides: [
        { label: "Buying land safely", href: "/help#buying" },
        { label: "Types of tenure", href: "/help#tenure" },
      ],
    },
    {
      label: "Sell",
      href: "/pricing",
      columns: [
        {
          title: "List",
          links: [
            { label: "Add a listing", href: "/account/listings/new" },
            { label: "My listings", href: "/account/listings" },
            { label: "Plans and prices", href: "/pricing" },
          ],
        },
        {
          title: "Extras",
          links: [
            { label: "Boost a listing", href: "/pricing#extras" },
            { label: "Title check", href: "/pricing#extras" },
            { label: "Photo shoot", href: "/pricing#extras" },
          ],
        },
        {
          title: "Get help",
          links: [
            { label: "Ask an agent to sell it", href: "/agents" },
            { label: "Talk to us", href: "/contact" },
          ],
        },
      ],
      promo: {
        title: "Your first listing is free",
        note: "Live for 30 days, with up to 5 photos. Calls and WhatsApp come straight to you.",
      },
      cta: { label: "List a property", href: "/pricing" },
      guides: [],
    },
    {
      label: "Find an agent",
      href: "/agents",
      columns: [
        {
          title: "Most listings",
          links: [...agents]
            .sort(([, a], [, b]) => b.count - a.count || a.name.localeCompare(b.name))
            .slice(0, 6)
            .map(([key, a]) => ({
              label: a.name,
              href: `/agents/${encodeURIComponent(key)}`,
              count: a.count,
            })),
        },
        column(
          "Type",
          AGENT_TYPES.map((k) =>
            agentLink(KINDS[k], `/agents?kind=${k}`, agentList.filter((a) => a.kind === k).length),
          ),
        ),
        column(
          "Where they work",
          DISTRICTS.map((d) =>
            agentLink(d, `/agents?district=${d}`, agentList.filter((a) => a.districts.has(d)).length),
          ),
        ),
      ],
      promo: {
        title: "Are you an agent?",
        note: "Put your listings where people are looking, and get your own page with reviews.",
      },
      cta: { label: "See agent plans", href: "/pricing" },
      guides: [],
    },
  ];

  // A column with nothing in it is a heading over a gap.
  return menus.map((m) => ({ ...m, columns: m.columns.filter((c) => c.links.length > 0) }));
}
