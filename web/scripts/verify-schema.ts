// Queries every new table and column through Drizzle. If the TS schema
// and the SQL disagree on a name or type, the query errors here rather
// than in production.


import { db } from "../lib/db";
import { agentProfiles, contactMessages, listings, payments, plans, subscriptions } from "../lib/db/schema";

async function main() {
  const p = await db.select().from(plans).limit(10);
  console.log("plans:", p.length, p.map((x) => `${x.id}=${x.priceUgx}/${x.billing} quota=${x.listingQuota ?? "unlimited"} trial=${x.trialDays}`).join("\n       "));

  await db.select().from(agentProfiles).limit(1);
  console.log("agent_profiles: query ok");
  await db.select().from(subscriptions).limit(1);
  console.log("subscriptions: query ok");
  await db.select().from(payments).limit(1);
  console.log("payments: query ok");

  // The new columns on existing tables.
  const l = await db
    .select({
      id: listings.id,
      ownerId: listings.ownerId,
      submittedAt: listings.submittedAt,
      reviewedBy: listings.reviewedBy,
      rejectionReason: listings.rejectionReason,
      boostedUntil: listings.boostedUntil,
      expiresAt: listings.expiresAt,
    })
    .from(listings)
    .limit(1);
  console.log("listings new columns: query ok", l.length ? "(row present)" : "(table empty)");

  await db
    .select({ id: contactMessages.id, agentId: contactMessages.agentId, agentReadAt: contactMessages.agentReadAt })
    .from(contactMessages)
    .limit(1);
  console.log("contact_messages new columns: query ok");
  process.exit(0);
}
main().catch((e) => { console.error("FAILED:", e.message); process.exit(1); });
