import "server-only";
import { and, eq, inArray } from "drizzle-orm";
import { db } from "@/lib/db";
import { ENTITLING_SUBSCRIPTION_STATUSES, type PurchaseKind } from "@/lib/db/enums";
import { listings, payments, plans, subscriptions } from "@/lib/db/schema";
import { findExtra } from "./extras";
import {
  getTransactionStatus,
  type TransactionStatus,
  PESAPAL_COMPLETED,
  PESAPAL_FAILED,
  PESAPAL_REVERSED,
} from "./pesapal";

/*
  Turn a Pesapal transaction into an entitlement.

  This is the ONLY place that marks a payment succeeded, and it is
  reached from two directions: the IPN, and the browser landing back on
  the return page. Both call it with the same tracking id, often within
  a second of each other, and neither can be trusted to arrive at all —
  an IPN can be delayed and a customer can close the tab.

  So it is written to be safe run twice, run ten times, or run in two
  requests at the same moment:

    - the status is re-fetched from Pesapal every time, never taken
      from whatever triggered us
    - the amount is checked against what we asked for
    - a payment already in a final state is left alone
    - the subscription write is conditioned on the payment still being
      pending, inside the same transaction

  WHY THE AMOUNT IS CHECKED

  The order id travels through the customer's browser. Without this
  check, someone could pay for the cheapest plan and have the most
  expensive one applied by pointing the return URL at a different
  order. Pesapal reports what was actually collected; that is the
  number that decides what gets granted.
*/

export type FulfilOutcome =
  | { kind: "paid"; planName: string | null; purchase: PurchaseKind }
  | { kind: "pending" }
  | { kind: "failed"; reason: string }
  | { kind: "reversed" }
  | { kind: "mismatch"; reason: string }
  | { kind: "unknown" };

/**
 * How the real status is fetched. Injectable so the fulfilment rules —
 * idempotency, the amount check, the concurrent claim — can be proved
 * against a real database without a live gateway and without putting
 * money through a sandbox to exercise a branch.
 *
 * Production never passes it.
 */
export type StatusFetcher = (id: string) => Promise<TransactionStatus>;

export async function applyTransaction(
  orderTrackingId: string,
  fetchStatus: StatusFetcher = getTransactionStatus,
): Promise<FulfilOutcome> {
  const tx = await fetchStatus(orderTrackingId);

  // Find our row. Matched on the tracking id first; on the merchant
  // reference as a fallback, for the window between submitting an
  // order and storing the id Pesapal gave back.
  const [row] = await db
    .select()
    .from(payments)
    .where(
      and(
        eq(payments.provider, "pesapal"),
        eq(payments.providerRef, orderTrackingId),
      ),
    )
    .limit(1);

  /*
    The fallback lookup is by our own payment id, which is a uuid
    column. Postgres rejects a non-uuid comparison with a type error
    rather than returning no rows, so the shape is checked first.

    This matters because the IPN endpoint is public and unsigned:
    anything at all can be posted to it. Without this guard a garbage
    merchant reference throws, the handler reports "not finished", and
    Pesapal retries that notification for hours.
  */
  const looksLikeUuid =
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
      tx.merchantReference,
    );

  const payment =
    row ??
    (looksLikeUuid
      ? (
          await db
            .select()
            .from(payments)
            .where(eq(payments.id, tx.merchantReference))
            .limit(1)
        )[0]
      : undefined);

  if (!payment) return { kind: "unknown" };

  // Already settled. Say what it settled as rather than redoing it.
  if (payment.status === "succeeded") {
    const [plan] = payment.subscriptionId
      ? await db
          .select({ name: plans.name })
          .from(subscriptions)
          .innerJoin(plans, eq(plans.id, subscriptions.planId))
          .where(eq(subscriptions.id, payment.subscriptionId))
          .limit(1)
      : [];
    return { kind: "paid", planName: plan?.name ?? null, purchase: payment.purchase };
  }
  if (payment.status === "refunded") return { kind: "reversed" };

  const payload = { ...tx } as Record<string, unknown>;

  if (tx.statusCode === PESAPAL_FAILED) {
    await db
      .update(payments)
      .set({
        status: "failed",
        providerRef: orderTrackingId,
        failureReason: tx.description,
        providerPayload: payload,
      })
      .where(and(eq(payments.id, payment.id), eq(payments.status, "pending")));
    return { kind: "failed", reason: tx.description };
  }

  if (tx.statusCode === PESAPAL_REVERSED) {
    await db
      .update(payments)
      .set({
        status: "refunded",
        providerRef: orderTrackingId,
        providerPayload: payload,
      })
      .where(eq(payments.id, payment.id));
    return { kind: "reversed" };
  }

  if (tx.statusCode !== PESAPAL_COMPLETED) {
    // status_code 0 with "Pending Payment" is the normal state while
    // the customer is still approving on their handset.
    return { kind: "pending" };
  }

  // Paid — but only for what was actually collected.
  if (Math.round(tx.amount) !== Number(payment.amountUgx)) {
    const reason = `Paid ${tx.currency} ${tx.amount}, expected UGX ${payment.amountUgx}.`;
    await db
      .update(payments)
      .set({
        status: "failed",
        providerRef: orderTrackingId,
        failureReason: reason,
        providerPayload: payload,
      })
      .where(and(eq(payments.id, payment.id), eq(payments.status, "pending")));
    return { kind: "mismatch", reason };
  }
  if (tx.currency !== payment.currency) {
    const reason = `Paid in ${tx.currency}, expected ${payment.currency}.`;
    await db
      .update(payments)
      .set({
        status: "failed",
        providerRef: orderTrackingId,
        failureReason: reason,
        providerPayload: payload,
      })
      .where(and(eq(payments.id, payment.id), eq(payments.status, "pending")));
    return { kind: "mismatch", reason };
  }

  let planName: string | null = null;

  await db.transaction(async (t) => {
    /*
      Claim the payment first, conditioned on it still being pending.
      Two concurrent runs both reach here; the second updates zero rows
      and must not go on to grant a second subscription period.
    */
    const claimed = await t
      .update(payments)
      .set({
        status: "succeeded",
        paidAt: new Date(),
        providerRef: orderTrackingId,
        method: tx.method,
        providerPayload: payload,
      })
      .where(and(eq(payments.id, payment.id), eq(payments.status, "pending")))
      .returning({ id: payments.id });

    if (claimed.length === 0) return; // someone else got there first

    if (!payment.userId) return;

    /*
      A boost is placement, and placement is something the database can
      grant on its own. It extends from whatever is later: the existing
      boost, or now. Buying a second week while the first is running
      should add a week, not restart one.
    */
    if (payment.purchase === "boost" && payment.listingId) {
      const extraId = (payment.providerPayload as { extraId?: string } | null)
        ?.extraId;
      const extra = extraId ? findExtra(extraId) : undefined;
      if (!extra?.days) return;

      const [listing] = await t
        .select({ boostedUntil: listings.boostedUntil })
        .from(listings)
        .where(eq(listings.id, payment.listingId))
        .limit(1);

      const now = new Date();
      const from =
        listing?.boostedUntil && listing.boostedUntil > now
          ? listing.boostedUntil
          : now;
      const until = new Date(from.getTime() + extra.days * 864e5);

      await t
        .update(listings)
        .set({ boostedUntil: until })
        .where(eq(listings.id, payment.listingId));
      planName = extra.name;
      return;
    }

    /*
      A title check is NOT granted here, and that is deliberate.

      titleChecked means "Zubia searched this title at the land
      registry". Setting it because somebody paid would make the badge
      a receipt rather than a finding, and the whole site is built on
      that badge meaning something. Buyers are told to trust it.

      What the payment buys is the search. The succeeded payments row,
      with its listing_id, IS the order: somebody at Zubia does the
      search and sets the badge from the admin, or refunds it if the
      title does not check out.
    */
    if (payment.purchase === "title_check") {
      planName = "Title check";
      return;
    }

    if (payment.purchase !== "subscription") return;

    const planId = (payment.providerPayload as { planId?: string } | null)
      ?.planId;
    if (!planId) return;

    const [plan] = await t
      .select()
      .from(plans)
      .where(eq(plans.id, planId))
      .limit(1);
    if (!plan) return;
    planName = plan.name;

    const now = new Date();
    const months = plan.billing === "yearly" ? 12 : 1;

    // Extend a live subscription rather than starting a second one:
    // the schema allows only one live row per user, and a renewal
    // should add to the time already paid for.
    const [live] = await t
      .select()
      .from(subscriptions)
      .where(
        and(
          eq(subscriptions.userId, payment.userId),
          inArray(subscriptions.status, [...ENTITLING_SUBSCRIPTION_STATUSES]),
        ),
      )
      .limit(1);

    const from = live && live.endsAt > now ? live.endsAt : now;
    const endsAt = new Date(from);
    endsAt.setMonth(endsAt.getMonth() + months);

    if (live) {
      await t
        .update(subscriptions)
        .set({ planId: plan.id, status: "active", endsAt, canceledAt: null })
        .where(eq(subscriptions.id, live.id));
      await t
        .update(payments)
        .set({ subscriptionId: live.id })
        .where(eq(payments.id, payment.id));
    } else {
      const [created] = await t
        .insert(subscriptions)
        .values({
          userId: payment.userId,
          planId: plan.id,
          status: "active",
          startsAt: now,
          endsAt,
          provider: "pesapal",
        })
        .returning({ id: subscriptions.id });
      await t
        .update(payments)
        .set({ subscriptionId: created.id })
        .where(eq(payments.id, payment.id));
    }
  });

  return { kind: "paid", planName, purchase: payment.purchase };
}
