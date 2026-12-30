/*
  End-to-end check of the agent path, against a real database.

  Exercises the three gates that matter -- capability, ownership and
  quota -- by doing what the server actions do, in the same order,
  rather than trusting that they compile.
*/
import { and, count, eq, inArray } from "drizzle-orm";
import { db } from "../lib/db";
import { canAgent, owns } from "../lib/auth/agent";
import { entitlementsFor, withinListingQuota } from "../lib/billing/entitlements";
import { agentProfiles, listings, plans, subscriptions, users } from "../lib/db/schema";

const EMAIL = "verify-agent@example.test";
let pass = 0, fail = 0;
function check(name: string, ok: boolean, extra = "") {
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${extra ? " — " + extra : ""}`);
  ok ? pass++ : fail++;
}

async function main() {
  // Clean slate.
  const [old] = await db.select({ id: users.id }).from(users).where(eq(users.email, EMAIL));
  if (old) {
    await db.delete(listings).where(eq(listings.ownerId, old.id));
    await db.delete(users).where(eq(users.id, old.id));
  }

  // 1. Signup creates the account and its profile together.
  const userId = await db.transaction(async (tx) => {
    const [u] = await tx.insert(users).values({
      email: EMAIL, fullName: "Verify Agent", role: "agent",
    }).returning({ id: users.id });
    await tx.insert(agentProfiles).values({ userId: u.id, displayName: "Verify Lettings" });
    return u.id;
  });
  const [profile] = await db.select().from(agentProfiles).where(eq(agentProfiles.userId, userId));
  check("signup creates agent + profile atomically", !!profile, profile?.displayName);
  check("new agent is unverified", profile.verification === "unverified");

  // 2. Capability.
  check("agent has listings.own.manage", canAgent("agent", "listings.own.manage"));
  check("plain user does NOT", !canAgent("user", "listings.own.manage"));
  check("admin is not an agent", !canAgent("super_admin", "listings.own.manage"));

  // 3. Entitlement with no subscription.
  let ent = await entitlementsFor(userId);
  check("no subscription => one free listing", ent.listingQuota === 1, `plan=${ent.planName}`);
  check("no subscription => not a second one", withinListingQuota(ent, 0) && !withinListingQuota(ent, 1));

  // 4. Give them the owner plan (quota 1) and re-check.
  await db.insert(subscriptions).values({
    userId, planId: "owner_free",
    endsAt: new Date(Date.now() + 30 * 864e5),
    status: "active",
  });
  ent = await entitlementsFor(userId);
  check("owner_free => quota 1", ent.listingQuota === 1, `plan=${ent.planName}`);
  check("0 used => may list", withinListingQuota(ent, 0));
  check("1 used => may NOT list", !withinListingQuota(ent, 1));

  // 5. Insert a listing the way the action does.
  await db.insert(listings).values({
    id: "zb-verify1", type: "rent", title: "Verify test listing", priceUgx: 800000,
    area: "Ntinda", district: "Kampala", sizeDecimals: "25", tenure: "mailo",
    description: "A listing created by the verification script.",
    status: "pending", submittedAt: new Date(), ownerId: userId,
    sellerName: "Verify Agent", sellerType: "agency", photos: [],
  });
  const [{ used }] = await db.select({ used: count() }).from(listings)
    .where(and(eq(listings.ownerId, userId), inArray(listings.status, ["pending", "approved"])));
  check("listing counts toward quota", used === 1);
  check("quota now blocks a second", !withinListingQuota(ent, used));

  // 6. Ownership.
  const [row] = await db.select({ ownerId: listings.ownerId }).from(listings).where(eq(listings.id, "zb-verify1"));
  check("owner passes ownership check", owns(userId, row));
  check("someone else fails it", !owns("00000000-0000-0000-0000-000000000000", row));

  // 7. Withdrawing frees a slot.
  await db.update(listings).set({ status: "archived" }).where(eq(listings.id, "zb-verify1"));
  const [{ used: after }] = await db.select({ used: count() }).from(listings)
    .where(and(eq(listings.ownerId, userId), inArray(listings.status, ["pending", "approved"])));
  check("archived frees the quota slot", after === 0);

  // 8. Expired subscription stops entitling, even if status says active.
  // Both dates move: the period CHECK requires ends_at > starts_at, so a
  // subscription cannot be made to have ended before it began.
  await db.update(subscriptions).set({
    startsAt: new Date(Date.now() - 60 * 864e5),
    endsAt: new Date(Date.now() - 864e5),
  }).where(eq(subscriptions.userId, userId));
  ent = await entitlementsFor(userId);
  check("lapsed subscription falls back to free", ent.planId === null && ent.listingQuota === 1);

  // Tidy up.
  await db.delete(listings).where(eq(listings.ownerId, userId));
  await db.delete(users).where(eq(users.id, userId));
  const [plansLeft] = await db.select({ n: count() }).from(plans);
  console.log(`\n${pass} passed, ${fail} failed. (plans intact: ${plansLeft.n})`);
  process.exit(fail ? 1 : 0);
}
main().catch((e) => { console.error("ERROR:", e.message); process.exit(1); });
