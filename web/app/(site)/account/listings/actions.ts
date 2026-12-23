"use server";

import { randomBytes } from "node:crypto";
import { and, count, eq, inArray } from "drizzle-orm";
import { updateTag } from "next/cache";
import { redirect } from "next/navigation";
import { canAgent, owns } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";
import { entitlementsFor, withinListingQuota } from "@/lib/billing/entitlements";
import { LISTINGS_TAG } from "@/lib/data/listings";
import { db, isDatabaseConfigured } from "@/lib/db";
import { listings } from "@/lib/db/schema";
import { DISTRICTS } from "@/lib/search";

/*
  What an agent may do to their own listings.

  THREE CHECKS, AND ALL THREE ARE NEEDED

    1. capability  — is this account an agent at all?
    2. ownership   — is this particular listing theirs?
    3. entitlement — does their plan allow another one?

  Dropping any one of them is a real hole. Without (2) an agent edits
  anyone's listing. Without (3) the quota on /pricing is decoration.
  Without (1) any signed-in visitor can post property.

  They also fail differently, and the message says which: "you need an
  agent account", "that listing isn't yours", "your plan allows N".
  Someone who gets the wrong one of those gives up instead of paying.

  Nothing here trusts the browser. The agent form has no status field,
  and this action never reads one — a submission is always 'pending',
  so an agent cannot publish straight to the site.
*/

export interface ListingResult {
  ok: boolean;
  message: string;
  errors?: Record<string, string>;
}

const NOT_CONNECTED: ListingResult = {
  ok: false,
  message: "Listings aren't connected yet (the database isn't set up).",
};

/** Statuses that occupy a slot in the plan's quota. */
const COUNTS_TOWARD_QUOTA = ["pending", "approved"] as const;

/**
 * The signed-in agent, or null.
 *
 * Returns the capability answer and the identity together, because
 * every caller needs both and separating them invites one to be checked
 * without the other.
 */
async function currentAgent() {
  const user = await getSessionUser();
  if (!user) return null;
  if (!canAgent(user.role, "listings.own.manage")) return null;
  return user;
}

/** Short, readable, and unique enough: "zb-" plus 8 hex characters. */
function newListingId(): string {
  return `zb-${randomBytes(4).toString("hex")}`;
}

export async function createOwnListing(
  _prev: ListingResult | null,
  formData: FormData,
): Promise<ListingResult> {
  if (!isDatabaseConfigured()) return NOT_CONNECTED;

  const agent = await currentAgent();
  if (!agent) {
    return {
      ok: false,
      message: "You need an agent account to list a property.",
    };
  }

  const title = String(formData.get("title") ?? "").trim();
  const type = String(formData.get("type") ?? "");
  const district = String(formData.get("district") ?? "").trim();
  const area = String(formData.get("area") ?? "").trim();
  const priceRaw = String(formData.get("priceUGX") ?? "").replace(/[^0-9]/g, "");
  const description = String(formData.get("description") ?? "").trim();
  const sizeRaw = String(formData.get("sizeDecimals") ?? "").replace(/[^0-9.]/g, "");
  const tenure = String(formData.get("tenure") ?? "");

  const errors: Record<string, string> = {};
  if (title.length < 6) errors.title = "Give it a title of at least 6 characters.";
  if (title.length > 160) errors.title = "That title is too long.";
  if (!["buy", "rent", "land"].includes(type)) errors.type = "Pick what this is.";
  if (!DISTRICTS.includes(district)) errors.district = "Pick a district.";
  if (area.length < 2) errors.area = "Which area is it in?";
  const priceUGX = Number(priceRaw);
  if (!priceUGX || priceUGX < 1000) errors.priceUGX = "Enter the price in shillings.";
  if (description.length < 20) {
    errors.description = "Say a little more — at least 20 characters.";
  }
  /*
    The database requires size_decimals > 0 on every listing, rentals
    included. Asked for rather than defaulted: a hardcoded 0 fails the
    CHECK and a hardcoded 1 is a number nobody measured, printed on the
    listing as fact.
  */
  const sizeDecimals = Number(sizeRaw);
  if (!sizeDecimals || sizeDecimals <= 0) {
    errors.sizeDecimals = "Enter the plot size in decimals.";
  }
  if (!["mailo", "freehold", "leasehold", "kibanja", "condominium"].includes(tenure)) {
    errors.tenure = "Pick the land tenure.";
  }
  if (Object.keys(errors).length > 0) {
    return { ok: false, message: "Please fix the highlighted fields.", errors };
  }

  const entitlements = await entitlementsFor(agent.id);

  /*
    Count and insert in one transaction.

    Counting first and inserting after lets two submissions at the same
    moment both see "0 of 1 used" and both succeed. Inside a
    transaction the second waits, re-reads, and is refused.
  */
  let created: string | null = null;
  try {
    created = await db.transaction(async (tx) => {
      const [{ used }] = await tx
        .select({ used: count() })
        .from(listings)
        .where(
          and(
            eq(listings.ownerId, agent.id),
            inArray(listings.status, [...COUNTS_TOWARD_QUOTA]),
          ),
        );

      if (!withinListingQuota(entitlements, used)) return null;

      const id = newListingId();
      await tx.insert(listings).values({
        id,
        type: type as "buy" | "rent" | "land",
        title,
        priceUgx: priceUGX,
        area,
        district,
        sizeDecimals: String(sizeDecimals),
        tenure: tenure as "mailo" | "freehold" | "leasehold" | "kibanja" | "condominium",
        description,
        // Always pending. The agent form has no status field and this
        // action never reads one, so nothing can publish itself.
        status: "pending",
        submittedAt: new Date(),
        ownerId: agent.id,
        // Contact shown on the listing comes from the account, not the
        // form: a listing cannot advertise someone else's number.
        sellerName: agent.fullName,
        sellerType: "agency",
        photos: [],
      });
      return id;
    });
  } catch {
    return { ok: false, message: "Couldn't save that. Try again." };
  }

  if (created === null) {
    const quota = entitlements.listingQuota ?? 0;
    return {
      ok: false,
      message:
        quota === 0
          ? "Your plan doesn't include any live listings yet. Choose a plan to start listing."
          : `Your plan allows ${quota} live ${quota === 1 ? "listing" : "listings"}. Withdraw one, or move up a plan.`,
    };
  }

  updateTag(LISTINGS_TAG);
  redirect(`/account/listings?submitted=${created}`);
}

/**
 * Take a listing off the site.
 *
 * Archive rather than delete: the enquiries it received reference it,
 * and a deleted listing turns a lead into a row about nothing. It also
 * frees a quota slot, since archived is not a counted status.
 */
export async function withdrawOwnListing(formData: FormData): Promise<void> {
  if (!isDatabaseConfigured()) return;

  const agent = await currentAgent();
  if (!agent) return;

  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const [row] = await db
    .select({ id: listings.id, ownerId: listings.ownerId })
    .from(listings)
    .where(eq(listings.id, id))
    .limit(1);

  // The ownership check. Without it, any agent could archive any
  // listing on Zubia by posting its id.
  if (!row || !owns(agent.id, row)) return;

  await db
    .update(listings)
    .set({ status: "archived" })
    .where(eq(listings.id, id));

  updateTag(LISTINGS_TAG);
}
