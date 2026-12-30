import { getApiUser } from "@/lib/auth/session";
import { countStat, STAT_KINDS, type StatKind } from "@/lib/data/my-listings";
import { isDatabaseConfigured } from "@/lib/db";
import { clientIp, rateLimit } from "@/lib/rate-limit";
import { badRequest, ok } from "../../../_lib/respond";

/*
  POST /api/v1/listings/:id/seen   { "kind": "view" | "whatsapp" | "call", "device"? }

  Counts for the agent. Once an hour per phone for each kind, so opening
  a page again and again does not make a listing look popular. The app
  sends an id it made up; a browser is told apart by its address and
  name. Many phones here share one address, so an address alone would
  count a whole network as one person. It still has a ceiling, because
  anybody can make up ids.
  Always answers ok: whoever is looking has no use for a failure here.
*/
export async function POST(request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const body = (await request.json().catch(() => null)) as { kind?: StatKind; device?: unknown } | null;
  const kind = body?.kind;
  if (!kind || !STAT_KINDS.includes(kind)) return badRequest("Unknown kind.");
  if (!isDatabaseConfigured()) return ok({ counted: false });

  const ip = clientIp(request);
  const who =
    typeof body?.device === "string" && /^[0-9a-f]{16}$/.test(body.device)
      ? body.device
      : `${ip} ${request.headers.get("user-agent")?.slice(0, 200)}`;
  const HOUR = 60 * 60_000;
  if (
    !rateLimit(`seen:${who}:${id}:${kind}`, 1, HOUR).allowed ||
    !rateLimit(`seen-ip:${ip}:${id}:${kind}`, 30, HOUR).allowed
  ) {
    return ok({ counted: false });
  }
  try {
    await countStat(id, kind, await getApiUser(request));
  } catch (error) {
    console.error("Could not count a view:", error);
  }
  return ok({ counted: true });
}
