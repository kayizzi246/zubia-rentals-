"use server";

import { eq } from "drizzle-orm";
import { redirect } from "next/navigation";
import { canAgent, owns } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";
import { findExtra } from "@/lib/billing/extras";
import { isPesapalConfigured, submitOrder } from "@/lib/billing/pesapal";
import { db, isDatabaseConfigured } from "@/lib/db";
import { listings, payments, plans, users } from "@/lib/db/schema";

/*
  Start a plan purchase.

  The price comes from the plans table, never from the form. A price in
  a hidden field is a price the customer can edit, and the whole point
  of moving plans into the database was that the server can answer
  "what does Agent Pro cost" without asking the browser.

  A pending payment row is written BEFORE Pesapal is called, so the
  notification always has something to find. Written after, there is a
  window where a customer who pays instantly gets an IPN for an order
  this side has no record of.
*/

export interface CheckoutResult {
  ok: boolean;
  message: string;
}

export async function startPlanCheckout(
  _prev: CheckoutResult | null,
  formData: FormData,
): Promise<CheckoutResult> {
  if (!isDatabaseConfigured()) {
    return { ok: false, message: "Payments aren't connected yet." };
  }
  if (!isPesapalConfigured()) {
    return {
      ok: false,
      message: "Card and Mobile Money payment isn't switched on yet.",
    };
  }

  const user = await getSessionUser();
  if (!user) redirect("/sign-in");
  if (!canAgent(user.role, "billing.own.manage")) {
    return {
      ok: false,
      message: "Plans are for agent accounts. Get in touch and we'll switch yours over.",
    };
  }

  const planId = String(formData.get("planId") ?? "");
  const [plan] = await db
    .select()
    .from(plans)
    .where(eq(plans.id, planId))
    .limit(1);

  if (!plan || !plan.active) {
    return { ok: false, message: "That plan isn't available." };
  }
  if (plan.priceUgx <= 0) {
    return { ok: false, message: "That plan is free — nothing to pay." };
  }

  const [profile] = await db
    .select({ phone: users.phone, email: users.email, name: users.fullName })
    .from(users)
    .where(eq(users.id, user.id))
    .limit(1);

  // Our reference travels to Pesapal and comes back on the IPN, so the
  // row has to exist first and keep its id.
  const [created] = await db
    .insert(payments)
    .values({
      userId: user.id,
      purchase: "subscription",
      amountUgx: plan.priceUgx,
      currency: "UGX",
      status: "pending",
      provider: "pesapal",
      // Which plan this buys. Read back during fulfilment rather than
      // trusted from the return URL.
      providerPayload: { planId: plan.id },
    })
    .returning({ id: payments.id });

  const site = process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";

  let redirectUrl: string;
  try {
    const order = await submitOrder({
      id: created.id,
      amount: Number(plan.priceUgx),
      currency: "UGX",
      description: `Zubia ${plan.name}`,
      callbackUrl: `${site}/account/billing/return`,
      email: profile?.email ?? null,
      phone: profile?.phone ?? null,
      firstName: profile?.name?.split(" ")[0] ?? null,
      lastName: profile?.name?.split(" ").slice(1).join(" ") || null,
    });
    redirectUrl = order.redirectUrl;

    await db
      .update(payments)
      .set({ providerRef: order.orderTrackingId })
      .where(eq(payments.id, created.id));
  } catch (error) {
    const message =
      error instanceof Error ? error.message : "Couldn't reach Pesapal.";
    await db
      .update(payments)
      .set({ status: "failed", failureReason: message })
      .where(eq(payments.id, created.id));
    return { ok: false, message };
  }

  // Pesapal hosts the payment page; this leaves our site.
  redirect(redirectUrl);
}


/*
  Buy a one-off extra for a listing.

  Three checks again, and the ownership one is the point: the listing
  id comes from the browser, so without it anyone could boost somebody
  else's listing — or, worse, pay to have a rival's title checked and
  learn the result.

  The price comes from lib/billing/extras.ts, never from the form.
*/
export async function startExtraCheckout(
  _prev: CheckoutResult | null,
  formData: FormData,
): Promise<CheckoutResult> {
  if (!isDatabaseConfigured()) {
    return { ok: false, message: "Payments aren't connected yet." };
  }
  if (!isPesapalConfigured()) {
    return {
      ok: false,
      message: "Card and Mobile Money payment isn't switched on yet.",
    };
  }

  const user = await getSessionUser();
  if (!user) redirect("/sign-in");
  if (!canAgent(user.role, "billing.own.manage")) {
    return { ok: false, message: "Extras are for agent accounts." };
  }

  const extra = findExtra(String(formData.get("extraId") ?? ""));
  if (!extra) return { ok: false, message: "That extra isn't available." };

  const listingId = String(formData.get("listingId") ?? "");
  const [listing] = await db
    .select({ id: listings.id, ownerId: listings.ownerId, title: listings.title })
    .from(listings)
    .where(eq(listings.id, listingId))
    .limit(1);

  if (!listing || !owns(user.id, listing)) {
    return { ok: false, message: "That listing isn't yours." };
  }

  const [profile] = await db
    .select({ phone: users.phone, email: users.email, name: users.fullName })
    .from(users)
    .where(eq(users.id, user.id))
    .limit(1);

  const [created] = await db
    .insert(payments)
    .values({
      userId: user.id,
      purchase: extra.kind,
      listingId: listing.id,
      amountUgx: extra.priceUgx,
      currency: "UGX",
      status: "pending",
      provider: "pesapal",
      // Which extra this buys, read back at fulfilment rather than
      // trusted from the return URL.
      providerPayload: { extraId: extra.id },
    })
    .returning({ id: payments.id });

  const site = process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";

  let redirectUrl: string;
  try {
    const order = await submitOrder({
      id: created.id,
      amount: extra.priceUgx,
      currency: "UGX",
      description: `Zubia ${extra.name}`,
      callbackUrl: `${site}/account/billing/return`,
      email: profile?.email ?? null,
      phone: profile?.phone ?? null,
      firstName: profile?.name?.split(" ")[0] ?? null,
      lastName: profile?.name?.split(" ").slice(1).join(" ") || null,
    });
    redirectUrl = order.redirectUrl;
    await db
      .update(payments)
      .set({ providerRef: order.orderTrackingId })
      .where(eq(payments.id, created.id));
  } catch (error) {
    const message =
      error instanceof Error ? error.message : "Couldn't reach Pesapal.";
    await db
      .update(payments)
      .set({ status: "failed", failureReason: message })
      .where(eq(payments.id, created.id));
    return { ok: false, message };
  }

  redirect(redirectUrl);
}
