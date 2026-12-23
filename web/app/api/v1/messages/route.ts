import { and, desc, eq, isNull, lt, or, sql } from "drizzle-orm";
import { db, isDatabaseConfigured } from "@/lib/db";
import { MESSAGE_TOPICS, type MessageTopic } from "@/lib/db/enums";
import { contactMessages, listings } from "@/lib/db/schema";
import { getApiUser } from "@/lib/auth/session";
import { canAgent } from "@/lib/auth/agent";
import { clientIp, rateLimit } from "@/lib/rate-limit";
import {
  badRequest,
  forbidden,
  intParam,
  ok,
  tooManyRequests,
  unauthorized,
  unavailable,
} from "../_lib/respond";

/*
  POST /api/v1/messages
  { "topic": "general", "name": "...", "phone": "...", "email": "...",
    "listingId": "zb-031", "message": "..." }

  An enquiry or a report from the app. The same table the website's contact
  form writes to, so the admin inbox is one list however it arrived.

  Deliberately open to signed-out people: most renters will tap "ask about
  this room" long before they make an account, and making them sign up
  first would simply lose the enquiry.
*/

const MAX_MESSAGE = 4000;

/*
  Enquiries are open to signed-out people on purpose, which is exactly
  what makes the endpoint worth spamming. Six an hour per IP is far more
  than a real person sends and little use to a flooder. Several renters
  behind one office or campus NAT share a bucket; that is the cost of
  having no account to count against, and six still covers a genuine
  afternoon of enquiries.
*/
const MESSAGE_WINDOW_MS = 60 * 60_000;
const MAX_MESSAGES_PER_IP = 6;

export async function POST(request: Request) {
  if (!isDatabaseConfigured()) {
    return unavailable("Messages are not connected yet.");
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return badRequest("Send a JSON body.");
  }

  const input = (body ?? {}) as Record<string, unknown>;
  const str = (key: string) =>
    typeof input[key] === "string" ? (input[key] as string).trim() : "";

  const topicRaw = str("topic") || "general";
  const topic = (MESSAGE_TOPICS as readonly string[]).includes(topicRaw)
    ? (topicRaw as MessageTopic)
    : "general";

  const name = str("name");
  const email = str("email");
  const phone = str("phone");
  const listingId = str("listingId") || null;
  const message = str("message");

  // The same rules as the website's form, so neither route can be used to
  // write a row the other would have rejected.
  if (!name) return badRequest("Enter your name.");
  if (name.length > 120) return badRequest("That name is too long.");
  if (!email && !phone) {
    return badRequest("Give a phone number or an email so we can reply.");
  }
  if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return badRequest("Check that email address.");
  }
  if (message.length < 5) return badRequest("Tell us a little more.");
  if (message.length > MAX_MESSAGE) {
    return badRequest(`Please keep it under ${MAX_MESSAGE} characters.`);
  }

  // After validation, so a rejected request does not spend the budget.
  const limit = rateLimit(
    `messages:ip:${clientIp(request)}`,
    MAX_MESSAGES_PER_IP,
    MESSAGE_WINDOW_MS,
  );
  if (!limit.allowed) {
    return tooManyRequests(
      limit.retryAfter,
      "You have sent several messages already. Please wait a little before sending another.",
    );
  }

  /*
    Who this lead is FOR.

    The website's contact form has always stamped this; this route - the
    one the phone app posts to - did not, so every enquiry sent from the
    app was written with agent_id null and belonged to nobody. The
    column was there, the index was there, and the agent's inbox below
    would have been empty for ever.

    Looked up now and stored on the row rather than read through
    listings.ownerId when the lead is displayed, so a listing changing
    hands does not re-route enquiries somebody else already worked.
    Null when there is no listing, or the listing is Zubia's own: those
    stay admin-only, which is what they were before.
  */
  let agentId: string | null = null;
  if (listingId) {
    const [owner] = await db
      .select({ ownerId: listings.ownerId })
      .from(listings)
      .where(eq(listings.id, listingId))
      .limit(1);
    agentId = owner?.ownerId ?? null;
  }

  const row = {
    topic,
    name,
    email: email || null,
    phone: phone || null,
    listingId,
    agentId,
    message,
  };

  try {
    await db.insert(contactMessages).values(row);
  } catch (error) {
    // 23503: the listing was deleted between the app loading it and sending.
    // The enquiry still matters, so keep it with the id in the text.
    const code =
      error && typeof error === "object" && "code" in error
        ? String((error as { code?: unknown }).code)
        : "";

    if (code === "23503" && listingId) {
      try {
        await db.insert(contactMessages).values({
          ...row,
          listingId: null,
          // agentId is kept: the listing row has gone, but the lead is
          // still that agent's and still has to reach their inbox.
          message: `[Listing ${listingId}] ${message}`,
        });
        return ok({ sent: true }, { status: 201 });
      } catch (retryError) {
        console.error("API message insert failed on retry:", retryError);
      }
    } else {
      console.error("API message insert failed:", error);
    }

    return badRequest("Sorry, we couldn't send that. Please try again.");
  }

  return ok({ sent: true }, { status: 201 });
}

/*
  GET /api/v1/messages        the signed-in agent's own leads
  GET /api/v1/messages?unread=1&limit=20&before=<iso>

  The other half of the enquiry. Until now a lead could be sent and
  stored and reached the admin dashboard, and the agent it belonged to
  had no way to read it from anywhere - which is the whole of what
  Agent Pro sells at UGX 120,000 a month.

  Scoped by agent_id on the row, never by joining through
  listings.ownerId. The two can differ: a listing that changed hands
  keeps its old leads with the agent who actually worked them, and
  reading through the listing would hand them to whoever holds it now.

  Admins do not get everyone's leads here. The admin dashboard already
  has that view, with its own permission check, and widening this
  endpoint to "all messages when you are staff" is exactly the kind of
  quiet escalation that is impossible to audit later.
*/
export async function GET(request: Request) {
  if (!isDatabaseConfigured()) {
    return unavailable("Messages are not connected yet.");
  }

  const user = await getApiUser(request);
  if (!user) return unauthorized("Sign in to see your enquiries.");
  if (!canAgent(user.role, "leads.own.view")) {
    return forbidden("Only agent accounts have an inbox.");
  }

  const params = new URL(request.url).searchParams;
  const limit = intParam(params, "limit", 20, 50);
  const unreadOnly = params.get("unread") === "1";

  /*
    Keyset pagination on created_at, not offset.

    An inbox gains rows at the top while somebody is reading it, and
    with offset that shifts everything down a page - the reader sees
    the same lead twice and misses another. A cursor is anchored to a
    row, so new arrivals cannot disturb the page below.
  */
  const beforeRaw = params.get("before");
  const before = beforeRaw ? new Date(beforeRaw) : null;
  const validBefore = before && !Number.isNaN(before.getTime()) ? before : null;

  const where = and(
    eq(contactMessages.agentId, user.id),
    unreadOnly ? isNull(contactMessages.agentReadAt) : undefined,
    validBefore ? lt(contactMessages.createdAt, validBefore) : undefined,
  );

  const rows = await db
    .select({
      id: contactMessages.id,
      name: contactMessages.name,
      email: contactMessages.email,
      phone: contactMessages.phone,
      message: contactMessages.message,
      listingId: contactMessages.listingId,
      listingTitle: listings.title,
      readAt: contactMessages.agentReadAt,
      createdAt: contactMessages.createdAt,
    })
    .from(contactMessages)
    .leftJoin(listings, eq(listings.id, contactMessages.listingId))
    .where(where)
    // One more than asked for, purely to answer hasMore without a
    // second count query over the same index.
    .limit(limit + 1)
    .orderBy(desc(contactMessages.createdAt));

  const page = rows.slice(0, limit);

  // The badge on the tab. Counted over the whole inbox, not the page,
  // or it would stop climbing at 20 and quietly under-report.
  const [counts] = await db
    .select({ unread: sql<number>`count(*)::int` })
    .from(contactMessages)
    .where(
      and(
        eq(contactMessages.agentId, user.id),
        isNull(contactMessages.agentReadAt),
      ),
    );

  return ok({
    messages: page.map((m) => ({
      id: m.id,
      name: m.name,
      email: m.email,
      phone: m.phone,
      message: m.message,
      listingId: m.listingId,
      /*
        The listing's title, or null when it has been deleted.

        Sent rather than left to the client to fetch: an inbox of
        twenty leads would otherwise be twenty extra requests on a
        metered connection, and nineteen of them for listings the
        agent already knows by name.
      */
      listingTitle: m.listingTitle ?? null,
      read: m.readAt !== null,
      createdAt: m.createdAt.toISOString(),
    })),
    unreadCount: counts?.unread ?? 0,
    hasMore: rows.length > limit,
  });
}

/*
  POST /api/v1/messages/read   { "ids": ["...", "..."] }  — or all of them

  Marking read is a write, so it is a POST rather than a GET with a side
  effect. It is also idempotent: re-sending the same ids changes
  nothing, which matters because a phone on a bad connection retries.

  The agent_id condition is in the UPDATE itself, not checked first and
  trusted after. A check-then-write would let somebody who guessed a
  message id mark another agent's lead as read.
*/
export async function PATCH(request: Request) {
  if (!isDatabaseConfigured()) {
    return unavailable("Messages are not connected yet.");
  }

  const user = await getApiUser(request);
  if (!user) return unauthorized("Sign in to see your enquiries.");
  if (!canAgent(user.role, "leads.own.view")) {
    return forbidden("Only agent accounts have an inbox.");
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return badRequest("Send a JSON body.");
  }

  const input = (body ?? {}) as Record<string, unknown>;
  const rawIds = Array.isArray(input.ids) ? input.ids : null;

  // A UUID shape guard before the query. Postgres raises a type error
  // on a non-uuid compared to a uuid column, which would turn a typo
  // into a 500 rather than "nothing matched".
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  const ids = rawIds
    ?.filter((v): v is string => typeof v === "string" && uuid.test(v))
    .slice(0, 200);

  if (rawIds && (!ids || ids.length === 0)) {
    return badRequest("Send message ids to mark read.");
  }

  const updated = await db
    .update(contactMessages)
    .set({ agentReadAt: new Date() })
    .where(
      and(
        eq(contactMessages.agentId, user.id),
        isNull(contactMessages.agentReadAt),
        ids
          ? or(...ids.map((id) => eq(contactMessages.id, id)))
          : undefined,
      ),
    )
    .returning({ id: contactMessages.id });

  return ok({ markedRead: updated.length });
}
