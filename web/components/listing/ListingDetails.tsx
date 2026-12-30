import { AlertTriangle, ArrowLeft, BadgeCheck, ChevronDown, CircleHelp, Flag, ShieldAlert } from "lucide-react";
import Link from "next/link";
import { notFound } from "next/navigation";
import { ListingCard } from "@/components/ListingCard";
import { getPublicListing, getPublicListings } from "@/lib/data/listings";
import {
  formatAddress,
  formatListingPrice,
  formatPhone,
  formatPriceUGX,
  TENURE_LABELS,
  TENURE_NOTES,
} from "@/lib/format";
import type { Listing, SellerType } from "@/lib/types";
import {
  BATHROOM_NOTES,
  listingMoveInTerms,
  listingMoveInTotal,
  moveInBreakdown,
  moveInIsAssumed,
  moveInWarnings,
  rentVersusTypical,
  UNIT_LABELS,
  UNIT_NOTES,
  VIEWING_FEE_WARNING,
} from "@/lib/uganda";
import { ContactButtons } from "./ContactButtons";
import { ContactQr } from "./ContactQr";
import { KeyFacts } from "./KeyFacts";
import { LocationMapLoader } from "./LocationMapLoader";
import { PhotoGallery } from "./PhotoGallery";
import { SaveShareButtons } from "./SaveShareButtons";
import { Seen } from "./Seen";

const TYPE_LABELS = { buy: "For sale", rent: "For rent", land: "Land for sale" } as const;
const SELLER_LABELS: Record<SellerType, string> = {
  owner: "Owner",
  broker: "Broker",
  agency: "Agency",
  developer: "Developer",
};

/** Placeholder while a listing loads. */
export function ListingSkeleton() {
  return (
    <div className="mx-auto max-w-6xl animate-pulse space-y-6 px-4 sm:px-6 lg:px-8 py-6">
      <div className="h-[300px] rounded-card bg-line md:h-[440px]" />
      <div className="h-10 w-64 rounded bg-line" />
      <div className="h-6 w-96 max-w-full rounded bg-line" />
    </div>
  );
}

/**
 * Everything about one listing. Used by the full page (/listing/[id]) and by
 * the pop-up that opens over search results.
 */
export async function ListingDetails({ id, variant = "page" }: { id: string; variant?: "page" | "modal" }) {
  const listing = await getPublicListing(id);
  if (!listing) notFound();

  const similar = (await getPublicListings())
    .filter((l) => l.id !== listing.id && l.type === listing.type)
    .sort((a, b) => Number(b.district === listing.district) - Number(a.district === listing.district))
    .slice(0, 3);

  return (
    <>
      <Seen listingId={listing.id} />
      <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8 pt-4">
        {variant === "page" && (
        <Link
          href={`/search?type=${listing.type}`}
          className="mb-3 inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-primary hover:underline"
        >
          <ArrowLeft className="size-4" />
          Back to search
        </Link>
        )}
        <PhotoGallery title={listing.title} photos={listing.photos} listingId={listing.id} />
      </div>

      <div className="mx-auto mt-6 grid max-w-6xl gap-8 px-4 sm:px-6 lg:px-8 lg:grid-cols-[1fr_360px]">
        <div className="min-w-0 space-y-8">
          <div className="space-y-5">
            <Summary listing={listing} />
            <KeyFacts listing={listing} />
          </div>
          {/*
            A renter needs to know what the move-in cash is. A buyer needs
            to know about the land title. They are different panels because
            they are different decisions.
          */}
          {listing.type === "rent" ? (
            <MoveInPanel listing={listing} />
          ) : (
            <TitlePanel listing={listing} />
          )}
          <section>
            <h2 className="mb-2 font-display text-xl font-extrabold tracking-[-0.02em] text-ink">About this place</h2>
            <p className="whitespace-pre-line leading-relaxed text-ink">{listing.description}</p>
            <p className="mt-3 text-sm text-subtle">Listing {listing.id}</p>
          </section>
          {(listing.lat !== 0 || listing.lng !== 0) && (
            <section>
              <h2 className="mb-1 font-display text-xl font-extrabold tracking-[-0.02em] text-ink">Location</h2>
              <p className="mb-3 text-sm text-subtle">
                {listing.area}, {listing.district}. The pin is approximate.
              </p>
              <LocationMapLoader lat={listing.lat} lng={listing.lng} />
            </section>
          )}
        </div>

        <aside className={`space-y-4 lg:sticky lg:self-start ${variant === "page" ? "lg:top-20" : "lg:top-4"}`}>
          <SellerCard listing={listing} />
          <SafetyTips listingId={listing.id} isRent={listing.type === "rent"} />
        </aside>
      </div>

      {similar.length > 0 && (
        <section className="mx-auto mt-12 max-w-6xl px-4 sm:px-6 lg:px-8">
          <h2 className="mb-4 font-display text-2xl font-extrabold tracking-[-0.02em] text-ink">Similar places</h2>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {similar.map((l) => (
              <ListingCard key={l.id} listing={l} />
            ))}
          </div>
        </section>
      )}

      {/* Phones: WhatsApp and Call always within thumb reach. In the pop-up it
          sticks to the bottom of the pop-up instead of the screen. */}
      <div
        className={`${variant === "page" ? "fixed inset-x-0 bottom-0" : "sticky bottom-0 mt-8"} z-40 border-t border-line bg-white p-3 shadow-[0_-4px_16px_rgb(0_0_0/0.08)] lg:hidden`}
      >
        <ContactButtons listing={listing} compact />
      </div>
    </>
  );
}

function Summary({ listing }: { listing: Listing }) {
  return (
    <section className="flex flex-wrap items-start justify-between gap-4">
      <div>
        <div className="mb-2 flex flex-wrap gap-2">
          <span className="rounded-md bg-white px-2 py-1 text-xs font-semibold text-ink ring-1 ring-line">{TYPE_LABELS[listing.type]}</span>
          {listing.featured && <span className="rounded-md bg-clay px-2 py-1 text-xs font-semibold text-white">Featured</span>}
        </div>
        <p className="font-display text-5xl font-black leading-none tracking-[-0.03em] text-ink">{formatListingPrice(listing)}</p>
        <h1 className="mt-1.5 text-lg text-ink">{formatAddress(listing)}</h1>
      </div>
      <SaveShareButtons id={listing.id} title={listing.title} />
    </section>
  );
}

/**
 * The longer explanation, for whoever wants it. A first-time renter or
 * buyer needs these words; everybody else had to read past them.
 */
function More({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <details className="group border-t border-line">
      <summary className="flex min-h-12 cursor-pointer list-none items-center justify-between gap-3 px-5 py-2 text-sm font-semibold text-primary [&::-webkit-details-marker]:hidden">
        {label}
        <ChevronDown className="size-4 shrink-0 transition-transform group-open:rotate-180" aria-hidden="true" />
      </summary>
      <div className="space-y-2 px-5 pb-4 text-sm leading-relaxed text-ink">{children}</div>
    </details>
  );
}

/**
 * What this place costs to move into, itemised.
 *
 * Guides for Kampala tell tenants to budget three to four months' rent
 * before they get the keys, and the surprise is usually discovered at the
 * viewing. Putting the arithmetic on the page means someone can decide
 * whether to make the trip at all.
 */
function MoveInPanel({ listing }: { listing: Listing }) {
  const terms = listingMoveInTerms(listing);
  const total = listingMoveInTotal(listing);
  // Whether these are the listing's stated terms or the usual ones
  // standing in. The difference is a money claim, so it is shown.
  const assumed = moveInIsAssumed(listing);
  const rows = moveInBreakdown(listing.priceUGX, terms, assumed);
  const warnings = moveInWarnings(terms);
  const notes = rows.filter((r) => r.note);
  const shades = ["bg-primary", "bg-mint", "bg-clay"];

  return (
    <section className="space-y-3">
      <div className="overflow-hidden rounded-card bg-white shadow-card">
        <div className="p-5">
          <h2 className="text-sm font-semibold text-subtle">
            {assumed ? "Usual cash to move in" : "Cash to move in"}
          </h2>
          <p className="font-display text-4xl font-black tracking-[-0.03em] text-primary">
            {formatPriceUGX(total)}
          </p>

          {/* Where the money goes, to scale. */}
          <div className="mt-4 flex h-2.5 gap-1" aria-hidden="true">
            {rows.map((row, i) =>
              row.amountUGX > 0 ? (
                <span
                  key={row.label}
                  className={`rounded-full ${shades[i % shades.length]}`}
                  style={{ flexGrow: row.amountUGX, flexBasis: 0 }}
                />
              ) : null,
            )}
          </div>

          <dl className="mt-4 space-y-2.5">
            {rows.map((row, i) => (
              <div key={row.label} className="flex items-center gap-2.5 text-base">
                <span
                  className={`size-2.5 shrink-0 rounded-full ${row.amountUGX > 0 ? shades[i % shades.length] : "bg-line"}`}
                  aria-hidden="true"
                />
                <dt className="flex-1 text-ink">
                  {row.label}
                  {row.months > 1 && (
                    <span className="text-subtle">, {row.months} months</span>
                  )}
                </dt>
                <dd className="shrink-0 font-bold text-ink">
                  {row.amountUGX === 0 ? "Nothing" : formatPriceUGX(row.amountUGX)}
                </dd>
              </div>
            ))}
          </dl>

          {/*
            Not a footnote: the listing never stated its terms, and a
            tenant will travel across Kampala on this figure.
          */}
          {assumed && (
            <p className="mt-4 flex gap-2 rounded-lg bg-warning-tint px-3 py-2.5 text-sm text-ink">
              <AlertTriangle className="mt-0.5 size-4 shrink-0 text-warning" aria-hidden="true" />
              These are the usual terms, not this landlord&apos;s. Ask before you travel.
            </p>
          )}
          {warnings.map((w) => (
            <p key={w} className="mt-3 flex gap-2 rounded-lg bg-warning-tint px-3 py-2.5 text-sm text-ink">
              <AlertTriangle className="mt-0.5 size-4 shrink-0 text-warning" aria-hidden="true" />
              {w}
            </p>
          ))}
        </div>
        {notes.length > 0 && (
          <More label="About these costs">
            {notes.map((row) => (
              <p key={row.label}>
                <b>{row.label}.</b> {row.note}
              </p>
            ))}
          </More>
        )}
      </div>

      <FairRent listing={listing} />
    </section>
  );
}

/**
 * Where this rent falls against the usual range for this kind of unit.
 * Somebody renting their first room has no way of knowing whether 400K
 * is fair, and a mark on a line answers it faster than a paragraph did.
 */
function FairRent({ listing }: { listing: Listing }) {
  const typical = rentVersusTypical(listing.unitType, listing.priceUGX);
  if (!typical || !listing.unitType) return null;

  const { low, high, verdict } = typical;
  // The middle 60% of the line is the usual range, so a rent outside it
  // still has somewhere to be drawn.
  const at = 20 + (60 * (listing.priceUGX - low)) / Math.max(1, high - low);
  const pin = Math.min(97, Math.max(3, at));
  const [title, line] =
    verdict === "high"
      ? ["Above the usual rent", "There is room to negotiate."]
      : verdict === "low"
        ? ["Below the usual rent", "Ask why before you pay."]
        : ["A fair rent", null];

  return (
    <div className="overflow-hidden rounded-card bg-white shadow-card">
      <div className="p-5">
        <h2 className="font-display text-xl font-extrabold tracking-[-0.02em] text-ink">{title}</h2>
        {line && <p className="text-sm text-subtle">{line}</p>}
        <div className="relative mt-5 h-2 rounded-full bg-line" aria-hidden="true">
          <span className="absolute inset-y-0 left-[20%] w-[60%] rounded-full bg-mint" />
          <span
            className={`absolute top-1/2 size-5 -translate-x-1/2 -translate-y-1/2 rounded-full border-[3px] border-white shadow-card ${verdict === "high" ? "bg-clay" : "bg-primary"}`}
            style={{ left: `${pin}%` }}
          />
        </div>
        <p className="mt-4 text-center text-sm font-semibold text-ink">
          Usually {formatPriceUGX(low)} to {formatPriceUGX(high)} a month
        </p>
      </div>
      <More label={`What “${UNIT_LABELS[listing.unitType].toLowerCase()}” means`}>
        <p>{UNIT_NOTES[listing.unitType]}</p>
        {listing.bathroom && <p>{BATHROOM_NOTES[listing.bathroom]}</p>}
      </More>
    </div>
  );
}

/** Whether the title has been searched, and what the tenure means. */
function TitlePanel({ listing }: { listing: Listing }) {
  const checked = listing.titleChecked;
  return (
    <section className="overflow-hidden rounded-card bg-white shadow-card">
      <div className="flex items-center gap-4 p-5">
        <span
          className={`flex size-12 shrink-0 items-center justify-center rounded-full ${checked ? "bg-primary text-white" : "bg-warning-tint text-warning"}`}
        >
          {checked ? (
            <BadgeCheck className="size-6" aria-hidden="true" />
          ) : (
            <AlertTriangle className="size-6" aria-hidden="true" />
          )}
        </span>
        <div>
          <h2 className="font-display text-xl font-extrabold tracking-[-0.02em] text-ink">
            {checked ? "Title checked" : "Title not checked yet"}
          </h2>
          <p className="text-base text-subtle">
            {checked
              ? "Do your own search too before you pay."
              : "Search it at the registry before you pay."}
          </p>
        </div>
      </div>
      <More label={listing.tenure ? `What “${TENURE_LABELS[listing.tenure].toLowerCase()}” means` : "About the title"}>
        {listing.tenure && <p>{TENURE_NOTES[listing.tenure]}</p>}
        <p>
          {checked
            ? "Zubia searched this title at the land registry. Use a lawyer before you pay."
            : "Ask the seller for the title number. You need it to search."}
        </p>
      </More>
    </section>
  );
}

function SellerCard({ listing }: { listing: Listing }) {
  // On a rental the owner is the landlord, as the cards and the table say.
  const role = listing.type === "rent" && listing.sellerType === "owner" ? "Landlord" : SELLER_LABELS[listing.sellerType];
  const name = listing.sellerName || `${role} (name not shown)`;
  return (
    <div className="rounded-card bg-white p-5 shadow-card">
      <p className="text-xs font-semibold uppercase tracking-wide text-subtle">Listed by {role.toLowerCase()}</p>
      <p className="mt-1 font-display text-xl font-extrabold tracking-[-0.02em] text-ink">{name}</p>
      {listing.sellerPhone && <p className="text-sm text-subtle">{formatPhone(listing.sellerPhone)}</p>}
      <div className="mt-4 hidden lg:block">
        <ContactButtons listing={listing} />
      </div>
      <ContactQr listing={listing} />
      <p className="mt-3 text-xs text-subtle lg:hidden">Use the WhatsApp and Call buttons at the bottom of the screen.</p>
    </div>
  );
}

/**
 * The traps are different for renting and buying: a renter loses money to
 * viewing fees and advance rent paid to someone who isn't the landlord, a
 * buyer loses it to a bad title. Show the right list.
 */
function SafetyTips({ listingId, isRent }: { listingId: string; isRent: boolean }) {
  const tips = isRent
    ? [
        "See the actual room before you pay anything, and meet the landlord.",
        VIEWING_FEE_WARNING,
        "Get a written tenancy agreement saying the rent, the deposit and how you get the deposit back.",
        "Ask for a receipt for every payment, including the deposit.",
      ]
    : [
        "Visit the property before paying anything.",
        "Search the title at the land registry.",
        'Never send a "booking fee" by Mobile Money to a stranger.',
      ];

  return (
    <div className="rounded-card bg-white p-5 shadow-card">
      <p className="flex items-center gap-2 font-semibold text-ink">
        <ShieldAlert className="size-5 text-primary" /> Stay safe
      </p>
      <ul className="mt-2 list-disc space-y-1.5 pl-5 text-sm text-ink">
        {tips.map((t) => (
          <li key={t}>{t}</li>
        ))}
      </ul>
      <div className="mt-3 flex flex-wrap gap-x-4">
        <Link href={`/contact?topic=report&listing=${listingId}`} className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-primary hover:underline">
          <Flag className="size-4" /> Report this listing
        </Link>
        <Link href="/help" className="inline-flex min-h-11 items-center gap-1.5 text-sm font-semibold text-primary hover:underline">
          <CircleHelp className="size-4" /> {isRent ? "Renting tips" : "Buying tips"}
        </Link>
      </div>
    </div>
  );
}
