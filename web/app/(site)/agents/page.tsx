import type { Metadata } from "next";
import Form from "next/form";
import Link from "next/link";
import Image from "next/image";
import { BadgeCheck, MapPin, MessageCircle, Phone, Search } from "lucide-react";
import { RatingLine } from "@/components/agents/Stars";
import { PageHero } from "@/components/PageHero";
import { getAgents, TYPE_LABELS } from "@/lib/data/agents";
import { formatPriceShort } from "@/lib/format";
import { DISTRICTS } from "@/lib/search";
import type { SellerType } from "@/lib/types";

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
  Ratings come only from reviews people wrote and Zubia approved. There
  is no "47 sales last 12 months", because Zubia lists property and does
  not close deals, so it has no such number to print.
*/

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
  "flex h-10 shrink-0 items-center rounded-full border-2 px-4 text-sm font-bold transition-colors";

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

  const all = await getAgents();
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
    max-w-6xl, narrower than the listing pages on purpose: at 1500px
    these cards stretch into a mostly empty box. A directory is read
    down the page, not across it.
  */
  return (
    <main className="flex-1 pb-14">
      <PageHero
        title="Find an agent"
        intro="Agencies, brokers and developers with property listed on Zubia right now."
        photo="/sample/photos/apartment-1.webp"
      />
      <div className="mx-auto w-full max-w-6xl px-4 sm:px-6 lg:px-8">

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
      <div className="sticky top-16 z-20 -mx-4 border-b border-line bg-surface/95 px-4 pb-3 pt-3 backdrop-blur sm:-mx-6 sm:px-6 lg:-mx-8 lg:px-8">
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
          className="h-11 min-w-0 flex-1 rounded-full border-2 border-line bg-white px-4 text-base text-ink placeholder:text-subtle focus:border-primary focus:outline-none sm:max-w-sm"
        />
        <button
          type="submit"
          className="inline-flex h-11 shrink-0 items-center gap-2 rounded-lg bg-primary px-5 text-base font-bold text-white hover:bg-primary-dark"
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

      <p className="mt-4 text-sm font-semibold text-ink" aria-live="polite">
        {agents.length} {agents.length === 1 ? "agent" : "agents"} found
      </p>

      {agents.length === 0 ? (
        <div className="mt-6 rounded-card bg-white p-10 shadow-card text-center">
          <p className="font-display text-lg font-bold text-ink">
            No agents match that
          </p>
          <p className="mx-auto mt-2 max-w-md text-sm leading-relaxed text-ink">
            {all.length === 0
              ? "This page fills up as agencies, brokers and developers post listings."
              : "Try a different district, or clear the filters."}
          </p>
          <Link
            href="/agents"
            className="mt-5 inline-flex min-h-11 items-center rounded-lg bg-primary px-5 text-base font-bold text-white hover:bg-primary-dark"
          >
            {all.length === 0 ? "Browse listings" : "Clear filters"}
          </Link>
        </div>
      ) : (
        <ul className="mt-5 grid gap-4 lg:grid-cols-2">
          {agents.map((a) => (
            <li
              key={a.key}
              className="flex overflow-hidden rounded-card bg-white shadow-card transition-shadow hover:shadow-card-hover"
            >
              <div className="flex min-w-0 flex-1 flex-col p-5">
                <div className="flex items-center gap-3.5">
                  <div
                    className={`flex size-14 shrink-0 items-center justify-center overflow-hidden rounded-full font-display text-xl font-black ${tintFor(a.key)}`}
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
                  <div className="min-w-0">
                    <h2 className="font-display text-xl font-extrabold leading-tight text-ink">
                      <Link href={`/agents/${encodeURIComponent(a.key)}`} className="hover:underline">
                        {a.name}
                      </Link>
                    </h2>
                    <p className="mt-1 flex flex-wrap items-center gap-x-2 text-sm text-subtle">
                      {TYPE_LABELS[a.sellerType]}
                      {a.verified && (
                        <span className="inline-flex items-center gap-1 font-bold text-primary">
                          <BadgeCheck className="size-4" aria-hidden="true" />
                          Verified
                        </span>
                      )}
                    </p>
                  </div>
                </div>

                <Link href={`/agents/${encodeURIComponent(a.key)}#reviews`} className="mt-3 w-fit hover:underline">
                  <RatingLine rating={a.rating} count={a.reviewCount} />
                </Link>

                <p className="mt-2 text-base text-ink">
                  <b>{a.count}</b> live {a.count === 1 ? "listing" : "listings"}
                  <span className="mx-2 text-line" aria-hidden="true">
                    |
                  </span>
                  <b>
                    UGX {formatPriceShort(a.minPrice)}
                    {a.maxPrice !== a.minPrice &&
                      ` to ${formatPriceShort(a.maxPrice)}`}
                  </b>
                </p>
                <p className="mt-1 flex items-center gap-1.5 text-sm text-subtle">
                  <MapPin className="size-3.5 shrink-0" aria-hidden="true" />
                  {a.districts.join(", ")}
                </p>

                {a.phone ? (
                  <div className="mt-auto flex gap-2 pt-4">
                    <a
                      href={`https://wa.me/${a.phone.replace(/\D/g, "")}`}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex min-h-11 items-center gap-2 rounded-lg bg-primary px-4 text-sm font-bold text-white transition-colors hover:bg-primary-dark"
                    >
                      <MessageCircle className="size-4" aria-hidden="true" />
                      WhatsApp
                    </a>
                    <a
                      href={`tel:+${a.phone.replace(/\D/g, "")}`}
                      className="inline-flex min-h-11 items-center gap-2 rounded-lg bg-primary-tint px-4 text-sm font-bold text-primary transition-colors hover:bg-primary/15"
                    >
                      <Phone className="size-4" aria-hidden="true" />
                      Call
                    </a>
                  </div>
                ) : (
                  <p className="mt-auto pt-4 text-sm text-subtle">
                    No phone number on file.
                  </p>
                )}
              </div>

              {/* One of their own listings, so the card shows what they
                  actually have rather than a decoration. */}
              {a.shown[0] && (
                <Link
                  href={`/listing/${a.shown[0].id}`}
                  aria-label={`See ${a.shown[0].title}`}
                  className="group relative w-28 shrink-0 overflow-hidden sm:w-48"
                >
                  <Image
                    src={a.shown[0].photo}
                    alt=""
                    fill
                    sizes="192px"
                    quality={75}
                    className="object-cover transition-transform duration-500 group-hover:scale-105"
                  />
                </Link>
              )}
            </li>
          ))}
        </ul>
      )}
      </div>
    </main>
  );
}
