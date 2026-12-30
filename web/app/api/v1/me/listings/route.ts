import { asc, eq } from "drizzle-orm";
import { becomeAgent } from "@/lib/auth/account";
import { getApiUser } from "@/lib/auth/session";
import { entitlementsFor, photoLimit } from "@/lib/billing/entitlements";
import { EXTRAS } from "@/lib/billing/extras";
import { isPesapalConfigured } from "@/lib/billing/pesapal";
import { addListing, myListings, stateOf } from "@/lib/data/my-listings";
import { newsFor } from "@/lib/data/news";
import { db, isDatabaseConfigured } from "@/lib/db";
import { agentProfiles, payments, plans } from "@/lib/db/schema";
import { isStorageConfigured } from "@/lib/storage/r2";
import { ok, unauthorized, unavailable } from "../../_lib/respond";
import { agentFrom, jsonBody, refreshListings, refusal } from "../_agent";

/*
  GET  /api/v1/me/listings   everything the app's My listings page shows
  POST /api/v1/me/listings   add one. It waits to be checked.

  One request for the whole page, because every request from a phone here
  is slow and paid for.
*/

export async function GET(request: Request) {
  if (!isDatabaseConfigured()) return unavailable("Listing is not switched on yet.");
  let user = await getApiUser(request);
  if (!user) return unauthorized("Sign in to manage your listings.");
  // Somebody who joined to save homes and now has one to let. Opening
  // this page is them asking, and it is free either way.
  if (user.role === "user") {
    await becomeAgent(user.id);
    user = { ...user, role: "agent" };
  }

  const agent = user;
  const [mine, plan, [profile], forSale, checks] = await Promise.all([
    myListings(agent.id),
    entitlementsFor(agent.id),
    db.select().from(agentProfiles).where(eq(agentProfiles.userId, agent.id)).limit(1),
    db.select().from(plans).where(eq(plans.active, true)).orderBy(asc(plans.sortOrder)),
    db
      .select({ listingId: payments.listingId, purchase: payments.purchase, status: payments.status })
      .from(payments)
      .where(eq(payments.userId, agent.id)),
  ]);
  const ordered = new Set(
    checks
      .filter((p) => p.purchase === "title_check" && p.status === "succeeded")
      .map((p) => p.listingId),
  );
  const now = new Date();

  return ok({
    name: profile?.displayName ?? agent.fullName ?? "",
    phone: profile?.whatsapp ?? profile?.publicPhone ?? null,
    plan: {
      id: plan.planId,
      name: plan.trialing ? "Free trial" : (plan.planName ?? "Free"),
      paid: plan.planId !== null && !plan.trialing,
      daysLeft: plan.endsAt ? Math.max(0, Math.ceil((+plan.endsAt - +now) / 864e5)) : null,
      listingQuota: plan.listingQuota,
      used: mine.filter(({ row }) => ["live", "checking"].includes(stateOf(row))).length,
      photoLimit: photoLimit(plan),
    },
    // False until the keys are on the server; the app then hides the
    // buttons instead of offering what will fail.
    paymentsOn: isPesapalConfigured(),
    photosOn: isStorageConfigured(),
    plans: forSale
      .filter((p) => p.billing !== "one_off" && p.priceUgx > 0)
      .map((p) => ({
        id: p.id,
        name: p.name,
        priceUGX: p.priceUgx,
        per: p.billing === "yearly" ? "year" : "month",
        listingQuota: p.listingQuota,
        photoLimit: p.photoQuota,
      })),
    extras: EXTRAS.map((e) => ({ id: e.id, kind: e.kind, name: e.name, priceUGX: e.priceUgx, summary: e.summary })),
    news: newsFor(mine, plan),
    listings: mine.map(({ row, numbers }) => ({
      id: row.id,
      type: row.type,
      title: row.title,
      priceUGX: row.priceUgx,
      area: row.area,
      district: row.district,
      description: row.description,
      photos: row.photos,
      state: stateOf(row),
      reason: row.rejectionReason,
      endsAt: row.expiresAt?.toISOString() ?? null,
      boostedUntil: row.boostedUntil && row.boostedUntil > now ? row.boostedUntil.toISOString() : null,
      titleChecked: row.titleChecked,
      titleCheckOrdered: ordered.has(row.id),
      numbers,
    })),
  });
}

export async function POST(request: Request) {
  const { user, no } = await agentFrom(request);
  if (no) return no;
  const added = await addListing(user, await jsonBody(request));
  if (!added.ok) return refusal(added);
  refreshListings();
  return ok({ id: added.id }, { status: 201 });
}
