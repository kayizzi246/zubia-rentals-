import Image from "next/image";
import Form from "next/form";
import Link from "next/link";
import { ArrowRight, Search, ShieldCheck } from "lucide-react";
import { FeaturedCarousel } from "@/components/home/FeaturedCarousel";
import { AnimatedSearchInput } from "@/components/home/AnimatedSearchInput";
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
  Three photographic category cards, in the same language as the hero:
  a real place, a dark bottom-up gradient, white type over it, and the
  same hover zoom-and-lift the listing cards carry. The old flat tint
  bands read as a separate, calmer design the moment the hero became a
  photograph; these tie the page together top to bottom.

  Each photo is decorative, so its alt is empty and the gradient does
  not have to clear AA over the image - only over the bottom band where
  the text sits, which from-ink/92 does with room to spare.
*/
const TILES = [
  {
    title: "Buy a home",
    body: "Tenure and title status on every one.",
    cta: "Browse homes",
    href: "/search?type=buy",
    icon: "M4 11 12 4l8 7v9H4z M10 20v-5h4v5",
    photo: "/sample/photos/house-2.webp",
  },
  {
    title: "Rent a home",
    body: "Single rooms to whole family houses.",
    cta: "Find rentals",
    href: "/search?type=rent",
    icon: "M5 20V6h14v14 M9 10h2 M13 10h2 M9 14h2 M13 14h2",
    photo: "/sample/photos/apartment-1.webp",
  },
  {
    title: "Sell or list",
    body: "Pay per listing, or take a monthly plan.",
    cta: "See plans",
    href: "/pricing",
    icon: "M4 20h16 M6 20V9l6-5 6 5v11 M12 9v6 M9 12h6",
    photo: "/sample/photos/house-6.webp",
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
        Hero as a full-bleed photograph, the way every big property brand
        opens — a real place behind the search, not a flat panel.

        The photo was taken out once, for a real reason: a scrim heavy
        enough for white text to clear 4.5:1 over ANY part of a photo
        darkens it until there is nothing left to see, and flat colour
        gives that contrast for free and loads nothing. That reasoning
        was about a scrim spread evenly over the whole image. The answer
        is to stop doing that.

        Two gradients, both directional, instead of one flat wash:

          - bottom-up, heaviest at the base (from-ink/90), because the
            headline and the search bar sit at the BOTTOM. That is the
            only band that has to carry white text, so that is the only
            band darkened hard. Measured on the built page, not guessed.

          - left-to-right, a lighter wash, so the first words of the
            headline keep their contrast while the right of the frame -
            the sky, the house - stays clear and bright.

        The top two-thirds of the photo are barely touched. You see the
        place. The text still clears AA where it sits. One image, served
        resized and re-encoded by next/image at quality 72, on the one
        page where a photograph earns its weight.
      */}
      <section className="relative isolate overflow-hidden">
        <Image
          src="/sample/photos/house-5.webp"
          alt=""
          fill
          priority
          sizes="100vw"
          quality={72}
          className="-z-20 object-cover object-center"
        />
        {/* The two directional gradients. See the note above. */}
        <div
          aria-hidden="true"
          className="absolute inset-0 -z-10 bg-gradient-to-t from-ink/90 via-ink/50 to-ink/15"
        />
        <div
          aria-hidden="true"
          className="absolute inset-0 -z-10 bg-gradient-to-r from-ink/60 via-ink/20 to-transparent"
        />

        <div className="mx-auto flex min-h-[540px] max-w-[1500px] flex-col justify-end px-4 pb-10 pt-28 sm:min-h-[580px] sm:px-6 md:min-h-[640px] md:pb-14 lg:px-8">
          <p className="mb-3 flex items-center gap-2 text-[12px] font-semibold uppercase tracking-[0.14em] text-white/80">
            <ShieldCheck className="size-4 text-mint" aria-hidden="true" />
            Uganda&rsquo;s property marketplace
          </p>
          <h1 className="max-w-3xl font-display text-[32px] font-black leading-[1.03] tracking-[-0.03em] text-white drop-shadow-sm sm:text-[42px] md:text-[54px]">
            Homes. Rentals. Land.
            <span className="block text-mint">All of Uganda.</span>
          </h1>
          <p className="mt-4 max-w-xl text-[15px] leading-relaxed text-white/90 sm:text-[16px]">
            Tenure, title status and the real move-in cost on every listing —
            so you know what you are paying for before you pay.
          </p>

          {/*
            A clean, elevated white bar on the photo, not an amber frame.

            The amber frame was the old hero's way of saying "use this":
            it had to shout because it sat on a flat panel that gave it
            nothing. On a photograph the bar floats, and a strong shadow
            plus a white fill is all the separation it needs — amber on a
            photo reads as a warning, not an invitation. The one action
            colour is carried where it belongs, on the Search button, in
            the brand green a big brand leads with.

            next/form drives the URL params with client-side navigation
            and prefetch, and still submits as a plain GET with
            JavaScript off.
          */}
          <Form
            action="/search"
            role="search"
            className="mt-7 flex max-w-3xl flex-col gap-2 rounded-2xl bg-white/95 p-2 shadow-[0_24px_60px_-18px_rgb(13_27_42/0.65)] ring-1 ring-black/5 backdrop-blur-sm sm:flex-row sm:items-center"
          >
            <div className="flex min-w-0 flex-1 flex-col divide-y divide-line overflow-hidden rounded-xl sm:flex-row sm:divide-x sm:divide-y-0">
              <label htmlFor="hero-q" className="sr-only">
                Area, district or keyword
              </label>
              <AnimatedSearchInput
                id="hero-q"
                name="q"
                staticPlaceholder="Enter an area, district or keyword, e.g. Ntinda"
                className="h-14 w-full min-w-0 shrink-0 bg-transparent px-4 text-[15px] text-ink outline-none placeholder:text-subtle focus-visible:outline-2 focus-visible:outline-offset-[-2px] focus-visible:outline-primary sm:h-[60px] sm:flex-1"
              />
              <HeroTypeSelect
                options={LISTING_TYPES.map((t) => ({
                  value: t.value,
                  label: HERO_TYPE_LABELS[t.value],
                }))}
              />
            </div>

            <button
              type="submit"
              className="flex h-14 shrink-0 items-center justify-center gap-2 rounded-xl bg-primary px-7 text-[15px] font-bold text-white transition-colors hover:bg-primary-dark focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white sm:h-[60px] sm:px-9"
            >
              <Search className="size-[18px]" aria-hidden="true" />
              Search
            </button>
          </Form>

          {/*
            Quick district links under the bar: density and utility in
            the same move. Somebody who knows they want Kampala should
            not have to type it.
          */}
          <div className="mt-5 flex flex-wrap items-center gap-2">
            <span className="text-[12px] font-medium uppercase tracking-wide text-white/60">
              Popular
            </span>
            {["Kampala", "Wakiso", "Entebbe", "Mukono"].map((district) => (
              <Link
                key={district}
                href={`/search?type=rent&district=${district}`}
                className="rounded-full border border-white/30 bg-white/5 px-3 py-1 text-[12.5px] font-medium text-white backdrop-blur-sm transition-colors hover:border-white hover:bg-white/15"
              >
                {district}
              </Link>
            ))}
          </div>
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
        <section className="mx-auto max-w-[1500px] px-4 pt-12 sm:px-6 md:pt-14 lg:px-8">
          <SectionHead
            title="Recommended"
            action={{ href: "/search", label: "Browse everything" }}
          />
          <FeaturedCarousel listings={recommended} label="Recommended listings" />
        </section>
      )}

      {affordable.length > 0 && (
        <section className="mx-auto max-w-[1500px] px-4 pt-12 sm:px-6 md:pt-14 lg:px-8">
          <SectionHead
            title="Cheapest rentals"
            action={{ href: "/search?type=rent", label: "All rentals" }}
          />
          <FeaturedCarousel listings={affordable} label="Rentals on a budget" />
        </section>
      )}

      {checked.length > 0 && (
        <section className="mx-auto max-w-[1500px] px-4 pt-12 sm:px-6 md:pt-14 lg:px-8">
          <SectionHead
            title="Title checked"
            action={{ href: "/search?title=1", label: "All title-checked" }}
          />
          <FeaturedCarousel listings={checked} label="Title checked listings" />
        </section>
      )}

      {/*
        Buy / Rent / Sell as photographic category cards.

        These went through full-colour blocks, a coloured spine, and a
        tinted head band - each a way to code three choices apart on a
        white page. The page is not white at the top any more: the hero
        is a photograph, and against it a flat tinted card read as a
        leftover from an earlier design. So they match the hero now - a
        real place behind each, the same gradient, the same hover
        zoom-and-lift the listing cards carry. The frosted icon chip
        does the apart-coding the tint band used to.
      */}
      <section className="mx-auto max-w-[1500px] px-4 pb-16 pt-12 sm:px-6 md:pb-20 md:pt-14 lg:px-8">
        <SectionHead
          title="Buy, rent"
          accent="or list."
          blurb="Whichever side of the deal you are on, start here."
        />
        <div className="grid gap-5 md:grid-cols-3">
          {TILES.map((tile) => (
            <Link
              key={tile.title}
              href={tile.href}
              className="group relative flex h-72 flex-col justify-end overflow-hidden rounded-card shadow-[0_1px_2px_rgb(16_41_31/0.08),0_10px_24px_-10px_rgb(16_41_31/0.22)] transition-[transform,box-shadow] duration-300 ease-out hover:-translate-y-1 hover:shadow-[0_3px_6px_rgb(16_41_31/0.10),0_26px_50px_-14px_rgb(16_41_31/0.34)]"
            >
              <Image
                src={tile.photo}
                alt=""
                fill
                sizes="(min-width: 768px) 33vw, 100vw"
                quality={70}
                className="object-cover transition-transform duration-500 ease-out group-hover:scale-[1.05] motion-reduce:transition-none motion-reduce:group-hover:scale-100"
              />
              {/* Bottom-up gradient: dark where the words are, clear up top. */}
              <span
                aria-hidden="true"
                className="absolute inset-0 bg-gradient-to-t from-ink/92 via-ink/45 to-ink/5"
              />

              {/* A frosted category chip, so the three read apart at a glance. */}
              <span
                aria-hidden="true"
                className="absolute left-4 top-4 flex size-11 items-center justify-center rounded-full bg-white/15 text-white ring-1 ring-white/30 backdrop-blur-sm"
              >
                <svg
                  viewBox="0 0 24 24"
                  className="size-6"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.6"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d={tile.icon} />
                </svg>
              </span>

              <span className="relative p-5">
                <span className="block font-display text-[21px] font-extrabold tracking-[-0.02em] text-white">
                  {tile.title}
                </span>
                <span className="mt-1 block text-[13.5px] leading-relaxed text-white/85">
                  {tile.body}
                </span>
                <span className="mt-3.5 inline-flex items-center gap-1.5 text-[14px] font-bold text-white">
                  {tile.cta}
                  <ArrowRight
                    className="size-4 transition-transform duration-300 group-hover:translate-x-1"
                    aria-hidden="true"
                  />
                </span>
              </span>
            </Link>
          ))}
        </div>
      </section>

    </main>
  );
}
