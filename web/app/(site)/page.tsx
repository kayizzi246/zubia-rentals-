import Form from "next/form";
import Link from "next/link";
import { ArrowRight, Search } from "lucide-react";
import { FeaturedCarousel } from "@/components/home/FeaturedCarousel";
import { AnimatedSearchInput } from "@/components/home/AnimatedSearchInput";
import { HeroBackdrop } from "@/components/home/HeroBackdrop";
import { HeroTypeSelect } from "@/components/home/HeroTypeSelect";
import { getPublicListings } from "@/lib/data/listings";
import { LISTING_TYPES } from "@/lib/search";
import type { Listing, ListingType } from "@/lib/types";

/*
  The home page is deliberately plain: white throughout, one accent
  colour, and whitespace rather than fills or rules to separate the
  sections. Anything decorative that was here before - the photographic
  hero, the coloured bands, the oversized counts - has been taken out.
*/

/*
  Fuller wording than LISTING_TYPES carries.

  "Rent" and "Buy" are right on a filter chip, where the surrounding
  controls supply the context. Standing alone in the hero they read as
  commands rather than choices, and "Land" does not say whether it is
  for sale or for lease. These are the same three values, spelled out.
*/
const HERO_TYPE_LABELS: Record<ListingType, string> = {
  rent: "For rent",
  buy: "For sale",
  land: "Land for sale",
};


/*
  One colour each, at full strength: the card is the colour, with white
  type on it and a white button. Primary green, clay and ink - three
  depths rather than three hues, so the row reads as one family. White
  clears 4.5:1 on all three (6.47, 5.98 and 15.45).
*/
const TILES = [
  {
    title: "Buy a home",
    body: "Tenure and title status, on every one.",
    cta: "Browse homes",
    href: "/search?type=buy",
    icon: "M4 11 12 4l8 7v9H4z M10 20v-5h4v5",
    card: "bg-primary",
    button: "bg-white text-primary hover:bg-primary-tint",
  },
  {
    title: "Rent a home",
    body: "Single rooms to family houses.",
    cta: "Find rentals",
    href: "/search?type=rent",
    icon: "M5 20V6h14v14 M9 10h2 M13 10h2 M9 14h2 M13 14h2",
    card: "bg-clay",
    button: "bg-white text-clay hover:bg-clay-tint",
  },
  {
    title: "Sell or list",
    body: "Pay per listing, or take a monthly plan.",
    cta: "See plans",
    href: "/pricing",
    icon: "M4 20h16 M6 20V9l6-5 6 5v11 M12 9v6 M9 12h6",
    card: "bg-ink",
    button: "bg-white text-ink hover:bg-surface",
  },
];

/**
 * How many cards a rail holds.
 *
 * Twelve is three or four pages on a desktop screen. Past that nobody
 * scrolls, and every extra card is another photo the browser downloads on
 * a connection that is paying for it by the megabyte.
 */
const RAIL_SIZE = 12;

/**
 * The recommended rail: what to put in front of someone who has just
 * arrived and has not told us anything about themselves yet.
 *
 * No personal data exists on a first visit, so "recommended" here means
 * the best honest guess: the hand-picked listings first, then a rotation
 * through rentals, homes and land so the rail shows that the site covers
 * all three rather than burying two of them below the fold.
 *
 * TODO: once saved listings and searches are stored per account, weight
 * this by what the person has actually looked at.
 */
function recommend(all: Listing[]): Listing[] {
  const picked = all.filter((l) => l.featured).slice(0, 4);

  const pools: Record<ListingType, Listing[]> = {
    rent: all.filter((l) => l.type === "rent" && !l.featured),
    buy: all.filter((l) => l.type === "buy" && !l.featured),
    land: all.filter((l) => l.type === "land" && !l.featured),
  };

  const order: ListingType[] = ["rent", "buy", "land"];
  let turn = 0;
  while (picked.length < RAIL_SIZE && order.some((t) => pools[t].length > 0)) {
    const next = pools[order[turn % order.length]].shift();
    if (next) picked.push(next);
    turn += 1;
  }

  return picked;
}

/** Title, a reason to care, and nothing else unless it earns its place. */
function SectionHead({
  title,
  accent,
  blurb,
  action,
}: {
  title: string;
  /** Second clause, set in the primary green. */
  accent?: string;
  /** One line saying why these listings and not others. */
  blurb?: string;
  action?: { href: string; label: string };
}) {
  return (
    <div className="mb-5 flex items-end justify-between gap-6">
      <div>
        <h2 className="font-display text-[21px] font-black leading-[1.15] text-ink md:text-[24px]">
          {title} {accent && <span className="text-primary">{accent}</span>}
        </h2>
        {blurb && (
          <p className="mt-1.5 max-w-xl text-[13.5px] leading-relaxed text-subtle">
            {blurb}
          </p>
        )}
      </div>
      {action && (
        <Link
          href={action.href}
          className="hidden shrink-0 items-center gap-1 text-[14px] font-semibold text-primary hover:underline sm:flex"
        >
          {action.label}
          <ArrowRight className="size-4" />
        </Link>
      )}
    </div>
  );
}

export default async function HomePage() {
  const listings = await getPublicListings();

  const recommended = recommend(listings);

  /*
    A listing may only appear once on the page: two cards with the same
    id would mean two elements carrying the same anchor id, and
    #listing-x would stop working.
  */
  const alreadyShown = new Set(recommended.map((l) => l.id));

  /*
    The second rail is priced, not categorised. Rent is the decision most
    people arrive here to make, and the number at the top of the card is
    what they decide on, so the cheapest rentals go first.
  */
  const affordable = listings
    .filter((l) => l.type === "rent" && !alreadyShown.has(l.id))
    .sort((a, b) => a.priceUGX - b.priceUGX)
    .slice(0, RAIL_SIZE);

  affordable.forEach((l) => alreadyShown.add(l.id));

  /*
    The third rail is the promise the whole product rests on: these are
    the ones whose title was actually searched at the registry.

    Not filtered by type on purpose. Everything else on this page splits
    rent from buy from land; this one cuts across all three, because
    "the papers are in order" is the question every Ugandan buyer and
    tenant asks regardless of what they are after.
  */
  const checked = listings
    .filter((l) => l.titleChecked && !alreadyShown.has(l.id))
    .slice(0, RAIL_SIZE);

  return (
    <main className="flex-1 bg-white">
      {/*
        Hero as a flat blue band with the search bar straddling its
        bottom edge — the booking-site pattern.

        The photograph is gone, and that is the change. A scrim over a
        photo can only ever be a compromise: it has to be heavy enough
        for white text to clear 4.5:1 everywhere, by which point the
        photo it is darkening is barely visible. Flat colour gives
        9.34:1 for free and loads nothing, so the hero no longer costs
        a 200 KB image before the first listing appears.

        Two elements, not one, because the search bar has to overlap:
        the blue panel ends, and the bar is pulled back up over it. A
        single padded element could not do that, since a background
        paints the padding box too. The pull is flow-based rather than
        absolute, so the bar still reserves its own height and nothing
        below it collides when the fields stack on a phone.

        The words keep to the same 1500px column as every section
        below, so the headline lines up with "Recommended." instead of
        drifting to the screen edge on a wide monitor.
      */}
      <section>
        {/* relative + isolate so the backdrop sits behind the words
            and its z-index cannot escape the band. */}
        <div className="relative isolate overflow-hidden bg-primary-dark pt-20 pb-28 md:pt-24 md:pb-32">
          <HeroBackdrop />
          <div className="relative mx-auto w-full max-w-[1500px] px-4 sm:px-6 lg:px-8">
            <h1 className="max-w-3xl font-display text-[28px] font-extrabold leading-[1.05] tracking-[-0.03em] text-white sm:text-[35px] md:text-[42px]">
              Homes. Rentals. Land. All of Uganda.
            </h1>
            <p className="mt-4 max-w-xl text-[15px] leading-relaxed text-white/90">
              Tenure, title status and the real move-in cost on every listing.
            </p>
          </div>
        </div>

        {/*
          The amber frame is the whole trick: a 4px band of the action
          colour around white fields, which is what makes the bar read
          as the thing to use rather than a strip of decoration.

          The button inside it is blue, and that is a deliberate break
          from "buttons are amber". The frame is already carrying that
          job, and an amber button flush inside an amber frame merges
          into one amber block — the rule exists to make the action
          findable, and here following it to the letter would do the
          opposite.

          next/form rather than a bare <form>: it is the documented way
          to drive URL search params, and it adds prefetching and
          client-side navigation on submit while still working with
          JavaScript off, which a GET form already did.
        */}
        {/*
          relative z-10, and it is load-bearing.

          The bar overlaps the band by half its height. A positioned
          element paints above its static siblings regardless of DOM
          order, so the moment the band above gained `relative` for the
          backdrop, it started painting over the top half of this bar —
          cutting the field and its text clean in two. Positioning the
          bar too, with a z-index, puts the order back under control
          instead of leaving it to which element happens to be
          positioned.
        */}
        <div className="relative z-10 mx-auto -mt-8 w-full max-w-[1500px] px-4 sm:px-6 lg:px-8">
          <Form
            action="/search"
            role="search"
            className="flex flex-col gap-2 rounded-xl bg-action p-1.5 shadow-[0_10px_30px_-10px_rgb(13_27_42/0.45)] sm:flex-row"
          >
            {/*
              The field and the type sit in ONE white block, divided by
              a hairline, rather than floating as two boxes with amber
              between them. They are two halves of a single question —
              what, and where — and the old gap made them read as two
              unrelated controls that happened to be adjacent.

              The button stays separate, because it is the only thing
              here that does something.
            */}
            <div className="flex min-w-0 flex-1 flex-col divide-y divide-line overflow-hidden rounded-lg bg-white sm:flex-row sm:divide-x sm:divide-y-0">
              <label htmlFor="hero-q" className="sr-only">
                Area, district or keyword
              </label>
              <AnimatedSearchInput
                id="hero-q"
                name="q"
                staticPlaceholder="Enter an area, district or keyword, e.g. Ntinda"
                className="h-14 w-full min-w-0 shrink-0 bg-transparent px-4 text-[15px] text-ink outline-none placeholder:text-subtle focus-visible:outline-2 focus-visible:outline-offset-[-2px] focus-visible:outline-primary sm:h-16 sm:flex-1"
              />

              {/*
                Replaces the three pill links that used to sit under the
                bar — they pointed at the same ?type= parameter, so
                keeping both would have been two controls for one filter.

                Still the site Dropdown. It replaced a styled native
                select that worked without JavaScript; the header's
                Buy / Rent / Land links still do, so the choice is never
                actually lost.
              */}
              <HeroTypeSelect
                options={LISTING_TYPES.map((t) => ({
                  value: t.value,
                  label: HERO_TYPE_LABELS[t.value],
                }))}
              />
            </div>

            <button
              type="submit"
              className="flex h-14 shrink-0 items-center justify-center gap-2 rounded-lg bg-primary px-7 text-[15px] font-bold text-white transition-colors hover:bg-primary-dark focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white sm:h-16 sm:px-9"
            >
              <Search className="size-[18px]" aria-hidden="true" />
              Search
            </button>
          </Form>
        </div>
      </section>

      {/*
        Three rails, each answering a different question: what is there,
        what can I afford, and which of these have papers I can trust.
        A fourth would push the three ways in below fifty photos, and a
        rail nobody reaches is a rail nobody sees.

        No rail repeats a listing: two cards with the same id would mean
        two elements carrying the same anchor id, and #listing-x would
        stop working.
      */}
      {recommended.length > 0 && (
        <section className="mx-auto max-w-[1500px] px-4 sm:px-6 lg:px-8 pt-8 md:pt-10">
          <SectionHead
            title="Recommended"
            action={{ href: "/search", label: "Browse everything" }}
          />
          <FeaturedCarousel listings={recommended} label="Recommended listings" />
        </section>
      )}

      {affordable.length > 0 && (
        <section className="mx-auto max-w-[1500px] px-4 sm:px-6 lg:px-8 pt-10 md:pt-12">
          <SectionHead
            title="Cheapest rentals"
            action={{ href: "/search?type=rent", label: "All rentals" }}
          />
          <FeaturedCarousel listings={affordable} label="Rentals on a budget" />
        </section>
      )}

      {checked.length > 0 && (
        <section className="mx-auto max-w-[1500px] px-4 sm:px-6 lg:px-8 pt-10 md:pt-12">
          <SectionHead
            title="Title checked"
            action={{ href: "/search?title=1", label: "All title-checked" }}
          />
          <FeaturedCarousel listings={checked} label="Title checked listings" />
        </section>
      )}

      {/* Buy / Rent / Sell */}
      <section className="mx-auto max-w-[1500px] px-4 sm:px-6 lg:px-8 pb-16 pt-6 md:pb-20 md:pt-8">
        <div className="grid gap-6 md:grid-cols-3">
          {TILES.map((tile) => (
            <div
              key={tile.title}
              /*
                What makes a solid panel look expensive rather than printed:
                light falling from above, a hairline where the top edge
                catches it, a ink-tinted layered shadow instead of one black
                blur, and a slow lift on hover.
              */
              className={`group relative isolate flex flex-col items-center overflow-hidden rounded-[20px] px-8 py-12 text-center ring-1 ring-inset ring-white/15 shadow-[0_1px_2px_rgb(16_41_31/0.06),0_12px_32px_-10px_rgb(16_41_31/0.18)] transition-all duration-500 ease-out hover:-translate-y-1.5 hover:ring-white/25 hover:shadow-[0_2px_6px_rgb(16_41_31/0.10),0_28px_60px_-14px_rgb(16_41_31/0.30)] ${tile.card}`}
            >
              <span
                aria-hidden="true"
                className="pointer-events-none absolute inset-x-0 top-0 -z-10 h-2/3 bg-linear-to-b from-white/14 to-transparent"
              />
              <span
                aria-hidden="true"
                className="pointer-events-none absolute inset-x-0 top-0 h-px bg-white/30"
              />

              {/*
                Frosted disc rather than a solid white one: the colour shows
                through it, so the icon belongs to the card instead of sitting
                on top of it.
              */}
              <span className="flex size-[60px] items-center justify-center rounded-full bg-white/12 text-white ring-1 ring-inset ring-white/30 transition-all duration-500 group-hover:bg-white/20 group-hover:ring-white/55">
                <svg
                  viewBox="0 0 24 24"
                  className="size-7"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  aria-hidden="true"
                >
                  <path d={tile.icon} />
                </svg>
              </span>

              <h3 className="mt-6 font-display text-[18px] font-extrabold tracking-[-0.02em] text-white">
                {tile.title}
              </h3>
              <p className="mb-8 mt-2.5 max-w-[30ch] flex-1 text-[13.5px] leading-[1.65] text-white/80">
                {tile.body}
              </p>

              {/* The arrow opens up on hover, so the card answers the cursor. */}
              <Link
                href={tile.href}
                className={`inline-flex min-h-11 items-center gap-2 rounded-full px-7 text-[13.5px] font-semibold tracking-tight shadow-[0_2px_8px_rgb(16_41_31/0.20)] transition-all duration-300 ease-out hover:gap-3 hover:shadow-[0_6px_18px_rgb(16_41_31/0.30)] ${tile.button}`}
              >
                {tile.cta}
                <ArrowRight className="size-4" />
              </Link>
            </div>
          ))}
        </div>
      </section>

    </main>
  );
}
