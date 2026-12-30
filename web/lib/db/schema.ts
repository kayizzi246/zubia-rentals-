// Drizzle schema. This mirrors db/migrations/001_schema.sql exactly.
//
// The SQL file is the source of truth: it is what actually creates the
// database, and it holds the CHECK constraints and partial indexes that
// Drizzle cannot fully express. This file exists so queries are typed and
// so column names are written once.
//
// If you change one, change the other.

import {
  bigint,
  jsonb,
  boolean,
  date,
  doublePrecision,
  index,
  integer,
  numeric,
  pgEnum,
  pgTable,
  primaryKey,
  smallint,
  text,
  timestamp,
  unique,
  uuid,
} from "drizzle-orm/pg-core";
import {
  AGENT_KINDS,
  LISTING_STATUSES,
  MESSAGE_TOPICS,
  PAYMENT_STATUSES,
  PLAN_INTERVALS,
  PURCHASE_KINDS,
  REVIEW_STATUSES,
  SUBSCRIPTION_STATUSES,
  USER_ROLES,
  VERIFICATION_STATUSES,
} from "./enums";

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

export const listingTypeEnum = pgEnum("listing_type", ["buy", "rent", "land"]);

export const tenureEnum = pgEnum("tenure", [
  "mailo",
  "freehold",
  "leasehold",
  "kibanja",
  "condominium",
]);

export const sellerTypeEnum = pgEnum("seller_type", [
  "owner",
  "broker",
  "agency",
  "developer",
]);

// These three come from ./enums so the app's unions and the database types
// cannot drift apart.
export const listingStatusEnum = pgEnum("listing_status", LISTING_STATUSES);
export const messageTopicEnum = pgEnum("message_topic", MESSAGE_TOPICS);
export const userRoleEnum = pgEnum("user_role", USER_ROLES);

export const unitTypeEnum = pgEnum("unit_type", [
  "single_room",
  "double_room",
  "bedsitter",
  "one_bedroom",
  "two_bedroom",
  "three_bedroom",
  "house",
  "bq",
  "hostel",
]);

export const bathroomKindEnum = pgEnum("bathroom_kind", [
  "inside",
  "outside_private",
  "shared",
]);

export const waterSourceEnum = pgEnum("water_source", [
  "piped_inside",
  "piped_yard",
  "shared_tap",
  "borehole",
]);

export const powerSupplyEnum = pgEnum("power_supply", [
  "own_yaka",
  "shared_meter",
  "included",
  "none",
]);

// ---------------------------------------------------------------------------
// Users
// ---------------------------------------------------------------------------

export const users = pgTable(
  "users",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    email: text("email").notNull(),
    /** Null until the person sets a password from an invite link. */
    passwordHash: text("password_hash"),
    fullName: text("full_name"),
    phone: text("phone"),
    role: userRoleEnum("role").notNull().default("user"),
    /** A hash of the one-time invite token, never the token itself. */
    inviteTokenHash: text("invite_token_hash"),
    inviteExpiresAt: timestamp("invite_expires_at", { withTimezone: true }),
    lastLoginAt: timestamp("last_login_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [
    index("users_role_idx").on(t.role),
    // The unique index on lower(email) and the partial invite index live in
    // the SQL migration: Drizzle cannot express either.
  ],
);

// ---------------------------------------------------------------------------
// Sessions
// ---------------------------------------------------------------------------

export const sessions = pgTable(
  "sessions",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    /** SHA-256 of the token. The token itself is never stored. */
    tokenHash: text("token_hash").notNull().unique(),
    userAgent: text("user_agent"),
    ip: text("ip"),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    lastUsedAt: timestamp("last_used_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [
    index("sessions_user_idx").on(t.userId),
    index("sessions_expires_idx").on(t.expiresAt),
  ],
);

// ---------------------------------------------------------------------------
// Listings
// ---------------------------------------------------------------------------

export const listings = pgTable(
  "listings",
  {
    id: text("id").primaryKey(),
    type: listingTypeEnum("type").notNull(),
    title: text("title").notNull(),
    // bigint comes back as a string by default; mode "number" keeps it a
    // number, which is safe because UGX prices are far below 2^53.
    priceUgx: bigint("price_ugx", { mode: "number" }).notNull(),
    area: text("area").notNull(),
    district: text("district").notNull(),
    bedrooms: integer("bedrooms"),
    bathrooms: integer("bathrooms"),
    /** 0 on a rental nobody measured (004). Never 0 on anything else. */
    sizeDecimals: numeric("size_decimals").notNull(),
    /** Null only on a rental (004). */
    tenure: tenureEnum("tenure"),
    titleChecked: boolean("title_checked").notNull().default(false),
    sellerType: sellerTypeEnum("seller_type").notNull(),
    featured: boolean("featured").notNull().default(false),
    photos: text("photos").array().notNull().default([]),
    sellerName: text("seller_name"),
    /** International digits without the +, e.g. 256772123456. */
    sellerPhone: text("seller_phone"),
    lat: doublePrecision("lat"),
    lng: doublePrecision("lng"),
    description: text("description").notNull().default(""),
    status: listingStatusEnum("status").notNull().default("pending"),
    ownerId: uuid("owner_id").references(() => users.id, {
      onDelete: "set null",
    }),
    // Review trail (002). submittedAt is when the agent sent it for
    // review, which is not when the row was created -- a draft can sit.
    submittedAt: timestamp("submitted_at", { withTimezone: true }),
    reviewedAt: timestamp("reviewed_at", { withTimezone: true }),
    reviewedBy: uuid("reviewed_by").references(() => users.id, {
      onDelete: "set null",
    }),
    rejectionReason: text("rejection_reason"),
    /** Paid placement, with an end. `featured` has no expiry. */
    boostedUntil: timestamp("boosted_until", { withTimezone: true }),
    /** Null means it never expires, as every pre-002 listing does. */
    expiresAt: timestamp("expires_at", { withTimezone: true }),

    // --- Rentals -----------------------------------------------------------
    unitType: unitTypeEnum("unit_type"),
    bathroom: bathroomKindEnum("bathroom"),
    ownKitchen: boolean("own_kitchen"),
    water: waterSourceEnum("water"),
    power: powerSupplyEnum("power"),
    fenced: boolean("fenced"),
    advanceMonths: smallint("advance_months"),
    depositMonths: smallint("deposit_months"),
    brokerFeeMonths: smallint("broker_fee_months"),

    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [
    index("listings_public_idx").on(t.status, t.type, t.district),
    index("listings_owner_idx").on(t.ownerId),
    index("listings_created_idx").on(t.createdAt),
    // The two partial rental indexes live in the SQL migration.
  ],
);

// ---------------------------------------------------------------------------
// Contact messages
// ---------------------------------------------------------------------------

export const contactMessages = pgTable(
  "contact_messages",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    topic: messageTopicEnum("topic").notNull().default("general"),
    name: text("name").notNull(),
    email: text("email"),
    phone: text("phone"),
    listingId: text("listing_id").references(() => listings.id, {
      onDelete: "set null",
    }),
    message: text("message").notNull(),
    handled: boolean("handled").notNull().default(false),
    /**
     * Who the lead was FOR when it arrived (002).
     *
     * Denormalised on purpose: reading it through listings.ownerId would
     * silently re-route old leads if a listing changed hands.
     */
    agentId: uuid("agent_id").references(() => users.id, {
      onDelete: "set null",
    }),
    /** The agent's own read mark, separate from the admin's `handled`. */
    agentReadAt: timestamp("agent_read_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [index("contact_messages_created_idx").on(t.createdAt)],
);

// ---------------------------------------------------------------------------
// Inferred row types
// ---------------------------------------------------------------------------

export type UserRow = typeof users.$inferSelect;
export type NewUserRow = typeof users.$inferInsert;
export type SessionRow = typeof sessions.$inferSelect;
export type ListingDbRow = typeof listings.$inferSelect;
export type NewListingDbRow = typeof listings.$inferInsert;
export type ContactMessageRow = typeof contactMessages.$inferSelect;

// ---------------------------------------------------------------------------
// Agents and billing — mirrors db/migrations/002_agents_and_billing.sql
//
// The SQL is still the source of truth. Several guarantees in it cannot be
// expressed here at all, and they are the ones that matter most:
//   - one live subscription per user (partial unique index)
//   - a verified profile must name who verified it and when
//   - a succeeded payment must carry paid_at
//   - provider_ref unique per provider, which is what makes a retried
//     mobile-money callback safe to apply twice
// Read the SQL before changing anything here.
// ---------------------------------------------------------------------------

export const agentKindEnum = pgEnum("agent_kind", AGENT_KINDS);
export const verificationStatusEnum = pgEnum(
  "verification_status",
  VERIFICATION_STATUSES,
);
export const planIntervalEnum = pgEnum("plan_interval", PLAN_INTERVALS);
export const subscriptionStatusEnum = pgEnum(
  "subscription_status",
  SUBSCRIPTION_STATUSES,
);
export const paymentStatusEnum = pgEnum("payment_status", PAYMENT_STATUSES);
export const purchaseKindEnum = pgEnum("purchase_kind", PURCHASE_KINDS);

export const agentProfiles = pgTable(
  "agent_profiles",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .unique()
      .references(() => users.id, { onDelete: "cascade" }),
    kind: agentKindEnum("kind").notNull().default("individual"),
    displayName: text("display_name").notNull(),
    /** Published contact, as distinct from users.phone, the login contact. */
    publicPhone: text("public_phone"),
    publicEmail: text("public_email"),
    whatsapp: text("whatsapp"),
    bio: text("bio"),
    logoUrl: text("logo_url"),
    serviceAreas: text("service_areas").array().notNull().default([]),
    licenceNumber: text("licence_number"),
    verification: verificationStatusEnum("verification")
      .notNull()
      .default("unverified"),
    verifiedAt: timestamp("verified_at", { withTimezone: true }),
    verifiedBy: uuid("verified_by").references(() => users.id, {
      onDelete: "set null",
    }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [index("agent_profiles_verification_idx").on(t.verification)],
);

export const plans = pgTable(
  "plans",
  {
    /** A slug, not a uuid: it shows up in URLs and survives a reseed. */
    id: text("id").primaryKey(),
    name: text("name").notNull(),
    description: text("description"),
    priceUgx: bigint("price_ugx", { mode: "number" }).notNull(),
    billing: planIntervalEnum("billing").notNull(),
    /** Null means unlimited; 0 would mean "none allowed". */
    listingQuota: integer("listing_quota"),
    photoQuota: integer("photo_quota"),
    trialDays: integer("trial_days").notNull().default(0),
    grantsVerifiedBadge: boolean("grants_verified_badge")
      .notNull()
      .default(false),
    grantsAgentProfile: boolean("grants_agent_profile").notNull().default(false),
    grantsLeadReports: boolean("grants_lead_reports").notNull().default(false),
    grantsPriorityPlacement: boolean("grants_priority_placement")
      .notNull()
      .default(false),
    active: boolean("active").notNull().default(true),
    sortOrder: integer("sort_order").notNull().default(0),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [index("plans_active_idx").on(t.active, t.sortOrder)],
);

export const subscriptions = pgTable("subscriptions", {
  id: uuid("id").primaryKey().defaultRandom(),
  userId: uuid("user_id")
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  /** Restrict in SQL: deleting a plan would erase what someone bought. */
  planId: text("plan_id")
    .notNull()
    .references(() => plans.id),
  status: subscriptionStatusEnum("status").notNull().default("trialing"),
  startsAt: timestamp("starts_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  endsAt: timestamp("ends_at", { withTimezone: true }).notNull(),
  trialEndsAt: timestamp("trial_ends_at", { withTimezone: true }),
  canceledAt: timestamp("canceled_at", { withTimezone: true }),
  provider: text("provider"),
  providerRef: text("provider_ref"),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});

export const payments = pgTable(
  "payments",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id").references(() => users.id, {
      onDelete: "set null",
    }),
    subscriptionId: uuid("subscription_id").references(() => subscriptions.id, {
      onDelete: "set null",
    }),
    purchase: purchaseKindEnum("purchase").notNull(),
    listingId: text("listing_id").references(() => listings.id, {
      onDelete: "set null",
    }),
    amountUgx: bigint("amount_ugx", { mode: "number" }).notNull(),
    currency: text("currency").notNull().default("UGX"),
    status: paymentStatusEnum("status").notNull().default("pending"),
    provider: text("provider").notNull(),
    /** Unique per provider in SQL — the idempotency key for callbacks. */
    providerRef: text("provider_ref"),
    method: text("method"),
    /** The raw callback, kept verbatim as evidence in a dispute. */
    providerPayload: jsonb("provider_payload"),
    failureReason: text("failure_reason"),
    paidAt: timestamp("paid_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [index("payments_user_idx").on(t.userId, t.createdAt)],
);

// Reviews of agents — mirrors db/migrations/003_agent_reviews.sql, which
// also holds the 1-to-5 check and the two partial indexes.
export const reviewStatusEnum = pgEnum("review_status", REVIEW_STATUSES);

export const agentReviews = pgTable(
  "agent_reviews",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    /** The seller name in lower case: see lib/data/agents.ts. */
    agentKey: text("agent_key").notNull(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    rating: smallint("rating").notNull(),
    body: text("body").notNull().default(""),
    status: reviewStatusEnum("status").notNull().default("pending"),
    reviewedAt: timestamp("reviewed_at", { withTimezone: true }),
    reviewedBy: uuid("reviewed_by").references(() => users.id, {
      onDelete: "set null",
    }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
  },
  (t) => [unique().on(t.agentKey, t.userId)],
);

// Views and taps per day — mirrors db/migrations/004_agent_app.sql.
export const listingStats = pgTable(
  "listing_stats",
  {
    listingId: text("listing_id")
      .notNull()
      .references(() => listings.id, { onDelete: "cascade" }),
    /** The date in Kampala, as "2027-01-31". */
    day: date("day").notNull(),
    views: integer("views").notNull().default(0),
    whatsapp: integer("whatsapp").notNull().default(0),
    calls: integer("calls").notNull().default(0),
  },
  (t) => [primaryKey({ columns: [t.listingId, t.day] })],
);

export type AgentProfileRow = typeof agentProfiles.$inferSelect;
export type NewAgentProfileRow = typeof agentProfiles.$inferInsert;
export type PlanRow = typeof plans.$inferSelect;
export type SubscriptionRow = typeof subscriptions.$inferSelect;
export type NewSubscriptionRow = typeof subscriptions.$inferInsert;
export type PaymentRow = typeof payments.$inferSelect;
export type NewPaymentRow = typeof payments.$inferInsert;
