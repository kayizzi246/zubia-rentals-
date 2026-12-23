/*
  The agent inbox, checked against a real database.

  The point of this file is the scoping. An inbox that shows the wrong
  agent somebody else's leads - names, phone numbers, and what they
  asked about - is a data leak, not a display bug, and it is the kind
  that looks completely normal on the one account you happen to test
  with. So two agents are created here, not one.

  Mirrors what the route does, in the same order, rather than trusting
  that it compiles.
*/
import { and, desc, eq, isNull, or, sql } from "drizzle-orm";
import { db } from "../lib/db";
import { canAgent } from "../lib/auth/agent";
import { contactMessages, listings, users } from "../lib/db/schema";

const A = "verify-inbox-a@example.test";
const B = "verify-inbox-b@example.test";

let pass = 0,
  fail = 0;
function check(name: string, ok: boolean, extra = "") {
  console.log(`${ok ? "PASS" : "FAIL"}  ${name}${extra ? " — " + extra : ""}`);
  ok ? pass++ : fail++;
}

/** What GET /api/v1/messages does, for one agent. */
async function inboxOf(agentId: string) {
  return db
    .select({ id: contactMessages.id, name: contactMessages.name })
    .from(contactMessages)
    .where(eq(contactMessages.agentId, agentId))
    .orderBy(desc(contactMessages.createdAt));
}

/** What PATCH does: the ownership condition is inside the UPDATE. */
async function markRead(agentId: string, ids: string[]) {
  return db
    .update(contactMessages)
    .set({ agentReadAt: new Date() })
    .where(
      and(
        eq(contactMessages.agentId, agentId),
        isNull(contactMessages.agentReadAt),
        or(...ids.map((id) => eq(contactMessages.id, id))),
      ),
    )
    .returning({ id: contactMessages.id });
}

async function main() {
  // Clean slate. Messages first: agent_id is ON DELETE SET NULL, so
  // deleting the users would leave the rows behind, un-owned and
  // invisible to the next run - which would then pass for the wrong
  // reason.
  const olds = await db
    .select({ id: users.id })
    .from(users)
    .where(or(eq(users.email, A), eq(users.email, B)));
  for (const o of olds) {
    await db.delete(contactMessages).where(eq(contactMessages.agentId, o.id));
    await db.delete(listings).where(eq(listings.ownerId, o.id));
    await db.delete(users).where(eq(users.id, o.id));
  }

  const [a] = await db
    .insert(users)
    .values({ email: A, fullName: "Agent A", role: "agent" })
    .returning({ id: users.id });
  const [b] = await db
    .insert(users)
    .values({ email: B, fullName: "Agent B", role: "agent" })
    .returning({ id: users.id });
  const [viewer] = await db
    .insert(users)
    .values({ email: "verify-inbox-c@example.test", fullName: "Not An Agent", role: "user" })
    .returning({ id: users.id })
    .onConflictDoNothing();

  check("agent may view own leads", canAgent("agent", "leads.own.view"));
  check(
    "a non-agent role may not",
    !canAgent("user", "leads.own.view"),
    "user",
  );

  // Two leads for A, one for B.
  const [m1] = await db
    .insert(contactMessages)
    .values({ name: "Renter One", message: "Is it still free?", agentId: a.id })
    .returning({ id: contactMessages.id });
  const [m2] = await db
    .insert(contactMessages)
    .values({ name: "Renter Two", message: "Can I see it today?", agentId: a.id })
    .returning({ id: contactMessages.id });
  const [m3] = await db
    .insert(contactMessages)
    .values({ name: "Renter Three", message: "What is the deposit?", agentId: b.id })
    .returning({ id: contactMessages.id });

  const inboxA = await inboxOf(a.id);
  const inboxB = await inboxOf(b.id);
  check("A sees exactly their own two", inboxA.length === 2, `${inboxA.length}`);
  check("B sees exactly their own one", inboxB.length === 1, `${inboxB.length}`);
  check(
    "A cannot see B's lead",
    !inboxA.some((m) => m.id === m3.id),
  );

  // The attack this is really here for: B knows A's message id.
  const stolen = await markRead(b.id, [m1.id]);
  check("B cannot mark A's lead read", stolen.length === 0, `${stolen.length} rows`);

  const [stillUnread] = await db
    .select({ readAt: contactMessages.agentReadAt })
    .from(contactMessages)
    .where(eq(contactMessages.id, m1.id));
  check("A's lead is still unread afterwards", stillUnread.readAt === null);

  // A marking their own.
  const mine = await markRead(a.id, [m1.id, m2.id]);
  check("A marks both of their own read", mine.length === 2, `${mine.length}`);

  // Idempotent: a retry from a phone on a bad connection.
  const again = await markRead(a.id, [m1.id, m2.id]);
  check("marking read twice changes nothing", again.length === 0, `${again.length}`);

  const [countA] = await db
    .select({ unread: sql<number>`count(*)::int` })
    .from(contactMessages)
    .where(and(eq(contactMessages.agentId, a.id), isNull(contactMessages.agentReadAt)));
  check("A's unread count is zero", countA.unread === 0, `${countA.unread}`);

  const [countB] = await db
    .select({ unread: sql<number>`count(*)::int` })
    .from(contactMessages)
    .where(and(eq(contactMessages.agentId, b.id), isNull(contactMessages.agentReadAt)));
  check("B's unread count is untouched at one", countB.unread === 1, `${countB.unread}`);

  // Cleanup.
  for (const id of [a.id, b.id, viewer?.id].filter(Boolean) as string[]) {
    await db.delete(contactMessages).where(eq(contactMessages.agentId, id));
    await db.delete(users).where(eq(users.id, id));
  }

  console.log(`\n${pass}/${pass + fail} passed.`);
  process.exit(fail === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
