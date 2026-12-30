import { randomUUID } from "node:crypto";
import { addPhoto, photoRoom } from "@/lib/data/my-listings";
import { tidyPhoto } from "@/lib/images/enhance";
import { rateLimit } from "@/lib/rate-limit";
import { deletePhotos, isStorageConfigured, putPhoto } from "@/lib/storage/r2";
import { badRequest, ok, tooManyRequests, unavailable } from "../../../../_lib/respond";
import { agentFrom, refreshListings, refusal } from "../../../_agent";

/*
  POST /api/v1/me/listings/:id/photos     multipart, one file named "photo"

  One at a time, so each shows its own progress and a dropped connection
  loses one photo and not all of them. The app shrinks them first: Vercel
  refuses a request over 4.5 MB.
*/

const MAX_BYTES = 10 * 1024 * 1024;

export async function POST(request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { user, no } = await agentFrom(request);
  if (no) return no;
  if (!isStorageConfigured()) return unavailable("Photos are not switched on yet.");

  const { id } = await params;
  const room = await photoRoom(user, id);
  if (!room.ok) return refusal(room);

  const limit = rateLimit(`photos:${user.id}`, 100, 60 * 60_000);
  if (!limit.allowed) return tooManyRequests(limit.retryAfter, "That is a lot of photos. Try again in an hour.");

  const file = (await request.formData().catch(() => null))?.get("photo");
  if (!(file instanceof File)) return badRequest("No photo was sent.");
  if (file.size > MAX_BYTES) return badRequest("That photo is over 10 MB.");

  let data: Buffer;
  try {
    // Reads it as a picture, whatever the phone said it was, and takes
    // out the place and time phones hide inside.
    ({ data } = await tidyPhoto(Buffer.from(await file.arrayBuffer())));
  } catch {
    return badRequest("That file doesn't look like a photo.");
  }

  let url: string;
  try {
    url = await putPhoto(`listings/${new Date().toISOString().slice(0, 7)}/${randomUUID()}.webp`, data, "image/webp");
  } catch (error) {
    console.error("Photo upload failed:", error);
    return unavailable("Couldn't save the photo. Try again.");
  }
  if (!(await addPhoto(id, url, room.limit))) {
    await deletePhotos([url]);
    return badRequest(`Up to ${room.limit} photos.`);
  }
  refreshListings();
  return ok({ url }, { status: 201 });
}
