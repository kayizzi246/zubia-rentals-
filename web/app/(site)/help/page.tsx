import type { Metadata } from "next";
import Link from "next/link";
import { PageHero } from "@/components/PageHero";
import { PROSE } from "@/components/TextPage";
import { TENURE_LABELS, TENURE_NOTES } from "@/lib/format";
import type { Bathroom, Tenure, UnitType } from "@/lib/types";
import {
  BATHROOM_LABELS,
  BATHROOM_NOTES,
  UNIT_LABELS,
  UNIT_LOCAL_NAMES,
  UNIT_NOTES,
  UNIT_TYPES,
  VIEWING_FEE_WARNING,
} from "@/lib/uganda";

export const metadata: Metadata = { title: "Help, renting and buying tips | Zubia" };

const FAQS = [
  {
    q: "How do I contact a seller?",
    a: "Open the listing and tap WhatsApp or Call. Your message goes straight to the owner or agent.",
  },
  {
    q: "What does \"Title checked\" mean?",
    a: "Zubia searched the title at the land registry and the details matched the listing on that date. It is not a guarantee of ownership, so always do your own search and use a lawyer before paying.",
  },
  {
    q: "How do I list my property?",
    a: "See the plans on the pricing page and tap the one that fits you. Owners pay per listing; agents and agencies pay monthly.",
    link: { href: "/pricing", label: "See plans" },
  },
  {
    q: "How do I save homes?",
    a: "Tap the heart on any listing. Saved homes and saved searches appear on the Saved homes page on this device.",
    link: { href: "/saved", label: "Saved homes" },
  },
  {
    q: "A listing looks wrong. What should I do?",
    a: "Don't send any money. Report it and we'll check it.",
    link: { href: "/contact?topic=report", label: "Report a listing" },
  },
];

/** The page's own contents list, in the order the sections appear. */
const TOPICS = [
  { id: "questions", label: "Common questions" },
  { id: "renting", label: "Renting safely" },
  { id: "buying", label: "Buying safely" },
  { id: "cost", label: "Cost to move in" },
  { id: "rooms", label: "Types of rooms" },
  { id: "toilets", label: "Self-contained or shared" },
  { id: "tenure", label: "Types of tenure" },
];

function Section({
  id,
  title,
  children,
}: {
  id: string;
  title: string;
  children: React.ReactNode;
}) {
  return (
    <section
      id={id}
      className="scroll-mt-36 rounded-card bg-white p-5 shadow-card md:p-8 lg:scroll-mt-24"
    >
      <h2 className="font-display text-2xl font-extrabold text-ink">{title}</h2>
      <div className={`mt-4 ${PROSE}`}>{children}</div>
    </section>
  );
}

/** A word and what it means, two to a row. */
function Glossary({
  items,
}: {
  items: { term: string; local?: string; note: string }[];
}) {
  return (
    <dl className="grid gap-3 sm:grid-cols-2">
      {items.map((i) => (
        <div key={i.term} className="rounded-xl bg-surface p-4">
          <dt className="font-bold">
            {i.term}
            {i.local && (
              <span className="font-normal text-subtle"> ({i.local})</span>
            )}
          </dt>
          <dd className="mt-1 text-subtle">{i.note}</dd>
        </div>
      ))}
    </dl>
  );
}

export default function HelpPage() {
  return (
    <main className="flex-1 pb-14">
      <PageHero
        title="Help"
        intro="Answers to common questions, and how to rent or buy safely in Uganda."
        photo="/sample/photos/house-7.webp"
      />

      <div className="mx-auto w-full max-w-6xl px-4 sm:px-6 lg:grid lg:grid-cols-[220px_1fr] lg:gap-10 lg:px-8">
        {/* A sticky list beside the page on a wide screen, and a strip
            that scrolls sideways on a phone. */}
        <nav
          aria-label="Help topics"
          className="sticky top-16 z-10 -mx-4 bg-surface/95 px-4 backdrop-blur sm:-mx-6 sm:px-6 lg:top-24 lg:mx-0 lg:mt-8 lg:self-start lg:bg-transparent lg:px-0"
        >
          <ul className="no-scrollbar flex gap-2 overflow-x-auto py-3 lg:flex-col lg:gap-1 lg:py-0">
            {TOPICS.map((t) => (
              <li key={t.id} className="shrink-0">
                <a
                  href={`#${t.id}`}
                  className="flex min-h-11 items-center rounded-full border border-line bg-white px-4 text-sm font-semibold text-ink hover:border-primary hover:text-primary lg:rounded-lg lg:border-0 lg:bg-transparent lg:text-base lg:hover:bg-white"
                >
                  {t.label}
                </a>
              </li>
            ))}
          </ul>
        </nav>

        <div className="mt-2 space-y-5 lg:mt-8">
          <Section id="questions" title="Common questions">
            <div className="divide-y divide-line">
              {FAQS.map((f) => (
                <details
                  key={f.q}
                  className="group [&_summary::-webkit-details-marker]:hidden"
                >
                  <summary className="flex min-h-14 cursor-pointer list-none items-center justify-between gap-4 text-lg font-semibold">
                    {f.q}
                    <span
                      className="flex size-8 shrink-0 items-center justify-center rounded-full bg-primary-tint text-xl text-primary transition-transform group-open:rotate-45"
                      aria-hidden="true"
                    >
                      +
                    </span>
                  </summary>
                  <p className="pb-5 pr-12 text-subtle">
                    {f.a} {f.link && <Link href={f.link.href}>{f.link.label}</Link>}
                  </p>
                </details>
              ))}
            </div>
          </Section>

          <Section id="renting" title="Renting safely">
            <ul>
              <li>View the house before paying anything, and meet the landlord or their known agent.</li>
              <li>{VIEWING_FEE_WARNING}</li>
              <li>Get a written tenancy agreement with the rent, deposit and notice period.</li>
              <li>Keep receipts for every payment, including the deposit.</li>
              <li>
                In Uganda the landlord normally pays the broker&apos;s commission.
                If a broker asks you for a month&apos;s rent as their fee, ask why.
              </li>
            </ul>
          </Section>

          <Section id="buying" title="Buying land or a house safely">
            <ul>
              <li>Visit the property in person, ideally twice, at different times of day.</li>
              <li>Get the title number and do a search at the land registry (Ministry of Lands) before paying.</li>
              <li>Meet the neighbours and the LC1 chairperson. Ask who uses the land and whether there are disputes.</li>
              <li>On mailo land, check for bibanja holders (people with a right to occupy).</li>
              <li>Use a lawyer for the sale agreement and the transfer.</li>
              <li>Never pay a &quot;booking fee&quot; or deposit by Mobile Money to someone you haven&apos;t met.</li>
            </ul>
          </Section>

          <Section id="cost" title="What it costs to move in">
            <p>
              Before you get the keys, a landlord normally asks for rent in
              advance plus a refundable security deposit. Together that is
              commonly three to four months&apos; rent in one go. Every rental on
              Zubia shows the total in shillings, broken down.
            </p>
            <p>
              One or two months in advance is usual. If somebody asks for three
              to six, ask for a lower monthly rent in exchange and get the
              agreement in writing.
            </p>
          </Section>

          {/*
            The words used in rental adverts are not written down anywhere, so
            anybody renting for the first time has to learn them by being
            caught out. This glossary is the same vocabulary the search uses.
          */}
          <Section id="rooms" title="Types of rooms and houses to rent">
            <Glossary
              items={UNIT_TYPES.map((u: UnitType) => ({
                term: UNIT_LABELS[u],
                local: UNIT_LOCAL_NAMES[u],
                note: UNIT_NOTES[u],
              }))}
            />
          </Section>

          <Section id="toilets" title="Self-contained, or shared?">
            <p>
              Settle this before you travel to see a place. It decides whether
              you walk across a yard at night and who else uses your shower.
            </p>
            <Glossary
              items={(Object.keys(BATHROOM_LABELS) as Bathroom[]).map((b) => ({
                term: BATHROOM_LABELS[b],
                note: BATHROOM_NOTES[b],
              }))}
            />
          </Section>

          <Section id="tenure" title="Types of tenure">
            <p className="text-subtle">
              These matter when you are buying land or a house, not when you are
              renting a room.
            </p>
            <Glossary
              items={(Object.keys(TENURE_NOTES) as Tenure[]).map((t) => ({
                term: TENURE_LABELS[t],
                note: TENURE_NOTES[t],
              }))}
            />
          </Section>

          <section className="flex flex-col gap-4 rounded-card bg-gradient-to-br from-primary-dark to-primary p-6 sm:flex-row sm:items-center sm:justify-between md:p-8">
            <div>
              <h2 className="font-display text-2xl font-extrabold text-white">
                Still need help?
              </h2>
              <p className="mt-1 text-white/90">
                Send us a message and we&apos;ll get back to you.
              </p>
            </div>
            <Link
              href="/contact?topic=help"
              className="inline-flex min-h-12 shrink-0 items-center justify-center rounded-lg bg-white px-6 text-base font-bold text-primary hover:bg-primary-tint"
            >
              Contact us
            </Link>
          </section>
        </div>
      </div>
    </main>
  );
}
