import "server-only";
import { randomBytes } from "node:crypto";
import { and, count, desc, eq, gt, gte, inArray, isNull, or, sql } from "drizzle-orm";
import { canAgent, owns } from "@/lib/auth/agent";
import type { SessionUser } from "@/lib/auth/session";
import { entitlementsFor, photoLimit, withinListingQuota } from "@/lib/billing/entitlements";
import { db } from "@/lib/db";
import { agentProfiles, listings, listingStats, users } from "@/lib/db/schema";
import { normalizeUgPhone } from "@/lib/format";
import { DISTRICTS } from "@/lib/search";
import type { Bathroom, ListingType, SellerType, Tenure, UnitType } from "@/lib/types";
import { BATHROOM_LABELS, UNIT_LABELS, UNIT_TYPES } from "@/lib/uganda";

/*
  What an agent may do to their own listings, for the website's forms
  and the app's API alike.

  Three checks on every write, and all three are needed: is this an agent
  account, is this listing theirs, does their plan allow it. They fail
  with different words, because somebody told the wrong one gives up.

  Nothing here takes a status from the person asking. A new listing is
  always 'pending', so an agent cannot publish straight to the site.

  Callers refresh the public pages themselves after a change: a Server
  Action and a Route Handler do that with different functions.
*/

/** A free listing is up this long. The number on /pricing. */
const FREE_DAYS = 30;

const TENURES: Tenure[] = ["mailo", "freehold", "leasehold", "kibanja", "condominium"];
const SELLERS: SellerType[] = ["owner", "broker", "agency", "developer"];

export type Outcome<T = object> =
  | ({ ok: true } & T)
  | { ok: false; message: string; errors?: Record<string, string>; status?: 403 | 404 };

const NOT_AN_AGENT = {
  ok: false,
  status: 403,
  message: "You need an agent account to list a property.",
} as const;
const NOT_YOURS = { ok: false, status: 404, message: "That listing isn't yours." } as const;

type Tx = Parameters<Parameters<typeof db.transaction>[0]>[0];

/**
 * How many of the plan's listings are in use. Locks the account first, so
 * two submissions at the same moment cannot both see the last free place.
 */
async function usedPlaces(tx: Tx, userId: string): Promise<number> {
  await tx.select({ id: users.id }).from(users).where(eq(users.id, userId)).for("update");
  const [{ used }] = await tx
    .select({ used: count() })
    .from(listings)
    .where(
      and(
        eq(listings.ownerId, userId),
        inArray(listings.status, ["pending", "approved"]),
        // One that has run out is off the site and holds no place.
        or(isNull(listings.expiresAt), gt(listings.expiresAt, new Date())),
      ),
    );
  return used;
}

function full(quota: number | null) {
  const n = quota ?? 0;
  return {
    ok: false,
    status: 403,
    message: `Your plan allows ${n} live ${n === 1 ? "listing" : "listings"}. Take one down, or choose a bigger plan.`,
  } as const;
}

/** Only a listing with no plan behind it runs out. */
const freeUntil = (planId: string | null) =>
  planId === null ? new Date(Date.now() + FREE_DAYS * 864e5) : null;

// ---------------------------------------------------------------------------
// Adding one
// ---------------------------------------------------------------------------

/** Everything arrives as text or a number from a form or from JSON. */
export type ListingInput = Record<string, unknown>;

const text = (v: unknown) => (typeof v === "string" ? v.trim() : typeof v === "number" ? String(v) : "");
const amount = (v: unknown) => Number(text(v).replace(/[^0-9.]/g, "")) || 0;
/** Null when nothing sensible was sent. */
const pick = <T extends string>(v: unknown, from: readonly T[]) =>
  from.includes(text(v) as T) ? (text(v) as T) : null;

/** "2 bedrooms in Ntinda", when they did not write one. */
function titleFor(type: ListingType, unit: UnitType | null, beds: number | null, area: string) {
  const what =
    type === "land"
      ? "Land"
      : type === "rent"
        ? unit
          ? UNIT_LABELS[unit]
          : "Place to rent"
        : beds
          ? `${beds} bedroom house`
          : "House";
  return `${what} in ${area}`;
}

export async function addListing(
  user: SessionUser,
  input: ListingInput,
): Promise<Outcome<{ id: string }>> {
  if (!canAgent(user.role, "listings.own.manage")) return NOT_AN_AGENT;

  const type = pick<ListingType>(input.type, ["rent", "buy", "land"]);
  const district = text(input.district);
  const area = text(input.area);
  const price = Math.round(amount(input.priceUGX));
  const size = amount(input.sizeDecimals);
  const tenure = pick(input.tenure, TENURES);
  const isRent = type === "rent";
  const unitType = isRent ? pick<UnitType>(input.unitType, UNIT_TYPES) : null;
  const beds = Math.round(amount(input.bedrooms));
  const bedrooms = type === "buy" && beds > 0 ? beds : null;
  const description = text(input.description);

  const errors: Record<string, string> = {};
  if (!type) errors.type = "Pick what this is.";
  if (!DISTRICTS.includes(district)) errors.district = "Pick a district.";
  if (area.length < 2 || area.length > 80) errors.area = "Which area is it in?";
  if (price < 1000) errors.priceUGX = "Enter the price in shillings.";
  if (price > 1e12) errors.priceUGX = "Check the price.";
  // Never asked of a rental, and never guessed: see migration 004.
  if (!isRent && size <= 0) errors.sizeDecimals = "Enter the plot size in decimals.";
  if (size > 1e6) errors.sizeDecimals = "Check the plot size.";
  if (!isRent && !tenure) errors.tenure = "Pick the land tenure.";
  if (bedrooms !== null && bedrooms > 50) errors.bedrooms = "Check the bedrooms.";
  const title = text(input.title) || (type ? titleFor(type, unitType, bedrooms, area) : "");
  if (title.length < 6) errors.title = "Give it a title of at least 6 characters.";
  if (title.length > 140) errors.title = "That title is too long.";
  if (description.length > 4000) errors.description = "That is too long.";

  /*
    The number people will WhatsApp and call. It comes from the account,
    so a listing cannot advertise somebody else's. An account without one
    gives it once, here, and it is kept.
  */
  const [profile] = await db
    .select()
    .from(agentProfiles)
    .where(eq(agentProfiles.userId, user.id))
    .limit(1);
  const onFile = profile?.whatsapp ?? profile?.publicPhone ?? null;
  const phone = onFile ? normalizeUgPhone(onFile) : normalizeUgPhone(text(input.phone));
  if (!phone) errors.phone = "Add the number people should call, e.g. 0772 123 456.";

  if (Object.keys(errors).length > 0) {
    return { ok: false, message: Object.values(errors)[0], errors };
  }

  const plan = await entitlementsFor(user.id);
  const id = `zb-${randomBytes(4).toString("hex")}`;

  const added = await db.transaction(async (tx) => {
    if (!withinListingQuota(plan, await usedPlaces(tx, user.id))) return false;
    if (!onFile && profile) {
      await tx
        .update(agentProfiles)
        .set({ publicPhone: phone })
        .where(eq(agentProfiles.id, profile.id));
    }
    await tx.insert(listings).values({
      id,
      type: type!,
      title,
      priceUgx: price,
      area,
      district,
      bedrooms,
      sizeDecimals: String(isRent ? size || 0 : size),
      tenure,
      description,
      unitType,
      bathroom: isRent
        ? pick<Bathroom>(input.bathroom, Object.keys(BATHROOM_LABELS) as Bathroom[])
        : null,
      status: "pending",
      submittedAt: new Date(),
      expiresAt: freeUntil(plan.planId),
      ownerId: user.id,
      sellerName: profile?.displayName ?? user.fullName,
      sellerPhone: phone,
      sellerType: pick(input.sellerType, SELLERS) ?? "agency",
      photos: [],
    });
    return true;
  });

  return added ? { ok: true, id } : full(plan.listingQuota);
}

// ---------------------------------------------------------------------------
// Changing one
// ---------------------------------------------------------------------------

async function ownListing(user: SessionUser, id: string) {
  if (!canAgent(user.role, "listings.own.manage")) return null;
  const [row] = await db.select().from(listings).where(eq(listings.id, id)).limit(1);
  return row && owns(user.id, row) ? row : null;
}

/** Takes it off the site. Archived, not deleted: enquiries point at it. */
export async function withdrawListing(user: SessionUser, id: string): Promise<Outcome> {
  const row = await ownListing(user, id);
  if (!row) return NOT_YOURS;
  await db.update(listings).set({ status: "archived" }).where(eq(listings.id, id));
  return { ok: true };
}

/** Puts a withdrawn, refused or finished listing back in the queue. */
export async function relistListing(user: SessionUser, id: string): Promise<Outcome> {
  const row = await ownListing(user, id);
  if (!row) return NOT_YOURS;
  const over = row.expiresAt !== null && row.expiresAt <= new Date();
  if (!over && (row.status === "pending" || row.status === "approved")) return { ok: true };

  const plan = await entitlementsFor(user.id);
  const done = await db.transaction(async (tx) => {
    if (!withinListingQuota(plan, await usedPlaces(tx, user.id))) return false;
    await tx
      .update(listings)
      .set({
        status: "pending",
        submittedAt: new Date(),
        rejectionReason: null,
        expiresAt: freeUntil(plan.planId),
      })
      .where(eq(listings.id, id));
    return true;
  });
  return done ? { ok: true } : full(plan.listingQuota);
}

/**
 * Changes the price, the words, or the photos' order.
 *
 * A new price, or a photo taken away, shows at once. New words go back to
 * be checked, or an approved listing could be turned into anything.
 */
export async function editListing(
  user: SessionUser,
  id: string,
  input: ListingInput,
): Promise<Outcome<{ checking: boolean; removedPhotos: string[] }>> {
  const row = await ownListing(user, id);
  if (!row) return NOT_YOURS;

  const set: Partial<typeof listings.$inferInsert> = {};
  let words = false;

  if (input.priceUGX !== undefined) {
    const price = Math.round(amount(input.priceUGX));
    if (price < 1000 || price > 1e12) {
      return { ok: false, message: "Enter the price in shillings." };
    }
    set.priceUgx = price;
  }
  if (input.title !== undefined) {
    const title = text(input.title);
    if (title.length < 6 || title.length > 140) {
      return { ok: false, message: "Use 6 to 140 letters for the title." };
    }
    if (title !== row.title) {
      set.title = title;
      words = true;
    }
  }
  if (input.description !== undefined) {
    const description = text(input.description);
    if (description.length > 4000) return { ok: false, message: "That is too long." };
    if (description !== row.description) {
      set.description = description;
      words = true;
    }
  }

  let removedPhotos: string[] = [];
  if (Array.isArray(input.photos)) {
    // An order for photos it already has. New ones only come in through
    // addPhoto, which is where the limit is.
    const keep = [...new Set(input.photos)].filter(
      (p): p is string => typeof p === "string" && row.photos.includes(p),
    );
    removedPhotos = row.photos.filter((p) => !keep.includes(p));
    set.photos = keep;
  }

  const checking = words && row.status === "approved";
  if (checking) {
    set.status = "pending";
    set.submittedAt = new Date();
  }
  if (Object.keys(set).length > 0) {
    await db.update(listings).set(set).where(eq(listings.id, id));
  }
  return { ok: true, checking, removedPhotos };
}

/** Whether one more photo fits. Asked before the upload is stored. */
export async function photoRoom(
  user: SessionUser,
  id: string,
): Promise<Outcome<{ limit: number }>> {
  const row = await ownListing(user, id);
  if (!row) return NOT_YOURS;
  const plan = await entitlementsFor(user.id);
  const limit = photoLimit(plan);
  if (row.photos.length >= limit) {
    const free = plan.planId === null || plan.trialing;
    return {
      ok: false,
      status: 403,
      message: `${free ? "Free listings have" : "Your plan allows"} up to ${limit} photos.${free ? " Choose a plan to add more." : ""}`,
    };
  }
  return { ok: true, limit };
}

/** Adds a stored photo. False when another upload took the last place. */
export async function addPhoto(id: string, url: string, limit: number): Promise<boolean> {
  const done = await db
    .update(listings)
    .set({
      photos: sql`array_append(${listings.photos}, ${url})`,
      // A new picture on a live listing is checked like new words are.
      status: sql`case when ${listings.status} = 'approved' then 'pending'::listing_status else ${listings.status} end`,
      submittedAt: new Date(),
    })
    .where(and(eq(listings.id, id), sql`cardinality(${listings.photos}) < ${limit}`))
    .returning({ id: listings.id });
  return done.length > 0;
}

// ---------------------------------------------------------------------------
// How it is doing
// ---------------------------------------------------------------------------

/** The date in Kampala, which is what "today" means here. */
export const kampalaDay = (at = new Date()) =>
  new Intl.DateTimeFormat("en-CA", { timeZone: "Africa/Kampala" }).format(at);

export const STAT_KINDS = ["view", "whatsapp", "call"] as const;
export type StatKind = (typeof STAT_KINDS)[number];

/** Counts one. Only for a listing the public can open, and never its owner's own look. */
export async function countStat(id: string, kind: StatKind, by: SessionUser | null) {
  const [row] = await db
    .select({ ownerId: listings.ownerId })
    .from(listings)
    .where(and(eq(listings.id, id), eq(listings.status, "approved")))
    .limit(1);
  if (!row || (by && owns(by.id, row))) return;

  const column = { view: "views", whatsapp: "whatsapp", call: "calls" }[kind] as
    | "views"
    | "whatsapp"
    | "calls";
  await db
    .insert(listingStats)
    .values({ listingId: id, day: kampalaDay(), [column]: 1 })
    .onConflictDoUpdate({
      target: [listingStats.listingId, listingStats.day],
      set: { [column]: sql`${listingStats[column]} + 1` },
    });
}

export interface ListingNumbers {
  views: number;
  whatsapp: number;
  calls: number;
  today: { views: number; whatsapp: number; calls: number };
  /** Views on each of the last seven days, oldest first. */
  week: number[];
}

const NO_NUMBERS = (): ListingNumbers => ({
  views: 0,
  whatsapp: 0,
  calls: 0,
  today: { views: 0, whatsapp: 0, calls: 0 },
  week: [0, 0, 0, 0, 0, 0, 0],
});

export async function numbersFor(ids: string[]): Promise<Map<string, ListingNumbers>> {
  const out = new Map(ids.map((id) => [id, NO_NUMBERS()]));
  if (ids.length === 0) return out;

  const days = Array.from({ length: 7 }, (_, i) => kampalaDay(new Date(Date.now() - (6 - i) * 864e5)));
  const [totals, recent] = await Promise.all([
    db
      .select({
        id: listingStats.listingId,
        views: sql<number>`sum(${listingStats.views})::int`,
        whatsapp: sql<number>`sum(${listingStats.whatsapp})::int`,
        calls: sql<number>`sum(${listingStats.calls})::int`,
      })
      .from(listingStats)
      .where(inArray(listingStats.listingId, ids))
      .groupBy(listingStats.listingId),
    db
      .select()
      .from(listingStats)
      .where(and(inArray(listingStats.listingId, ids), gte(listingStats.day, days[0]))),
  ]);
  for (const { id, ...sums } of totals) Object.assign(out.get(id)!, sums);
  for (const r of recent) {
    const n = out.get(r.listingId)!;
    const at = days.indexOf(r.day);
    if (at >= 0) n.week[at] = r.views;
    if (at === 6) n.today = { views: r.views, whatsapp: r.whatsapp, calls: r.calls };
  }
  return out;
}

export async function myListings(userId: string) {
  const rows = await db
    .select()
    .from(listings)
    .where(eq(listings.ownerId, userId))
    .orderBy(desc(listings.createdAt))
    .limit(200);
  const numbers = await numbersFor(rows.map((r) => r.id));
  return rows.map((row) => ({ row, numbers: numbers.get(row.id)! }));
}

/** What the badge says. A finished listing still has status 'approved'. */
export function stateOf(row: { status: string; expiresAt: Date | null }) {
  if (row.status === "approved" && row.expiresAt && row.expiresAt <= new Date()) return "ended";
  return { approved: "live", pending: "checking", rejected: "refused" }[row.status] ?? "down";
}
