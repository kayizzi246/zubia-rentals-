import Link from "next/link";
import { ZubiaLogo } from "@/components/brand/ZubiaLogo";
import { getPublicListings } from "@/lib/data/listings";
import { DISTRICTS } from "@/lib/search";

const byDistrict = (type: string) =>
  DISTRICTS.map((d) => ({
    label: d,
    href: `/search?type=${type}&district=${d}`,
  }));

const COLUMNS = [
  { title: "Rentals in", links: byDistrict("rent") },
  { title: "Homes for sale in", links: byDistrict("buy") },
  { title: "Land for sale in", links: byDistrict("land") },
  {
    title: "Agents and owners",
    links: [
      { label: "Pricing", href: "/pricing" },
      { label: "Find an agent", href: "/agents" },
      { label: "Advertise", href: "/contact?topic=advertise" },
      { label: "Sign in", href: "/sign-in" },
    ],
  },
  {
    title: "Zubia",
    links: [
      { label: "About", href: "/about" },
      { label: "Help", href: "/help" },
      { label: "Contact us", href: "/contact" },
      { label: "Saved homes", href: "/saved" },
    ],
  },
];

const LEGAL_LINKS = [
  { label: "Terms of use", href: "/terms" },
  { label: "Privacy notice", href: "/privacy" },
  { label: "Cookies", href: "/privacy#cookies" },
];

// TODO(owner): replace each "#" with your real page, e.g.
// "https://www.facebook.com/zubiaug". Icons stay hidden until they have a real link.
const ALL_SOCIALS = [
  {
    label: "Facebook",
    href: "#",
    path: "M14 8h3V4h-3c-2.8 0-4 1.7-4 4.3V10H7v4h3v8h4v-8h3l.5-4H14V8.6c0-.4.2-.6.6-.6z",
  },
  {
    label: "Instagram",
    href: "#",
    path: "M7 3h10a4 4 0 0 1 4 4v10a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V7a4 4 0 0 1 4-4zm5 5a4 4 0 1 0 0 8 4 4 0 0 0 0-8zm5.5-2a1 1 0 1 0 0 2 1 1 0 0 0 0-2z",
    outline: true,
  },
  {
    label: "TikTok",
    href: "#",
    path: "M15 3c.3 2.4 1.8 4 4 4.2v3.2c-1.5 0-2.8-.4-4-1.2v6.3A5.5 5.5 0 1 1 9.5 10v3.3a2.3 2.3 0 1 0 2.3 2.2V3z",
  },
  {
    label: "WhatsApp",
    href: "#",
    path: "M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3zm4.4 12.4c-.2.6-1.1 1.1-1.6 1.1-.4.1-1 .1-3.1-.8-2.6-1.1-4.3-3.8-4.4-4-.1-.2-1-1.4-1-2.6s.6-1.9.9-2.1c.2-.3.5-.3.7-.3h.5c.2 0 .4 0 .6.5l.8 1.9c.1.2.1.4 0 .5l-.3.5-.4.4c-.1.2-.3.3-.1.6.2.3.8 1.3 1.7 2.1 1.2 1 2.1 1.3 2.4 1.5.3.1.5.1.6-.1l.9-1.1c.2-.3.4-.2.6-.1l1.8.9c.3.1.4.2.5.3.1.2.1.7-.1 1.3z",
  },
];
const SOCIALS = ALL_SOCIALS.filter((s) => s.href !== "#");

// Cached at build time, so the footer stays static. Updates on each deploy.
async function CopyrightYear() {
  "use cache";
  return new Date().getFullYear();
}

function StoreBadge({ store }: { store: "Google Play" | "App Store" }) {
  return (
    <span
      className="flex h-11 items-center gap-2 rounded-lg border border-white/25 px-3 text-white"
      aria-label={`${store}: coming soon`}
    >
      <svg viewBox="0 0 24 24" className="size-5" fill="currentColor" aria-hidden="true">
        {store === "Google Play" ? (
          <path d="M4 3.5v17l9-8.5zm10.4 7.2L6.5 2.4l10.3 5.9zm0 2.6-7.9 8.3 10.3-5.9zm1.4-1.3 3.4-1.9c.9.5.9 1.3 0 1.8l-3.4 2z" />
        ) : (
          <path d="M16.4 12.6c0-2.3 1.9-3.4 2-3.5a4.3 4.3 0 0 0-3.4-1.8c-1.4-.2-2.8.8-3.5.8s-1.8-.8-3-.8a4.5 4.5 0 0 0-3.8 2.3c-1.6 2.8-.4 7 1.2 9.2.8 1.1 1.7 2.3 2.8 2.3 1.2-.1 1.6-.7 3-.7s1.8.7 3 .7c1.3 0 2.1-1.1 2.8-2.2a10 10 0 0 0 1.3-2.6 4 4 0 0 1-2.4-3.7zM14.2 5.8A4 4 0 0 0 15.1 3a4.1 4.1 0 0 0-2.7 1.4 3.8 3.8 0 0 0-1 2.7 3.4 3.4 0 0 0 2.8-1.3z" />
        )}
      </svg>
      <span className="text-left leading-none">
        <span className="block text-2xs uppercase tracking-wide text-white/70">
          Coming soon to
        </span>
        <span className="text-xs font-semibold">{store}</span>
      </span>
    </span>
  );
}

/*
  Dark, and in columns.

  It was a white page's worth of centred paragraphs with the useful
  links folded away inside four drop-downs. A footer is scanned, not
  read: the links are out in the open now, the warnings are down to the
  two that matter, and the dark ground ends the page.
*/
export async function SiteFooter() {
  // Unique areas from approved listings, for the "Browse by area" row.
  // Each goes to a type that has something there, or an area with only
  // land opened on an empty list of rentals.
  const areas = [
    ...new Map((await getPublicListings()).map((l) => [l.area, l.type])),
  ].sort(([a], [b]) => a.localeCompare(b));
  const link =
    "inline-flex min-h-10 items-center text-base text-white/75 transition-colors hover:text-white hover:underline";

  return (
    <footer className="mt-auto bg-ink text-white">
      <div className="mx-auto max-w-[1500px] px-4 pt-12 sm:px-6 lg:px-8">
        <div className="grid gap-10 xl:grid-cols-[1.1fr_3fr]">
          <div>
            <Link href="/" aria-label="Zubia home" className="inline-flex">
              <ZubiaLogo tone="light" markClassName="size-10" wordClassName="text-2xl" />
            </Link>
            <p className="mt-4 max-w-sm text-base leading-relaxed text-white/75">
              Homes, rentals and land across Uganda, with the tenure and the
              real cost on every listing.
            </p>
            <div className="mt-5 flex flex-wrap gap-3">
              <StoreBadge store="Google Play" />
              <StoreBadge store="App Store" />
            </div>
            {SOCIALS.length > 0 && (
              <div className="-ml-2.5 mt-4 flex items-center gap-1">
                {SOCIALS.map((s) => (
                  <a
                    key={s.label}
                    href={s.href}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label={s.label}
                    className="flex size-11 items-center justify-center rounded-full text-white hover:bg-white/10"
                  >
                    <svg viewBox="0 0 24 24" className="size-6" fill="currentColor" fillRule="evenodd" aria-hidden="true">
                      <path d={s.path} />
                    </svg>
                  </a>
                ))}
              </div>
            )}
          </div>

          <nav
            aria-label="Footer"
            className="grid grid-cols-2 gap-x-6 gap-y-8 sm:grid-cols-3 lg:grid-cols-5"
          >
            {COLUMNS.map((c) => (
              <div key={c.title}>
                <h2 className="text-base font-bold text-white">{c.title}</h2>
                <ul className="mt-2">
                  {c.links.map((l) => (
                    <li key={l.label}>
                      <Link href={l.href} className={link}>
                        {l.label}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </nav>
        </div>

        {/* <details> opens without JavaScript. */}
        <details className="group mt-10 border-t border-white/15 py-3 [&_summary::-webkit-details-marker]:hidden">
          <summary className="flex min-h-11 w-fit cursor-pointer list-none items-center gap-2 text-base font-bold">
            Browse by area
            <span
              aria-hidden="true"
              className="text-xl leading-none text-mint transition-transform group-open:rotate-45"
            >
              +
            </span>
          </summary>
          <ul className="flex flex-wrap gap-x-5 pb-3">
            {areas.map(([a, type]) => (
              <li key={a}>
                <Link href={`/search?type=${type}&q=${encodeURIComponent(a)}`} className={link}>
                  {a}
                </Link>
              </li>
            ))}
          </ul>
        </details>

        <div className="grid gap-4 border-t border-white/15 py-7 text-sm leading-relaxed text-white/70 lg:grid-cols-[1fr_auto] lg:items-start lg:gap-12">
          <div className="max-w-3xl space-y-2">
            <p>
              Never pay before you have seen the property and the title in
              person.{" "}
              <Link
                href="/contact?topic=report"
                className="font-semibold text-mint underline-offset-2 hover:underline"
              >
                Report a suspicious listing
              </Link>
            </p>
            <p>
              Sellers, brokers, agencies and developers are responsible for
              their own listings. &quot;Title checked&quot; means the title was
              searched at the land registry on the date shown. It is not a
              guarantee of ownership.
            </p>
            <p className="font-semibold text-white">
              All listings currently shown are sample data for development.
            </p>
          </div>
          <ul className="flex flex-wrap gap-x-5">
            {LEGAL_LINKS.map((l) => (
              <li key={l.label}>
                <Link href={l.href} className="inline-flex min-h-10 items-center hover:text-white hover:underline lg:min-h-0">
                  {l.label}
                </Link>
              </li>
            ))}
          </ul>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-1 border-t border-white/15 py-5 text-xs text-white/70">
          <span>
            © <CopyrightYear /> Zubia
          </span>
          {/*
            Map credit, on every page.

            The maps no longer print this across their own corner - it
            is behind the ⓘ button there instead. OpenStreetMap data is
            ODbL and attribution is a condition of using it, so it has
            to be findable without pressing anything too. Here it is,
            on every page that has a footer. /search has none, which is
            why the control on the map carries the credit itself.
          */}
          <span>
            Maps{" "}
            <a
              href="https://www.openstreetmap.org/copyright"
              target="_blank"
              rel="noreferrer"
              className="underline hover:text-white"
            >
              © OpenStreetMap
            </a>{" "}
            contributors
          </span>
        </div>
      </div>
    </footer>
  );
}
