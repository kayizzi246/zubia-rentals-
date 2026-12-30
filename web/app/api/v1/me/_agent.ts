import { revalidateTag } from "next/cache";
import type { NextResponse } from "next/server";
import { canAgent } from "@/lib/auth/agent";
import { getApiUser, type SessionUser } from "@/lib/auth/session";
import { LISTINGS_TAG } from "@/lib/data/listings";
import type { Outcome } from "@/lib/data/my-listings";
import { isDatabaseConfigured } from "@/lib/db";
import { badRequest, err, forbidden, unauthorized, unavailable } from "../_lib/respond";

/** The signed-in agent, or the reply that says why not. */
export async function agentFrom(
  request: Request,
): Promise<{ user: SessionUser; no?: undefined } | { user?: undefined; no: NextResponse }> {
  if (!isDatabaseConfigured()) return { no: unavailable("Listing is not switched on yet.") };
  const user = await getApiUser(request);
  if (!user) return { no: unauthorized("Sign in to manage your listings.") };
  if (!canAgent(user.role, "listings.own.manage")) {
    return { no: forbidden("This account can't list property.") };
  }
  return { user };
}

export const jsonBody = async (request: Request) =>
  ((await request.json().catch(() => null)) ?? {}) as Record<string, unknown>;

export function refusal(o: Extract<Outcome, { ok: false }>) {
  return o.status ? err(o.message, o.status, "refused") : badRequest(o.message);
}

/** The public pages, at once: a listing taken down must not linger. */
export const refreshListings = () => revalidateTag(LISTINGS_TAG, { expire: 0 });
