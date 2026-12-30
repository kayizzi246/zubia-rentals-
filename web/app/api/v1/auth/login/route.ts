import { checkSignIn } from "@/lib/auth/account";
import { createSession } from "@/lib/auth/session";
import { isDatabaseConfigured } from "@/lib/db";
import { shownEmail } from "@/lib/format";
import { clientIp, rateLimit } from "@/lib/rate-limit";
import {
  badRequest,
  ok,
  tooManyRequests,
  unauthorized,
  unavailable,
} from "../../_lib/respond";

/*
  Two limits, because they stop different attacks:

    by IP    - one machine working through many accounts
    by email - many machines working on one account

  The per-IP limit is the looser of the two, because phones on one mobile
  network here often share an address: a tight one would lock out people
  who did nothing. Both windows are 15 minutes.
*/
const WINDOW_MS = 15 * 60_000;
const MAX_PER_IP = 60;
const MAX_PER_EMAIL = 20;

/*
  POST /api/v1/auth/login
  { "email": "...", "password": "..." }

  "email" also takes a phone number: see lib/auth/account.ts.

  Returns a bearer token for the Flutter app to keep and send back as
  `Authorization: Bearer <token>`. It is the same session row the website's
  cookie points at, so signing out works the same way for both and a stolen
  device can be revoked from one place.

  The app must store the token in secure storage (Keychain on iOS, Keystore
  on Android), not in plain shared preferences.
*/

export async function POST(request: Request) {
  if (!isDatabaseConfigured()) {
    return unavailable("Accounts are not switched on yet.");
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return badRequest("Send a JSON body.");
  }

  const { email, password } =
    (body as { email?: unknown; password?: unknown }) ?? {};
  if (typeof email !== "string" || typeof password !== "string") {
    return badRequest("Send an email and a password.");
  }
  if (!email.trim() || !password) {
    return badRequest("Send an email and a password.");
  }

  // Counted after validation, so a malformed body cannot burn the budget,
  // and before the password check, which is deliberately slow (scrypt).
  const ipLimit = rateLimit(`login:ip:${clientIp(request)}`, MAX_PER_IP, WINDOW_MS);
  if (!ipLimit.allowed) {
    return tooManyRequests(
      ipLimit.retryAfter,
      "Too many sign-in attempts. Please wait and try again.",
    );
  }

  const emailLimit = rateLimit(
    `login:email:${email.trim().toLowerCase()}`,
    MAX_PER_EMAIL,
    WINDOW_MS,
  );
  if (!emailLimit.allowed) {
    return tooManyRequests(
      emailLimit.retryAfter,
      "Too many sign-in attempts for this account. Please wait and try again.",
    );
  }

  const user = await checkSignIn(email, password);
  if (!user) {
    return unauthorized("Those details don't match an account.");
  }

  const { token, expiresAt } = await createSession(user.id, {
    userAgent: request.headers.get("user-agent"),
    ip: request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? null,
  });

  return ok({
    token,
    expiresAt: expiresAt.toISOString(),
    user: {
      id: user.id,
      email: shownEmail(user.email),
      phone: user.phone,
      fullName: user.fullName,
      role: user.role,
    },
  });
}
