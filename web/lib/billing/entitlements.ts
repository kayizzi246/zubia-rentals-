import "server-only";
import { and, desc, eq, gt, inArray } from "drizzle-orm";
import { db, isDatabaseConfigured } from "@/lib/db";
import { ENTITLING_SUBSCRIPTION_STATUSES } from "@/lib/db/enums";
import { plans, subscriptions } from "@/lib/db/schema";

/*
  What a user's subscription currently entitles them to.

  Kept apart from lib/auth/agent.ts on purpose. Capability answers "are
  you an agent"; entitlement answers "have you paid". They fail
  differently and the difference matters to whoever reads the message:
  "you need an agent account" and "your plan ran out" lead to completely
  different next steps, and showing the wrong one loses a customer who
  was willing to pay.

  Nothing here grants anything by itself. A caller still has to check the
  capability AND ownership — see lib/auth/agent.ts.
*/

export interface Entitlements {
  /** Null when nothing is live: no plan, or it lapsed. */
  planId: string | null;
  planName: string | null;
  /** Null means unlimited; 0 means none allowed. */
  listingQuota: number | null;
  photoQuota: number | null;
  verifiedBadge: boolean;
  agentProfile: boolean;
  leadReports: boolean;
  priorityPlacement: boolean;
  /** True while a trial is running, so the UI can say so. */
  trialing: boolean;
  /** Set when a renewal failed but access has not been cut yet. */
  pastDue: boolean;
  endsAt: Date | null;
}

/** Photos on a listing nobody has paid for, the trial included. */
export const FREE_PHOTOS = 5;

/**
 * What someone with no live subscription gets: one listing, which is
 * what the site has always offered ("your first one is free").
 */
export const NO_ENTITLEMENTS: Entitlements = {
  planId: null,
  planName: null,
  listingQuota: 1,
  photoQuota: FREE_PHOTOS,
  verifiedBadge: false,
  agentProfile: false,
  leadReports: false,
  priorityPlacement: false,
  trialing: false,
  pastDue: false,
  endsAt: null,
};

/**
 * Read the live subscription and resolve what it grants.
 *
 * The `gt(endsAt, now)` is not belt-and-braces over the status column —
 * it is the actual test. A status is only as fresh as the last job that
 * updated it, and there is no such job yet; a row left 'active' with a
 * past end date would otherwise entitle someone forever. The date is the
 * truth; the status only says how it got that way.
 */
export async function entitlementsFor(userId: string): Promise<Entitlements> {
  if (!isDatabaseConfigured()) return NO_ENTITLEMENTS;

  const rows = await db
    .select({
      planId: plans.id,
      planName: plans.name,
      listingQuota: plans.listingQuota,
      photoQuota: plans.photoQuota,
      verifiedBadge: plans.grantsVerifiedBadge,
      agentProfile: plans.grantsAgentProfile,
      leadReports: plans.grantsLeadReports,
      priorityPlacement: plans.grantsPriorityPlacement,
      status: subscriptions.status,
      endsAt: subscriptions.endsAt,
    })
    .from(subscriptions)
    .innerJoin(plans, eq(plans.id, subscriptions.planId))
    .where(
      and(
        eq(subscriptions.userId, userId),
        inArray(subscriptions.status, [...ENTITLING_SUBSCRIPTION_STATUSES]),
        gt(subscriptions.endsAt, new Date()),
      ),
    )
    // The partial unique index allows only one live row, but ordering
    // costs nothing and means a future change cannot make this
    // non-deterministic without somebody noticing.
    .orderBy(desc(subscriptions.endsAt))
    .limit(1);

  const row = rows[0];
  if (!row) return NO_ENTITLEMENTS;

  return {
    planId: row.planId,
    planName: row.planName,
    listingQuota: row.listingQuota,
    photoQuota: row.photoQuota,
    verifiedBadge: row.verifiedBadge,
    agentProfile: row.agentProfile,
    leadReports: row.leadReports,
    priorityPlacement: row.priorityPlacement,
    trialing: row.status === "trialing",
    pastDue: row.status === "past_due",
    endsAt: row.endsAt,
  };
}

/**
 * Whether one more listing is allowed.
 *
 * Takes the current count rather than counting here, so the caller can
 * do it in the same transaction as the insert. Counting in a separate
 * read lets two submissions at once both pass a quota of one.
 */
export function withinListingQuota(
  entitlements: Entitlements,
  currentLiveListings: number,
): boolean {
  if (entitlements.listingQuota === null) return true; // unlimited
  return currentLiveListings < entitlements.listingQuota;
}

/** How many photos one listing may have. */
export function photoLimit(entitlements: Entitlements): number {
  if (entitlements.planId === null || entitlements.trialing) return FREE_PHOTOS;
  return entitlements.photoQuota ?? 40;
}
