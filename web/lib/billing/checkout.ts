import "server-only";
import { eq } from "drizzle-orm";
import { canAgent, owns } from "@/lib/auth/agent";
import type { SessionUser } from "@/lib/auth/session";
import { findExtra } from "@/lib/billing/extras";
import { isPesapalConfigured, submitOrder } from "@/lib/billing/pesapal";
import { db, isDatabaseConfigured } from "@/lib/db";
import type { PurchaseKind } from "@/lib/db/enums";
import { listings, payments, plans, users } from "@/lib/db/schema";
import { shownEmail } from "@/lib/format";

/*
  Start a payment, for the website's buttons and the app's alike.

  The price comes from the plans table or lib/billing/extras.ts, never
  from whoever is asking: a price the customer sends is a price the
  customer can edit.

  The pending payment row is written BEFORE Pesapal is called, so its
  notification always has something to find.
*/

export type Purchase = { planId: string } | { extraId: string; listingId: string };

/** `url` is Pesapal's own payment page. */
export type Checkout = { ok: true; url: string } | { ok: false; message: string };

const refuse = (message: string): Checkout => ({ ok: false, message });

export async function openCheckout(user: SessionUser, buy: Purchase): Promise<Checkout> {
  if (!isDatabaseConfigured()) return refuse("Payments aren't connected yet.");
  if (!isPesapalConfigured()) {
    return refuse("Card and Mobile Money payment isn't switched on yet.");
  }
  if (!canAgent(user.role, "billing.own.manage")) {
    return refuse("Plans and extras are for agent accounts.");
  }

  let item: {
    purchase: PurchaseKind;
    name: string;
    amount: number;
    listingId?: string;
    // Read back at fulfilment rather than trusted from the return URL.
    payload: Record<string, string>;
  };

  if ("planId" in buy) {
    const [plan] = await db.select().from(plans).where(eq(plans.id, buy.planId)).limit(1);
    if (!plan || !plan.active) return refuse("That plan isn't available.");
    if (plan.priceUgx <= 0) return refuse("That plan is free — nothing to pay.");
    item = {
      purchase: "subscription",
      name: plan.name,
      amount: Number(plan.priceUgx),
      payload: { planId: plan.id },
    };
  } else {
    const extra = findExtra(buy.extraId);
    if (!extra) return refuse("That extra isn't available.");
    const [listing] = await db
      .select({ id: listings.id, ownerId: listings.ownerId })
      .from(listings)
      .where(eq(listings.id, buy.listingId))
      .limit(1);
    // Without this, anyone could pay to have a rival's title checked and
    // learn the result.
    if (!listing || !owns(user.id, listing)) return refuse("That listing isn't yours.");
    item = {
      purchase: extra.kind,
      name: extra.name,
      amount: extra.priceUgx,
      listingId: listing.id,
      payload: { extraId: extra.id },
    };
  }

  const [person] = await db
    .select({ phone: users.phone, email: users.email, name: users.fullName })
    .from(users)
    .where(eq(users.id, user.id))
    .limit(1);

  const [created] = await db
    .insert(payments)
    .values({
      userId: user.id,
      purchase: item.purchase,
      listingId: item.listingId,
      amountUgx: item.amount,
      currency: "UGX",
      status: "pending",
      provider: "pesapal",
      providerPayload: item.payload,
    })
    .returning({ id: payments.id });

  const site = process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";
  try {
    const order = await submitOrder({
      id: created.id,
      amount: item.amount,
      currency: "UGX",
      description: `Zubia ${item.name}`,
      callbackUrl: `${site}/account/billing/return`,
      email: person ? shownEmail(person.email) : null,
      phone: person?.phone ?? null,
      firstName: person?.name?.split(" ")[0] ?? null,
      lastName: person?.name?.split(" ").slice(1).join(" ") || null,
    });
    await db
      .update(payments)
      .set({ providerRef: order.orderTrackingId })
      .where(eq(payments.id, created.id));
    return { ok: true, url: order.redirectUrl };
  } catch (error) {
    const message = error instanceof Error ? error.message : "Couldn't reach Pesapal.";
    await db
      .update(payments)
      .set({ status: "failed", failureReason: message })
      .where(eq(payments.id, created.id));
    return refuse(message);
  }
}
