"use server";

import { updateTag } from "next/cache";
import { redirect } from "next/navigation";
import { getSessionUser } from "@/lib/auth/session";
import { LISTINGS_TAG } from "@/lib/data/listings";
import { addListing, withdrawListing } from "@/lib/data/my-listings";
import { isDatabaseConfigured } from "@/lib/db";

// The rules live in lib/data/my-listings.ts, which the app uses too.

export interface ListingResult {
  ok: boolean;
  message: string;
  errors?: Record<string, string>;
}

export async function createOwnListing(
  _prev: ListingResult | null,
  formData: FormData,
): Promise<ListingResult> {
  if (!isDatabaseConfigured()) {
    return { ok: false, message: "Listings aren't connected yet (the database isn't set up)." };
  }
  const user = await getSessionUser();
  if (!user) return { ok: false, message: "Sign in to list a property." };

  const added = await addListing(user, Object.fromEntries(formData));
  if (!added.ok) {
    // A missing phone has no field on this form, so it is said out loud.
    const errors = added.errors?.phone ? undefined : added.errors;
    return { ok: false, message: added.message, errors };
  }

  updateTag(LISTINGS_TAG);
  redirect(`/account/listings?submitted=${added.id}`);
}

export async function withdrawOwnListing(formData: FormData): Promise<void> {
  if (!isDatabaseConfigured()) return;
  const user = await getSessionUser();
  if (!user) return;
  await withdrawListing(user, String(formData.get("id") ?? ""));
  updateTag(LISTINGS_TAG);
}
