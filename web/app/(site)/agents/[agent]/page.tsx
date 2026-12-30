import { BadgeCheck, ChevronLeft, MapPin, MessageCircle, Phone } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { ReviewForm } from "@/components/agents/ReviewForm";
import { RatingLine, Stars } from "@/components/agents/Stars";
import { ListingCard } from "@/components/ListingCard";
import { getSessionUser } from "@/lib/auth/session";
import { agentKey, getAgents, TYPE_LABELS } from "@/lib/data/agents";
import { getPublicListings } from "@/lib/data/listings";
import { getReviews } from "@/lib/data/reviews";
import { isDatabaseConfigured } from "@/lib/db";

// Per request, as on /agents: the form depends on who is signed in.
export const instant = false;

type Props = { params: Promise<{ agent: string }> };

async function findAgent({ params }: Props) {
  let key: string;
  try {
    key = decodeURIComponent((await params).agent).trim().toLowerCase();
  } catch {
    return undefined; // a broken % in the address
  }
  return (await getAgents()).find((a) => a.key === key);
}

export async function generateMetadata(props: Props): Promise<Metadata> {
  const agent = await findAgent(props);
  return { title: agent ? `${agent.name} | Zubia` : "Agent not found | Zubia" };
}

export default async function AgentPage(props: Props) {
  const agent = await findAgent(props);
  if (!agent) notFound();

  const open = isDatabaseConfigured();
  const [reviews, all, user] = await Promise.all([
    getReviews(agent.key),
    getPublicListings(),
    open ? getSessionUser() : null,
  ]);
  const theirs = all.filter((l) => agentKey(l) === agent.key);
  const phone = agent.phone?.replace(/\D/g, "");

  return (
    <main className="mx-auto w-full max-w-6xl flex-1 px-4 pb-14 pt-6 sm:px-6 lg:px-8">
      <Link href="/agents" className="inline-flex min-h-11 items-center gap-1 text-sm font-bold text-primary hover:underline">
        <ChevronLeft className="size-4" /> All agents
      </Link>

      <section className="mt-2 rounded-card bg-white p-5 shadow-card sm:p-7">
        <h1 className="font-display text-3xl font-black tracking-[-0.02em] text-ink">{agent.name}</h1>
        <p className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-subtle">
          {TYPE_LABELS[agent.sellerType]}
          {agent.verified && (
            <span className="inline-flex items-center gap-1 font-bold text-primary">
              <BadgeCheck className="size-4" aria-hidden="true" /> Verified
            </span>
          )}
          <span className="inline-flex items-center gap-1.5">
            <MapPin className="size-3.5" aria-hidden="true" /> {agent.districts.join(", ")}
          </span>
        </p>
        {/* With none, the reviews section below says so. */}
        {agent.rating !== null && (
          <div className="mt-3">
            <RatingLine rating={agent.rating} count={agent.reviewCount} />
          </div>
        )}
        {phone && (
          <div className="mt-5 flex gap-2">
            <a
              href={`https://wa.me/${phone}`}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex min-h-11 items-center gap-2 rounded-lg bg-primary px-4 text-sm font-bold text-white hover:bg-primary-dark"
            >
              <MessageCircle className="size-4" aria-hidden="true" /> WhatsApp
            </a>
            <a
              href={`tel:+${phone}`}
              className="inline-flex min-h-11 items-center gap-2 rounded-lg bg-primary-tint px-4 text-sm font-bold text-primary hover:bg-primary/15"
            >
              <Phone className="size-4" aria-hidden="true" /> Call
            </a>
          </div>
        )}
      </section>

      <section id="reviews" className="mt-9 max-w-3xl scroll-mt-24">
        <h2 className="font-display text-2xl font-extrabold text-ink">Reviews</h2>
        {reviews.length === 0 ? (
          <p className="mt-2 text-subtle">No reviews yet.</p>
        ) : (
          <ul className="mt-4 space-y-3">
            {reviews.map((r) => (
              <li key={r.id} className="rounded-card bg-white p-5 shadow-card">
                <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
                  <Stars rating={r.rating} />
                  <span className="font-bold text-ink">{r.name}</span>
                  <time dateTime={r.createdAt} className="text-sm text-subtle">
                    {new Date(r.createdAt).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" })}
                  </time>
                </div>
                <p className="mt-2 whitespace-pre-line break-words text-ink">{r.body}</p>
              </li>
            ))}
          </ul>
        )}
        {open && (
          <div className="mt-5">
            {user ? (
              <ReviewForm agent={agent.name} />
            ) : (
              <Link
                href="/sign-in"
                className="inline-flex min-h-11 items-center rounded-lg bg-primary-tint px-5 font-bold text-primary hover:bg-primary/15"
              >
                Sign in to leave a review
              </Link>
            )}
          </div>
        )}
      </section>

      <section className="mt-9">
        <h2 className="font-display text-2xl font-extrabold text-ink">
          {theirs.length} live {theirs.length === 1 ? "listing" : "listings"}
        </h2>
        <div className="mt-4 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {theirs.map((l) => (
            <ListingCard key={l.id} listing={l} />
          ))}
        </div>
      </section>
    </main>
  );
}
