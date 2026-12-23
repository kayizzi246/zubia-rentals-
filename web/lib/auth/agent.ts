/*
  What an agent may do, as distinct from what an admin may do.

  WHY THIS IS NOT IN lib/permissions.ts

  Admin permissions are global: "listings.manage" means every listing on
  Zubia. Agent rights are never global — they are always "...of mine".
  Those are different questions, and answering both from one table is how
  an agent ends up editing somebody else's listing because a check was
  written as can(role, "listings.manage") and a row was added to the
  wrong map.

  So `can()` keeps its meaning (admin, global) and returns false for an
  agent, exactly as before. This file adds the second question.

  A capability here is NEVER sufficient on its own. It says "an agent may
  edit listings of theirs"; it cannot say whether THIS listing is theirs.
  Every call site must also check ownership — use owns() below, and read
  the note on it.
*/

import type { UserRole } from "@/lib/db/enums";

/** Roles that act as an agent. Admins are not agents; they have their own path. */
export function isAgentRole(role: UserRole): boolean {
  return role === "agent";
}

export type AgentCapability =
  /** Create a listing and edit or withdraw their own. */
  | "listings.own.manage"
  /** See enquiries on their own listings. */
  | "leads.own.view"
  /** Edit their public agent profile. */
  | "profile.own.manage"
  /** Buy and manage their own subscription. */
  | "billing.own.manage";

const AGENT_CAPABILITIES: AgentCapability[] = [
  "listings.own.manage",
  "leads.own.view",
  "profile.own.manage",
  "billing.own.manage",
];

/**
 * Whether this role may do something to its OWN records.
 *
 * Deliberately independent of subscription state. Whether somebody has
 * paid is a separate question with a separate answer — see
 * lib/billing/entitlements.ts — because the two fail differently: no
 * capability is "you are not an agent", no entitlement is "your plan
 * ran out", and a person who sees the wrong one of those gives up.
 */
export function canAgent(role: UserRole, capability: AgentCapability): boolean {
  return isAgentRole(role) && AGENT_CAPABILITIES.includes(capability);
}

/**
 * Whether a record belongs to this user.
 *
 * Trivial, and that is the point: ownership checks get written inline,
 * inconsistently, and then one of them compares the wrong pair of ids.
 * Having one function means there is one thing to grep for when asking
 * "is every agent write actually scoped?".
 *
 * Null ownerId returns false. A listing with no owner belongs to Zubia,
 * not to whoever asked about it.
 */
export function owns(
  userId: string,
  record: { ownerId?: string | null; userId?: string | null; agentId?: string | null },
): boolean {
  const owner = record.ownerId ?? record.userId ?? record.agentId ?? null;
  return owner !== null && owner === userId;
}
