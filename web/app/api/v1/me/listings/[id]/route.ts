import { editListing, relistListing, withdrawListing } from "@/lib/data/my-listings";
import { deletePhotos } from "@/lib/storage/r2";
import { ok } from "../../../_lib/respond";
import { agentFrom, jsonBody, refreshListings, refusal } from "../../_agent";

/*
  POST /api/v1/me/listings/:id
    { "action": "withdraw" }            take it off the site
    { "action": "relist" }              put it back
    { "priceUGX", "title", "description", "photos" }   any of them

  "photos" is the ones to keep, in order, the cover first.
*/
export async function POST(request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { user, no } = await agentFrom(request);
  if (no) return no;
  const { id } = await params;
  const body = await jsonBody(request);

  let checking = false;
  if (body.action === "withdraw" || body.action === "relist") {
    const done = await (body.action === "withdraw" ? withdrawListing : relistListing)(user, id);
    if (!done.ok) return refusal(done);
    checking = body.action === "relist";
  } else {
    const done = await editListing(user, id, body);
    if (!done.ok) return refusal(done);
    checking = done.checking;
    await deletePhotos(done.removedPhotos);
  }
  refreshListings();
  return ok({ checking });
}
