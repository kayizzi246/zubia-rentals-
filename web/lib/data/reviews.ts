import "server-only";
import { and, avg, count, desc, eq, sql } from "drizzle-orm";
import { requirePermission } from "@/lib/auth";
import type { SessionUser } from "@/lib/auth/session";
import { getAgents } from "@/lib/data/agents";
import { db, isDatabaseConfigured } from "@/lib/db";
import type { ReviewStatus } from "@/lib/db/enums";
import { agentProfiles, agentReviews, listings, users } from "@/lib/db/schema";
import { rateLimit } from "@/lib/rate-limit";

/*
  Reviews of agents.

  Only approved ones are ever counted or shown. There is no seeding and
  no default score: an agent nobody has reviewed says so.
*/

export const MAX_REVIEW = 1000;

export interface AgentReview {
  id: string;
  /** First name and an initial. Never the full name or the email. */
  name: string;
  rating: number;
  body: string;
  createdAt: string;
}

function publicName(fullName: string | null): string {
  const [first, ...rest] = (fullName ?? "").trim().split(/\s+/).filter(Boolean);
  if (!first) return "Zubia user";
  const last = rest.at(-1);
  return last ? `${first} ${last[0].toUpperCase()}.` : first;
}

/** Up to 50 approved reviews of one agent, newest first. */
export async function getReviews(agentKey: string): Promise<AgentReview[]> {
  if (!isDatabaseConfigured()) return [];
  const rows = await db
    .select({
      id: agentReviews.id,
      fullName: users.fullName,
      rating: agentReviews.rating,
      body: agentReviews.body,
      createdAt: agentReviews.createdAt,
    })
    .from(agentReviews)
    .innerJoin(users, eq(users.id, agentReviews.userId))
    .where(and(eq(agentReviews.agentKey, agentKey), eq(agentReviews.status, "approved")))
    .orderBy(desc(agentReviews.createdAt))
    .limit(50);
  return rows.map(({ fullName, createdAt, ...r }) => ({
    ...r,
    name: publicName(fullName),
    createdAt: createdAt.toISOString(),
  }));
}

/** The score of one agent, over every approved review. */
export async function getRating(
  agentKey: string,
): Promise<{ rating: number | null; reviewCount: number }> {
  if (!isDatabaseConfigured()) return { rating: null, reviewCount: 0 };
  const [row] = await db
    .select({ rating: avg(agentReviews.rating), n: count() })
    .from(agentReviews)
    .where(and(eq(agentReviews.agentKey, agentKey), eq(agentReviews.status, "approved")));
  return {
    rating: row?.rating ? Math.round(Number(row.rating) * 10) / 10 : null,
    reviewCount: row?.n ?? 0,
  };
}

export type SubmitResult =
  | { ok: true; message: string }
  | { ok: false; message: string; reason: "invalid" | "own" | "limit"; retryAfter?: number };

/** Used by the website's form and the app's endpoint, so the rules match. */
export async function submitReview(
  user: SessionUser,
  input: { agent: string; rating: number; body: string },
): Promise<SubmitResult> {
  const invalid = (message: string): SubmitResult => ({ ok: false, message, reason: "invalid" });
  const agentKey = input.agent.trim().toLowerCase();
  const body = input.body.trim();

  if (!Number.isInteger(input.rating) || input.rating < 1 || input.rating > 5) {
    return invalid("Choose 1 to 5 stars.");
  }
  if (body.length < 10) return invalid("Say a little about how it went.");
  if (body.length > MAX_REVIEW) return invalid(`Keep it under ${MAX_REVIEW} characters.`);
  if (!(await getAgents()).some((a) => a.key === agentKey)) {
    return invalid("That agent is not on Zubia any more.");
  }

  // Agents do not review themselves, by their listings or their profile.
  const [ownListing, ownProfile] = await Promise.all([
    db
      .select({ id: listings.id })
      .from(listings)
      .where(and(eq(listings.ownerId, user.id), sql`lower(btrim(${listings.sellerName})) = ${agentKey}`))
      .limit(1),
    db
      .select({ id: agentProfiles.id })
      .from(agentProfiles)
      .where(
        and(eq(agentProfiles.userId, user.id), sql`lower(btrim(${agentProfiles.displayName})) = ${agentKey}`),
      )
      .limit(1),
  ]);
  if (ownListing.length || ownProfile.length) {
    return { ok: false, message: "You can't review yourself.", reason: "own" };
  }

  const limit = rateLimit(`reviews:${user.id}`, 10, 60 * 60_000);
  if (!limit.allowed) {
    return {
      ok: false,
      message: "That's a lot of reviews. Try again later.",
      reason: "limit",
      retryAfter: limit.retryAfter,
    };
  }

  const now = new Date();
  await db
    .insert(agentReviews)
    .values({ agentKey, userId: user.id, rating: input.rating, body })
    .onConflictDoUpdate({
      target: [agentReviews.agentKey, agentReviews.userId],
      // Edited words have to be read again before they show.
      set: {
        rating: input.rating,
        body,
        status: "pending",
        reviewedAt: null,
        reviewedBy: null,
        createdAt: now,
        updatedAt: now,
      },
    });
  return { ok: true, message: "Thank you. It shows once we have checked it." };
}

export interface AdminReview {
  id: string;
  agentKey: string;
  rating: number;
  body: string;
  status: ReviewStatus;
  createdAt: Date;
  name: string | null;
  email: string;
}

/** For the admin queue: waiting first, then newest. */
export async function getAdminReviews(): Promise<AdminReview[]> {
  await requirePermission("messages.manage");
  return db
    .select({
      id: agentReviews.id,
      agentKey: agentReviews.agentKey,
      rating: agentReviews.rating,
      body: agentReviews.body,
      status: agentReviews.status,
      createdAt: agentReviews.createdAt,
      name: users.fullName,
      email: users.email,
    })
    .from(agentReviews)
    .innerJoin(users, eq(users.id, agentReviews.userId))
    .orderBy(sql`${agentReviews.status} <> 'pending'`, desc(agentReviews.createdAt))
    .limit(300);
}
