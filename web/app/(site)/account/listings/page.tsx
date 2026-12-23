import type { Metadata } from "next";
import Link from "next/link";
import { redirect } from "next/navigation";
import { and, desc, eq } from "drizzle-orm";
import { Plus } from "lucide-react";
import { ListingExtras } from "@/components/account/ListingExtras";
import { WithdrawButton } from "@/components/account/WithdrawButton";
import { canAgent } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";
import { entitlementsFor } from "@/lib/billing/entitlements";
import { db, isDatabaseConfigured } from "@/lib/db";
import { listings, payments } from "@/lib/db/schema";
import { formatListingPrice } from "@/lib/format";

export const metadata: Metadata = { title: "My listings | Zubia" };

/** Reads the signed-in agent's own rows, so it cannot be cached. */
export const instant = false;

const STATUS_COPY: Record<string, { label: string; tone: string; note: string }> = {
  pending: {
    label: "Waiting for review",
    tone: "bg-warning-tint text-ink",
    note: "Zubia checks every listing before it goes live.",
  },
  approved: {
    label: "Live",
    tone: "bg-primary-tint text-primary",
    note: "Buyers can see this now.",
  },
  rejected: {
    label: "Not accepted",
    tone: "bg-destructive/10 text-destructive",
    note: "",
  },
  archived: {
    label: "Withdrawn",
    tone: "bg-surface text-subtle",
    note: "Off the site. It no longer counts against your plan.",
  },
};

export default async function MyListingsPage({
  searchParams,
}: PageProps<"/account/listings">) {
  const user = await getSessionUser();
  if (!user) redirect("/sign-in");

  /*
    Capability, not just a session. A normal account reaching this URL
    is told what it needs rather than shown an empty table — an empty
    table reads as "you have none", which is a different and wrong
    message.
  */
  if (!canAgent(user.role, "listings.own.manage")) {
    return (
      <main className="mx-auto w-full max-w-md flex-1 px-4 sm:px-6 lg:px-8 py-12 text-center">
        <h1 className="font-display text-[26px] font-black tracking-[-0.02em] text-ink">
          Listing needs an agent account
        </h1>
        <p className="mt-3 text-[14px] leading-relaxed text-ink">
          This account is set up for finding a place rather than listing one.
          Get in touch and we&apos;ll switch it over.
        </p>
        <Link
          href="/contact?topic=advertise"
          className="mt-6 inline-flex min-h-11 items-center rounded-lg bg-action px-5 text-[14px] font-bold text-ink hover:bg-action-dark hover:text-white"
        >
          Ask about listing
        </Link>
      </main>
    );
  }

  const submitted = (await searchParams).submitted;
  const entitlements = await entitlementsFor(user.id);

  const rows = isDatabaseConfigured()
    ? await db
        .select()
        .from(listings)
        .where(eq(listings.ownerId, user.id))
        .orderBy(desc(listings.createdAt))
        .limit(200)
    : [];

  /*
    Title checks already paid for. Read from payments rather than a
    column on listings: the payment IS the order, and a second place to
    record it is a second place for the two to disagree.
  */
  const orderedTitleChecks = new Set(
    isDatabaseConfigured() && rows.length > 0
      ? (
          await db
            .select({ listingId: payments.listingId })
            .from(payments)
            .where(
              and(
                eq(payments.userId, user.id),
                eq(payments.purchase, "title_check"),
                eq(payments.status, "succeeded"),
              ),
            )
        ).map((p) => p.listingId)
      : [],
  );

  const live = rows.filter((r) =>
    (["pending", "approved"] as string[]).includes(r.status),
  ).length;
  const quota = entitlements.listingQuota;
  const trialDaysLeft =
    entitlements.trialing && entitlements.endsAt
      ? Math.max(
          0,
          Math.ceil((entitlements.endsAt.getTime() - Date.now()) / 86400000),
        )
      : null;
  const atLimit = quota !== null && live >= quota;

  return (
    <main className="mx-auto w-full max-w-4xl flex-1 px-4 sm:px-6 lg:px-8 py-10">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="font-display text-[26px] font-black tracking-[-0.02em] text-ink">
            My listings
          </h1>
          <p className="mt-1 text-[13px] text-ink">
            {quota === null
              ? `${live} live · unlimited on ${entitlements.planName}`
              : `${live} of ${quota} used${entitlements.planName ? ` on ${entitlements.planName}` : ""}`}
          </p>
          {/*
            A trial that ends without warning is a customer lost to
            surprise rather than to price. Counted in days, because
            "ends 6 January" makes nobody act and "4 days left" does.
          */}
          {entitlements.trialing && trialDaysLeft !== null && (
            <p className="mt-1 text-[13px] font-semibold text-clay">
              Free trial ·{" "}
              {trialDaysLeft === 0
                ? "last day"
                : `${trialDaysLeft} ${trialDaysLeft === 1 ? "day" : "days"} left`}
              {" · "}
              <Link href="/pricing" className="underline">
                keep listing after it
              </Link>
            </p>
          )}
          {entitlements.pastDue && (
            <p className="mt-1 text-[13px] font-semibold text-clay">
              A payment didn&apos;t go through. Your listings are still up —{" "}
              <Link href="/pricing" className="underline">
                sort it out
              </Link>
              .
            </p>
          )}
        </div>
        <Link
          href="/account/listings/new"
          className="inline-flex min-h-11 items-center gap-2 rounded-lg bg-action px-5 text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
        >
          <Plus className="size-4" />
          Add a listing
        </Link>
      </div>

      {submitted && (
        <p
          role="status"
          className="mt-5 rounded-lg bg-primary-tint px-4 py-3 text-[13px] leading-relaxed text-primary"
        >
          Sent for review. Zubia checks every listing before it goes live —
          you&apos;ll see it change to <b>Live</b> here when it does.
        </p>
      )}

      {/*
        Said before they hit it, not after. Finding out you are over
        quota only once the form rejects you is how somebody decides the
        site is broken rather than that they need a bigger plan.
      */}
      {atLimit && (
        <p className="mt-5 rounded-lg border border-warning/40 bg-warning-tint px-4 py-3 text-[13px] leading-relaxed text-ink">
          You&apos;ve used every listing your plan allows. Withdraw one to free
          a slot, or <Link href="/pricing" className="font-bold underline">move up a plan</Link>.
        </p>
      )}

      {rows.length === 0 ? (
        <div className="mt-8 rounded-card border border-line bg-surface p-10 text-center">
          <p className="font-display text-lg font-bold text-ink">
            Nothing listed yet
          </p>
          <p className="mx-auto mt-2 max-w-sm text-[13px] leading-relaxed text-ink">
            Add your first property and Zubia will review it before it goes
            live to buyers.
          </p>
        </div>
      ) : (
        <ul className="mt-6 space-y-3">
          {rows.map((l) => {
            const s = STATUS_COPY[l.status] ?? STATUS_COPY.pending;
            return (
              <li
                key={l.id}
                className="rounded-card bg-white p-4 shadow-[0_1px_2px_rgb(16_41_31/0.08),0_8px_20px_-8px_rgb(16_41_31/0.22)]"
              >
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div className="min-w-0">
                    <p className="font-display text-[17px] font-extrabold text-ink">
                      {formatListingPrice({
                        priceUGX: Number(l.priceUgx),
                        type: l.type,
                      } as never)}
                    </p>
                    <p className="truncate text-[13px] text-ink">
                      {l.title} — {l.area}, {l.district}
                    </p>
                  </div>
                  <span
                    className={`shrink-0 rounded-full px-3 py-1 text-[12px] font-bold ${s.tone}`}
                  >
                    {s.label}
                  </span>
                </div>

                {/* A rejection with no reason is a support ticket. */}
                {l.status === "rejected" && l.rejectionReason && (
                  <p className="mt-2 rounded-lg bg-destructive/10 px-3 py-2 text-[12.5px] leading-relaxed text-destructive">
                    {l.rejectionReason}
                  </p>
                )}
                {s.note && l.status !== "rejected" && (
                  <p className="mt-1.5 text-[12.5px] text-subtle">{s.note}</p>
                )}

                <div className="mt-3 flex flex-wrap items-center gap-3">
                  {l.status === "approved" && (
                    <Link
                      href={`/listing/${l.id}`}
                      className="text-[13px] font-semibold text-primary hover:underline"
                    >
                      View on the site
                    </Link>
                  )}
                  {l.status !== "archived" && <WithdrawButton id={l.id} />}
                </div>

                {/* Paid extras only make sense on a listing buyers can
                    actually see — boosting something in review puts it
                    at the top of nothing. */}
                {l.status === "approved" && (
                  <ListingExtras
                    listingId={l.id}
                    boostedUntil={l.boostedUntil}
                    titleChecked={l.titleChecked}
                    titleCheckOrdered={orderedTitleChecks.has(l.id)}
                  />
                )}
              </li>
            );
          })}
        </ul>
      )}
    </main>
  );
}
