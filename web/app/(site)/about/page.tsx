import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import { FileCheck2, MessageCircle, ScrollText, Wallet } from "lucide-react";
import { PageHero } from "@/components/PageHero";

export const metadata: Metadata = { title: "About Zubia" };

const DIFFERENCES = [
  {
    icon: ScrollText,
    title: "Tenure on every listing",
    body: "Mailo, freehold, leasehold, kibanja or condominium, so you know how the land is held.",
  },
  {
    icon: FileCheck2,
    title: "Title checks",
    body: "A “Title checked” badge means the title was searched at the land registry.",
  },
  {
    icon: Wallet,
    title: "The real cost to move in",
    body: "Advance, deposit and any broker fee added up in shillings before you travel.",
  },
  {
    icon: MessageCircle,
    title: "Straight to the seller",
    body: "WhatsApp or call the owner or agent from the listing.",
  },
];

// TODO(owner): replace with your own story, team and company details.
export default function AboutPage() {
  return (
    <main className="flex-1 pb-14">
      <PageHero
        title="About Zubia"
        intro="Zubia helps people in Uganda find homes, rentals and land, and know what they are buying before they pay."
        photo="/sample/photos/area-2.webp"
        overlap
      />

      <div className="mx-auto -mt-12 w-full max-w-6xl px-4 sm:px-6 lg:px-8">
        <ul className="relative grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {DIFFERENCES.map((d) => (
            <li key={d.title} className="rounded-card bg-white p-6 shadow-card">
              <span className="flex size-11 items-center justify-center rounded-xl bg-primary-tint text-primary">
                <d.icon className="size-5" aria-hidden="true" />
              </span>
              <h2 className="mt-4 font-display text-xl font-extrabold text-ink">
                {d.title}
              </h2>
              <p className="mt-1.5 text-base leading-relaxed text-subtle">
                {d.body}
              </p>
            </li>
          ))}
        </ul>

        <section className="mt-12 grid items-center gap-8 lg:grid-cols-2 lg:gap-14">
          <div className="relative aspect-[3/2] overflow-hidden rounded-card shadow-card">
            <Image
              src="/sample/photos/house-1.webp"
              alt=""
              fill
              sizes="(min-width: 1024px) 540px, 100vw"
              quality={85}
              className="object-cover"
            />
          </div>
          <div>
            <h2 className="font-display text-3xl font-black tracking-[-0.03em] text-ink md:text-4xl">
              Why we built it
            </h2>
            <p className="mt-4 text-lg leading-relaxed text-ink">
              Finding property in Uganda often means scrolling through social
              media posts, calling brokers who don&apos;t answer, and wondering
              whether a title is genuine.
            </p>
            <p className="mt-3 text-lg leading-relaxed text-ink">
              Zubia puts listings in one place, with clear prices in UGX, photos,
              and the tenure on every listing.
            </p>
            <Link
              href="/search"
              className="mt-6 inline-flex min-h-12 items-center rounded-lg bg-primary px-6 text-base font-bold text-white transition-colors hover:bg-primary-dark"
            >
              Start searching
            </Link>
          </div>
        </section>

        <section className="mt-12 flex flex-col gap-5 rounded-card bg-gradient-to-br from-primary-dark to-primary p-7 md:flex-row md:items-center md:justify-between md:p-10">
          <div>
            <h2 className="font-display text-3xl font-black tracking-[-0.03em] text-white">
              Agent, agency or developer?
            </h2>
            <p className="mt-2 text-lg text-white/90">
              List with us and reach people who are already looking.
            </p>
          </div>
          <div className="flex shrink-0 flex-wrap gap-3">
            <Link
              href="/pricing"
              className="inline-flex min-h-12 items-center rounded-lg bg-white px-6 text-base font-bold text-primary hover:bg-primary-tint"
            >
              See plans
            </Link>
            <Link
              href="/contact?topic=plans"
              className="inline-flex min-h-12 items-center rounded-lg border border-white/50 px-6 text-base font-bold text-white hover:bg-white/10"
            >
              Get in touch
            </Link>
          </div>
        </section>
      </div>
    </main>
  );
}
