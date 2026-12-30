import { getApiUser } from "@/lib/auth/session";
import { getRating, getReviews, submitReview } from "@/lib/data/reviews";
import { isDatabaseConfigured } from "@/lib/db";
import { badRequest, forbidden, ok, tooManyRequests, unauthorized, unavailable } from "../../_lib/respond";

/*
  GET  /api/v1/agents/reviews?agent=<name>
  POST /api/v1/agents/reviews   { "agent": "...", "rating": 5, "body": "..." }

  Reading is open. Writing needs a session, one review per person per
  agent, and shows only after an admin approves it. `open` is false while
  there is no database, so the app can hide a button that cannot work.
*/

export async function GET(request: Request) {
  const agent = new URL(request.url).searchParams.get("agent")?.trim().toLowerCase();
  if (!agent) return badRequest("Say which agent.");

  const [score, reviews] = await Promise.all([getRating(agent), getReviews(agent)]);
  return ok({ ...score, reviews, open: isDatabaseConfigured() });
}

export async function POST(request: Request) {
  if (!isDatabaseConfigured()) return unavailable("Reviews are not switched on yet.");

  const user = await getApiUser(request);
  if (!user) return unauthorized("Sign in to leave a review.");

  let input: Record<string, unknown>;
  try {
    input = ((await request.json()) ?? {}) as Record<string, unknown>;
  } catch {
    return badRequest("Send a JSON body.");
  }

  const result = await submitReview(user, {
    agent: typeof input.agent === "string" ? input.agent : "",
    rating: typeof input.rating === "number" ? input.rating : 0,
    body: typeof input.body === "string" ? input.body : "",
  });
  if (result.ok) return ok({ message: result.message }, { status: 201 });
  if (result.reason === "limit") return tooManyRequests(result.retryAfter ?? 60, result.message);
  return result.reason === "own" ? forbidden(result.message) : badRequest(result.message);
}
