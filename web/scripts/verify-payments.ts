/*
  Proves the fulfilment rules against a real Postgres, with the status
  fetcher stubbed. No gateway credentials needed, and no money moved to
  exercise a branch that only happens when a payment is reversed.

  What it has to show:
    - a completed payment grants a subscription
    - running it again changes nothing (the IPN and the return page
      both call it, usually within a second of each other)
    - two at once grant one period, not two
    - an amount that does not match is refused
    - failed and reversed do not grant anything
    - a renewal extends from the existing end date, not from today
*/
import { and, eq, inArray } from "drizzle-orm";
import { db } from "../lib/db";
import { applyTransaction } from "../lib/billing/fulfil";
import type { TransactionStatus } from "../lib/billing/pesapal";
import { ENTITLING_SUBSCRIPTION_STATUSES } from "../lib/db/enums";
import { listings, payments, subscriptions, users } from "../lib/db/schema";
import { rowToListing } from "../lib/db/rows";
import { entitlementsFor } from "../lib/billing/entitlements";

const EMAIL = "verify-pay@example.test";
const TRACKING_IDS = ["trk-1","trk-2","trk-3","trk-4","trk-5","trk-6","trk-7","trk-x","trk-b1","trk-b2","trk-b3","trk-t1"];
let pass = 0, fail = 0;
function check(name: string, ok: boolean, extra = "") {
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${extra ? " — " + extra : ""}`);
  ok ? pass++ : fail++;
}

function status(over: Partial<TransactionStatus> = {}): TransactionStatus {
  return {
    statusCode: 1, description: "COMPLETED", amount: 120000, currency: "UGX",
    method: "MpesaKE", confirmationCode: "ABC123", paymentAccount: "0772000000",
    merchantReference: "", ...over,
  };
}

async function newPending(userId: string, amount = 120000, planId = "agent_pro_monthly") {
  const [p] = await db.insert(payments).values({
    userId, purchase: "subscription", amountUgx: amount, currency: "UGX",
    status: "pending", provider: "pesapal", providerPayload: { planId },
  }).returning({ id: payments.id });
  return p.id;
}

async function liveSub(userId: string) {
  const [s] = await db.select().from(subscriptions).where(and(
    eq(subscriptions.userId, userId),
    inArray(subscriptions.status, [...ENTITLING_SUBSCRIPTION_STATUSES]),
  )).limit(1);
  return s;
}

async function main() {
  /*
    Payments outlive their user on purpose — payments.user_id is
    `on delete set null`, because a financial record must not vanish
    with an account. So they are cleared by their tracking ids, or a
    rerun finds last run's rows and reports nonsense.
  */
  await db.delete(payments).where(inArray(payments.providerRef, TRACKING_IDS));
  const [old] = await db.select({ id: users.id }).from(users).where(eq(users.email, EMAIL));
  if (old) {
    await db.delete(payments).where(eq(payments.userId, old.id));
    await db.delete(users).where(eq(users.id, old.id));
  }
  const [u] = await db.insert(users).values({
    email: EMAIL, fullName: "Pay Tester", role: "agent",
  }).returning({ id: users.id });

  // 1. A completed payment grants the plan.
  let id = await newPending(u.id);
  let out = await applyTransaction("trk-1", async () => status({ merchantReference: id }));
  check("completed payment grants the plan", out.kind === "paid", `plan=${out.kind === "paid" ? out.planName : "-"}`);
  let ent = await entitlementsFor(u.id);
  check("entitlements now unlimited", ent.listingQuota === null, `plan=${ent.planName}`);
  const firstEnd = (await liveSub(u.id)).endsAt;

  // 2. Idempotent: the IPN and the return page both run this.
  out = await applyTransaction("trk-1", async () => status({ merchantReference: id }));
  check("second run is a no-op", out.kind === "paid");
  check("no second subscription period", (await liveSub(u.id)).endsAt.getTime() === firstEnd.getTime());

  // 3. Two at once grant one period, not two.
  const id2 = await newPending(u.id);
  const results = await Promise.all([
    applyTransaction("trk-2", async () => status({ merchantReference: id2 })),
    applyTransaction("trk-2", async () => status({ merchantReference: id2 })),
  ]);
  check("concurrent runs both answer paid", results.every((r) => r.kind === "paid"));
  const afterConcurrent = (await liveSub(u.id)).endsAt;
  const addedMonths = Math.round((afterConcurrent.getTime() - firstEnd.getTime()) / (30 * 864e5));
  check("concurrent runs extend once, not twice", addedMonths === 1, `${addedMonths} month(s) added`);

  // 4. Renewal extends from the existing end, not from today.
  check("renewal extends from the old end date", afterConcurrent > firstEnd);

  // 5. Amount mismatch is refused.
  const id3 = await newPending(u.id, 400000, "agency_monthly");
  const before = (await liveSub(u.id)).planId;
  out = await applyTransaction("trk-3", async () => status({ amount: 1000, merchantReference: id3 }));
  check("underpayment is refused", out.kind === "mismatch", out.kind === "mismatch" ? out.reason : "");
  check("plan unchanged after mismatch", (await liveSub(u.id)).planId === before);
  const [p3] = await db.select().from(payments).where(eq(payments.id, id3));
  check("mismatched payment marked failed", p3.status === "failed");

  // 6. Wrong currency is refused.
  const id4 = await newPending(u.id);
  out = await applyTransaction("trk-4", async () => status({ currency: "KES", merchantReference: id4 }));
  check("wrong currency is refused", out.kind === "mismatch");

  // 7. Failed and reversed grant nothing.
  const id5 = await newPending(u.id);
  out = await applyTransaction("trk-5", async () => status({ statusCode: 2, description: "Insufficient funds", merchantReference: id5 }));
  check("failed payment reports failed", out.kind === "failed");
  const id6 = await newPending(u.id);
  out = await applyTransaction("trk-6", async () => status({ statusCode: 3, merchantReference: id6 }));
  check("reversed payment reports reversed", out.kind === "reversed");

  // 8. Still-approving is pending, not failed.
  const id7 = await newPending(u.id);
  out = await applyTransaction("trk-7", async () => status({ statusCode: 0, description: "Pending Payment", merchantReference: id7 }));
  check("awaiting approval reads as pending", out.kind === "pending");
  const [p7] = await db.select().from(payments).where(eq(payments.id, id7));
  check("pending payment not yet settled", p7.status === "pending");

  // 9. An unknown order is not invented.
  out = await applyTransaction("trk-x", async () => status({ merchantReference: "does-not-exist" }));
  check("unknown order reports unknown", out.kind === "unknown");

  // ---- Extras -------------------------------------------------------
  const LID = "zb-paytest";
  await db.delete(listings).where(eq(listings.id, LID));
  await db.insert(listings).values({
    id: LID, type: "rent", title: "Boost test listing", priceUgx: 800000,
    area: "Ntinda", district: "Kampala", sizeDecimals: "25", tenure: "mailo",
    description: "A listing used by the payment verification script.",
    status: "approved", ownerId: u.id, sellerName: "Pay Tester",
    sellerType: "agency", photos: [],
  });

  async function newExtra(extraId: string, kind: "boost" | "title_check", amount: number) {
    const [p] = await db.insert(payments).values({
      userId: u.id, purchase: kind, listingId: LID, amountUgx: amount,
      currency: "UGX", status: "pending", provider: "pesapal",
      providerPayload: { extraId },
    }).returning({ id: payments.id });
    return p.id;
  }
  const boostOf = async () =>
    (await db.select({ b: listings.boostedUntil }).from(listings).where(eq(listings.id, LID)))[0].b;

  // 10. A boost sets boosted_until.
  const b1 = await newExtra("boost_7", "boost", 25000);
  out = await applyTransaction("trk-b1", async () => status({ amount: 25000, merchantReference: b1 }));
  check("boost payment reports paid", out.kind === "paid" && out.purchase === "boost");
  const after7 = await boostOf();
  const days7 = after7 ? Math.round((after7.getTime() - Date.now()) / 864e5) : 0;
  check("7-day boost sets boosted_until", days7 === 7, `${days7} days`);

  // 11. A second boost extends rather than restarts.
  const b2 = await newExtra("boost_14", "boost", 40000);
  out = await applyTransaction("trk-b2", async () => status({ amount: 40000, merchantReference: b2 }));
  const after21 = await boostOf();
  const days21 = after21 ? Math.round((after21.getTime() - Date.now()) / 864e5) : 0;
  check("a second boost extends, not restarts", days21 === 21, `${days21} days`);

  // 12. A live boost makes the listing read as featured.
  const [lrow] = await db.select().from(listings).where(eq(listings.id, LID));
  check("boosted listing reads as featured", rowToListing(lrow).featured === true);

  // 13. Paying for a title check must NOT set the badge.
  const t1 = await newExtra("title_check", "title_check", 120000);
  out = await applyTransaction("trk-t1", async () => status({ amount: 120000, merchantReference: t1 }));
  check("title check reports paid", out.kind === "paid" && out.purchase === "title_check");
  const [after] = await db.select({ tc: listings.titleChecked }).from(listings).where(eq(listings.id, LID));
  check("paying does NOT set the title-checked badge", after.tc === false);

  // 14. Underpaying a boost grants nothing.
  const b3 = await newExtra("boost_30", "boost", 70000);
  const beforeUnder = await boostOf();
  out = await applyTransaction("trk-b3", async () => status({ amount: 100, merchantReference: b3 }));
  check("underpaid boost is refused", out.kind === "mismatch");
  check("underpaid boost changes nothing", (await boostOf())?.getTime() === beforeUnder?.getTime());

  await db.delete(listings).where(eq(listings.id, LID));
  await db.delete(payments).where(eq(payments.userId, u.id));
  await db.delete(users).where(eq(users.id, u.id));
  console.log(`\n${pass} passed, ${fail} failed.`);
  process.exit(fail ? 1 : 0);
}
main().catch((e) => { console.error("ERROR:", e.message); process.exit(1); });
