import { and, count, eq, inArray } from "drizzle-orm";
import {
  ArrowRight,
  BadgeCheck,
  Clock,
  Heart,
  LogOut,
  Plus,
  ShieldCheck,
} from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { redirect } from "next/navigation";
import { Suspense } from "react";
import { signOutUser } from "@/app/(auth)/sign-in/actions";
import { canAgent } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";
import { entitlementsFor } from "@/lib/billing/entitlements";
import { db, isDatabaseConfigured } from "@/lib/db";
import { listings, users } from "@/lib/db/schema";
import { formatPhone } from "@/lib/format";
import { isAdminRole, ROLE_LABELS } from "@/lib/permissions";

export const metadata: Metadata = { title: "My account | Zubia" };

/*
  The dashboard.

  It shares the wizard's language — the heavy question-style heading,
  the same cards, the same amber primary action — but not its split
  shell. That shell exists to hold one task with a preview beside it;
  a dashboard is the opposite, a place you arrive to choose what to do
  next. Wrapping it in the same two columns would mean half the screen
  showing nothing.

  Every number here is counted from the database. There are no views,
  no lead counts and no earnings, because none of those are recorded
  yet, and a dashboard of plausible-looking zeroes is worse than a
  small one that is true.
*/
export default function AccountPage() {
  return (
    <main className="mx-auto w-full max-w-4xl flex-1 px-4 py-10 sm:px-6 lg:px-8">
      <Suspense
        fallback={
          <div className="space-y-4">
            <div className="h-10 w-64 animate-pulse rounded-lg bg-surface" />
            <div className="h-36 animate-pulse rounded-card bg-surface" />
          </div>
        }
      >
        <Dashboard />
      </Suspense>
    </main>
  );
}

async function Dashboard() {
  if (!isDatabaseConfigured()) redirect("/sign-in");
  const session = await getSessionUser();
  if (!session) redirect("/sign-in");

  const isAgent = canAgent(session.role, "listings.own.manage");

  const [[profile], entitlements, counts] = await Promise.all([
    db.select({ phone: users.phone }).from(users).where(eq(users.id, session.id)).limit(1),
    entitlementsFor(session.id),
    isAgent ? listingCounts(session.id) : Promise.resolve(null),
  ]);

  const first = session.fullName?.split(" ")[0];
  const trialDaysLeft =
    entitlements.trialing && entitlements.endsAt
      ? Math.max(0, Math.ceil((entitlements.endsAt.getTime() - Date.now()) / 86400000))
      : null;

  return (
    <>
      <h1 className="font-display text-[30px] font-black leading-[1.1] tracking-[-0.03em] text-ink">
        {first ? `Hello, ${first}` : "Your account"}
      </h1>
      <p className="mt-2 text-[14px] text-subtle">
        {isAgent
          ? "Your listings and your plan, in one place."
          : "Saved homes live in this browser. Listing needs an agent account."}
      </p>

      {/* The plan, first, because it is the thing with a clock on it. */}
      {isAgent && (
        <section className="mt-7 overflow-hidden rounded-card bg-white shadow-[0_1px_2px_rgb(16_41_31/0.08),0_8px_20px_-8px_rgb(16_41_31/0.22)]">
          <div className="flex flex-wrap items-center justify-between gap-4 p-5">
            <div>
              <p className="flex items-center gap-2 text-[13px] font-semibold text-subtle">
                {entitlements.trialing ? (
                  <Clock className="size-4 text-clay" />
                ) : (
                  <BadgeCheck className="size-4 text-primary" />
                )}
                {entitlements.planName ? "Your plan" : "No plan yet"}
              </p>
              <p className="mt-1 font-display text-[21px] font-extrabold text-ink">
                {entitlements.planName ?? "Choose a plan to start listing"}
              </p>
              {trialDaysLeft !== null && (
                <p className="mt-1 text-[13px] font-semibold text-clay">
                  Free trial ·{" "}
                  {trialDaysLeft === 0
                    ? "last day"
                    : `${trialDaysLeft} ${trialDaysLeft === 1 ? "day" : "days"} left`}
                </p>
              )}
              {entitlements.pastDue && (
                <p className="mt-1 text-[13px] font-semibold text-clay">
                  A payment didn&apos;t go through. Your listings are still up.
                </p>
              )}
            </div>
            <Link
              href="/pricing"
              className="inline-flex min-h-11 items-center gap-2 rounded-lg border-2 border-line px-4 text-[14px] font-bold text-ink hover:border-ink/30"
            >
              {entitlements.planName ? "Change plan" : "See plans"}
              <ArrowRight className="size-4" aria-hidden="true" />
            </Link>
          </div>

          {counts && (
            <dl className="grid grid-cols-3 divide-x divide-line border-t border-line">
              <Stat label="Live" value={counts.approved} />
              <Stat label="In review" value={counts.pending} />
              <Stat label="Withdrawn" value={counts.archived} />
            </dl>
          )}
        </section>
      )}

      <section className="mt-5 grid gap-3 sm:grid-cols-2">
        {isAgent ? (
          <Action
            href="/account/listings/new"
            icon={Plus}
            title="Add a listing"
            body="Four questions, with a preview as you go."
            primary
          />
        ) : (
          <Action
            href="/contact?topic=advertise"
            icon={Plus}
            title="List a property"
            body="Tell us about yourself and we'll set you up."
            primary
          />
        )}
        {isAgent && (
          <Action
            href="/account/listings"
            icon={ArrowRight}
            title="My listings"
            body="Edit, withdraw, boost or order a title check."
          />
        )}
        <Action
          href="/saved"
          icon={Heart}
          title="Saved homes"
          body="Kept in this browser, not on your account."
        />
        {isAdminRole(session.role) && (
          <Action
            href="/admin"
            icon={ShieldCheck}
            title="Admin dashboard"
            body="Review listings, messages and accounts."
          />
        )}
      </section>

      <section className="mt-5 rounded-card border border-line bg-surface p-5">
        <p className="font-display text-[15px] font-bold text-ink">
          {session.fullName || "No name yet"}
        </p>
        <p className="text-[13px] text-subtle">{session.email}</p>
        {profile?.phone && (
          <p className="text-[13px] text-subtle">{formatPhone(profile.phone)}</p>
        )}
        <p className="mt-2 inline-block rounded-md bg-white px-2 py-1 text-[11.5px] font-bold text-ink">
          {ROLE_LABELS[session.role]}
        </p>

        <form action={signOutUser} className="mt-4">
          <button
            type="submit"
            className="inline-flex min-h-11 items-center gap-2 text-[13.5px] font-bold text-destructive hover:underline"
          >
            <LogOut className="size-4" aria-hidden="true" />
            Sign out
          </button>
        </form>
      </section>
    </>
  );
}

/** Counts by status, in one grouped query rather than three. */
async function listingCounts(userId: string) {
  const rows = await db
    .select({ status: listings.status, n: count() })
    .from(listings)
    .where(
      and(
        eq(listings.ownerId, userId),
        inArray(listings.status, ["approved", "pending", "archived"]),
      ),
    )
    .groupBy(listings.status);

  const by = (s: string) => rows.find((r) => r.status === s)?.n ?? 0;
  return {
    approved: by("approved"),
    pending: by("pending"),
    archived: by("archived"),
  };
}

function Stat({ label, value }: { label: string; value: number }) {
  return (
    <div className="px-5 py-4">
      <dt className="text-[12.5px] font-semibold text-subtle">{label}</dt>
      <dd className="font-display text-[24px] font-extrabold text-ink">{value}</dd>
    </div>
  );
}

function Action({
  href,
  icon: Icon,
  title,
  body,
  primary,
}: {
  href: string;
  icon: typeof Plus;
  title: string;
  body: string;
  primary?: boolean;
}) {
  return (
    <Link
      href={href}
      className={`group flex items-start gap-3 rounded-card p-5 transition-colors ${
        primary
          ? "bg-action text-ink hover:bg-action-dark hover:text-white"
          : "border border-line bg-white text-ink hover:border-ink/25"
      }`}
    >
      <span
        className={`flex size-9 shrink-0 items-center justify-center rounded-full ${
          primary ? "bg-ink/10" : "bg-primary-tint text-primary"
        }`}
      >
        <Icon className="size-[18px]" aria-hidden="true" />
      </span>
      <span>
        <span className="block font-display text-[15px] font-bold">{title}</span>
        <span
          className={`mt-0.5 block text-[13px] leading-relaxed ${
            primary ? "text-ink/75 group-hover:text-white/80" : "text-subtle"
          }`}
        >
          {body}
        </span>
      </span>
    </Link>
  );
}
