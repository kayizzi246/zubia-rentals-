import { createAccount } from "@/lib/auth/account";
import { createSession } from "@/lib/auth/session";
import { isDatabaseConfigured } from "@/lib/db";
import { clientIp, rateLimit } from "@/lib/rate-limit";
import { badRequest, ok, tooManyRequests, unavailable } from "../../_lib/respond";

/*
  POST /api/v1/auth/register
  { "name": "...", "phone": "0772 123 456", "password": "..." }

  Makes an account from the app and signs it in, with the same reply as
  /auth/login. It is an agent account: somebody only looking for a home
  needs none, so whoever makes one here is about to list.
*/

export async function POST(request: Request) {
  if (!isDatabaseConfigured()) return unavailable("Accounts are not switched on yet.");

  const body = (await request.json().catch(() => null)) as Record<string, unknown> | null;
  if (!body) return badRequest("Send a JSON body.");
  const str = (key: string) => (typeof body[key] === "string" ? (body[key] as string) : "");

  // Generous: phones on one network here often share an address.
  const limit = rateLimit(`register:ip:${clientIp(request)}`, 40, 60 * 60_000);
  if (!limit.allowed) {
    return tooManyRequests(limit.retryAfter, "Too many new accounts from here. Please try again later.");
  }

  const fullName = str("name").trim();
  const account = await createAccount(
    { fullName, email: "", phone: str("phone"), password: str("password"), agent: true },
    "phone",
  );
  if (!account.ok) return badRequest(Object.values(account.errors)[0] ?? account.message);

  const { token, expiresAt } = await createSession(account.userId, {
    userAgent: request.headers.get("user-agent"),
    ip: clientIp(request),
  });
  return ok(
    {
      token,
      expiresAt: expiresAt.toISOString(),
      user: { id: account.userId, email: null, fullName, role: "agent" },
    },
    { status: 201 },
  );
}
