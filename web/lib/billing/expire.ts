import "server-only";
import { and, inArray, lt } from "drizzle-orm";
import { db, isDatabaseConfigured } from "@/lib/db";
import { ENTITLING_SUBSCRIPTION_STATUSES } from "@/lib/db/enums";
import { listings, subscriptions } from "@/lib/db/schema";

/*
  Bring the status columns back in line with the clock.

  Nothing here grants or removes access. Entitlement is already decided
  by the date — entitlementsFor tests ends_at > now, and rowToListing
  tests boosted_until > now — precisely so that a missed sweep can
  never leave somebody paying for nothing, or getting something for
  free. The dates are the truth.

  What this fixes is the second copy of that truth: a subscription that
  ran out last week still says 'active', and an admin looking at the
  subscriber list sees a customer who is not one. A boost that ended in
  March still has a date in boosted_until, which is harmless but reads
  as live.

  So this is reconciliation, not enforcement. It is safe to run late,
  safe to run twice, and safe never to run at all — which is the only
  way to write a scheduled job that nobody is watching.
*/

export interface SweepResult {
  subscriptionsExpired: number;
  boostsCleared: number;
}

export async function expireLapsed(now = new Date()): Promise<SweepResult> {
  if (!isDatabaseConfigured()) {
    return { subscriptionsExpired: 0, boostsCleared: 0 };
  }

  const expired = await db
    .update(subscriptions)
    .set({ status: "expired" })
    .where(
      and(
        inArray(subscriptions.status, [...ENTITLING_SUBSCRIPTION_STATUSES]),
        lt(subscriptions.endsAt, now),
      ),
    )
    .returning({ id: subscriptions.id });

  /*
    Cleared rather than left to rot. The partial index on
    boosted_until only covers non-null rows, so clearing finished
    boosts keeps it to the ones that are actually live — and an admin
    reading the column sees a date only when it means something.
  */
  const cleared = await db
    .update(listings)
    .set({ boostedUntil: null })
    .where(lt(listings.boostedUntil, now))
    .returning({ id: listings.id });

  return {
    subscriptionsExpired: expired.length,
    boostsCleared: cleared.length,
  };
}
