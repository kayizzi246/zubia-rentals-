"use server";

import { redirect } from "next/navigation";
import { getSessionUser } from "@/lib/auth/session";
import { openCheckout, type Purchase } from "@/lib/billing/checkout";
import { isDatabaseConfigured } from "@/lib/db";

// The rules live in lib/billing/checkout.ts, which the app uses too.

export interface CheckoutResult {
  ok: boolean;
  message: string;
}

async function start(buy: Purchase): Promise<CheckoutResult> {
  if (!isDatabaseConfigured()) {
    return { ok: false, message: "Payments aren't connected yet." };
  }
  const user = await getSessionUser();
  if (!user) redirect("/sign-in");

  const checkout = await openCheckout(user, buy);
  if (!checkout.ok) return checkout;
  // Pesapal hosts the payment page; this leaves our site.
  redirect(checkout.url);
}

export async function startPlanCheckout(
  _prev: CheckoutResult | null,
  formData: FormData,
): Promise<CheckoutResult> {
  return start({ planId: String(formData.get("planId") ?? "") });
}

export async function startExtraCheckout(
  _prev: CheckoutResult | null,
  formData: FormData,
): Promise<CheckoutResult> {
  return start({
    extraId: String(formData.get("extraId") ?? ""),
    listingId: String(formData.get("listingId") ?? ""),
  });
}
