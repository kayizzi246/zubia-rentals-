/*
  The enum values, written once.

  db/migrations/001_schema.sql declares these types in Postgres, lib/db/schema.ts
  declares them for Drizzle, and the app needs them as TypeScript unions. This
  file is the single list all three agree on.

  It deliberately imports nothing, so client components can use it.
*/

export const USER_ROLES = [
  "user",
  "agent",
  "works_admin",
  "broker_admin",
  "super_admin",
] as const;
export type UserRole = (typeof USER_ROLES)[number];

/** Reviews of agents (db/migrations/003_agent_reviews.sql). */
export const REVIEW_STATUSES = ["pending", "approved", "rejected"] as const;
export type ReviewStatus = (typeof REVIEW_STATUSES)[number];

export const LISTING_STATUSES = [
  "pending",
  "approved",
  "rejected",
  "archived",
] as const;
export type ListingStatus = (typeof LISTING_STATUSES)[number];

export const MESSAGE_TOPICS = [
  "general",
  "report",
  "advertise",
  "plans",
  "help",
] as const;
export type MessageTopic = (typeof MESSAGE_TOPICS)[number];

// ---------------------------------------------------------------------------
// Agents and billing (db/migrations/002_agents_and_billing.sql)
// ---------------------------------------------------------------------------

export const AGENT_KINDS = ["individual", "agency", "developer"] as const;
export type AgentKind = (typeof AGENT_KINDS)[number];

export const VERIFICATION_STATUSES = [
  "unverified",
  "pending",
  "verified",
  "rejected",
] as const;
export type VerificationStatus = (typeof VERIFICATION_STATUSES)[number];

export const PLAN_INTERVALS = ["one_off", "monthly", "yearly"] as const;
export type PlanInterval = (typeof PLAN_INTERVALS)[number];

/** "trialing" and "active" both mean entitled. See the SQL for why
 *  "past_due" does not immediately cut access. */
export const SUBSCRIPTION_STATUSES = [
  "trialing",
  "active",
  "past_due",
  "canceled",
  "expired",
] as const;
export type SubscriptionStatus = (typeof SUBSCRIPTION_STATUSES)[number];

export const PAYMENT_STATUSES = [
  "pending",
  "succeeded",
  "failed",
  "refunded",
] as const;
export type PaymentStatus = (typeof PAYMENT_STATUSES)[number];

export const PURCHASE_KINDS = [
  "subscription",
  "listing_fee",
  "boost",
  "title_check",
] as const;
export type PurchaseKind = (typeof PURCHASE_KINDS)[number];

/** Statuses that mean a subscription currently entitles its owner. */
export const ENTITLING_SUBSCRIPTION_STATUSES = [
  "trialing",
  "active",
  "past_due",
] as const satisfies readonly SubscriptionStatus[];
