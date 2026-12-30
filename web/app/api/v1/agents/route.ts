import { getAgents, TYPE_LABELS } from "@/lib/data/agents";
import { ok } from "../_lib/respond";

/*
  GET /api/v1/agents

  The same directory as the website's /agents page, for the app.

  Sent whole, without paging or filters: it is one short row per agent,
  and with all of it on the phone the app can search by name and filter
  by district without another request on a slow connection.

  An agent's own listings are at /api/v1/listings?seller=<name>.
*/
export async function GET() {
  const agents = await getAgents();

  return ok({
    agents: agents.map((a) => ({
      name: a.name,
      type: a.sellerType,
      typeLabel: TYPE_LABELS[a.sellerType],
      phone: a.phone,
      districts: a.districts,
      listingCount: a.count,
      minPriceUGX: a.minPrice,
      maxPriceUGX: a.maxPrice,
      logoUrl: a.logoUrl,
      verified: a.verified,
      rating: a.rating,
      reviewCount: a.reviewCount,
      photos: a.shown.map((s) => s.photo),
    })),
    total: agents.length,
  });
}
