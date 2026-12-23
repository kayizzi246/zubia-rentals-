"use server";

import { and, eq, sql } from "drizzle-orm";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import {
  checkPasswordStrength,
  hashPassword,
  verifyPassword,
} from "@/lib/auth/password";
import {
  createSession,
  setSessionCookie,
  signOutCurrent,
} from "@/lib/auth/session";
import { db, isDatabaseConfigured } from "@/lib/db";
import { agentProfiles, plans, subscriptions, users } from "@/lib/db/schema";

/** What a new agent is put on so they can list from day one. */
const TRIAL_PLAN_ID = "agent_pro_monthly";
import { normalizeUgPhone } from "@/lib/format";
import { isGoogleConfigured, isSmsConfigured } from "@/lib/auth/providers";

/*
  Accounts for the public site: saving listings and sending enquiries.

  Supabase Auth used to handle this, including emailing a confirmation link.
  There is no email provider on plain Postgres, so an account works straight
  away and the email is simply unverified. Add a provider later and gate
  whatever needs a verified address on it.
*/

export interface AuthResult {
  ok: boolean;
  message: string;
  errors?: Record<string, string>;
}

const NOT_CONNECTED: AuthResult = {
  ok: false,
  message: "Accounts aren't switched on yet (the database isn't connected).",
};

async function requestMeta() {
  const h = await headers();
  return {
    userAgent: h.get("user-agent"),
    ip: h.get("x-forwarded-for")?.split(",")[0]?.trim() ?? null,
  };
}

export async function signInUser(
  _prev: AuthResult | null,
  formData: FormData,
): Promise<AuthResult> {
  if (!isDatabaseConfigured()) return NOT_CONNECTED;

  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");
  if (!email || !password) {
    return { ok: false, message: "Enter your email and password." };
  }

  const rows = await db
    .select({ id: users.id, passwordHash: users.passwordHash })
    .from(users)
    .where(sql`lower(${users.email}) = lower(${email})`)
    .limit(1);

  const user = rows[0];
  // Verified even when no account matched, so a wrong email and a wrong
  // password take the same time and cannot be told apart.
  const ok = await verifyPassword(password, user?.passwordHash ?? null);
  if (!user || !ok) {
    return {
      ok: false,
      message: "That email and password don't match an account.",
    };
  }

  const { token, expiresAt } = await createSession(user.id, await requestMeta());
  await setSessionCookie(token, expiresAt);

  redirect("/account");
}

export async function signUpUser(
  _prev: AuthResult | null,
  formData: FormData,
): Promise<AuthResult> {
  if (!isDatabaseConfigured()) return NOT_CONNECTED;

  const fullName = String(formData.get("fullName") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim().toLowerCase();
  const phoneInput = String(formData.get("phone") ?? "").trim();
  const password = String(formData.get("password") ?? "");
  /*
    Which kind of account. Anything that is not exactly "agent" is a
    normal user — an allow-list, not a deny-list, so a stray value in
    the form can never mint an agent.
  */
  const wantsAgent = String(formData.get("accountType") ?? "") === "agent";
  const agencyName = String(formData.get("agencyName") ?? "").trim();

  const errors: Record<string, string> = {};
  if (!fullName) errors.fullName = "Enter your name.";
  if (fullName.length > 120) errors.fullName = "That name is too long.";
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) errors.email = "Enter a valid email.";
  const phone = phoneInput ? normalizeUgPhone(phoneInput) : null;
  if (phoneInput && !phone) errors.phone = "Use a Ugandan number, e.g. 0772 123 456.";
  const weak = checkPasswordStrength(password);
  if (weak) errors.password = weak;
  // An agent's display name is what buyers see on every listing, so it
  // is required of agents and meaningless for everyone else.
  const displayName = agencyName || fullName;
  if (wantsAgent && displayName.length < 2) {
    errors.agencyName = "Enter the name buyers will see.";
  }
  if (agencyName.length > 120) errors.agencyName = "That name is too long.";
  if (Object.keys(errors).length > 0) {
    return { ok: false, message: "Please fix the highlighted fields.", errors };
  }

  const existing = await db
    .select({ id: users.id })
    .from(users)
    .where(sql`lower(${users.email}) = ${email}`)
    .limit(1);
  if (existing.length > 0) {
    return {
      ok: false,
      message: "That email already has an account. Sign in instead.",
      errors: { email: "This email is already registered." },
    };
  }

  let userId: string;
  try {
    /*
      One transaction. An agent account without its profile row is a
      broken account: it has the role but nothing to show on a listing,
      and nothing in the UI would ever offer to create the missing half.
      Either both land or neither does.
    */
    userId = await db.transaction(async (tx) => {
      const [created] = await tx
        .insert(users)
        .values({
          email,
          fullName,
          phone,
          passwordHash: await hashPassword(password),
          role: wantsAgent ? "agent" : "user",
        })
        .returning({ id: users.id });

      if (wantsAgent) {
        /*
          Start the trial here, in the same transaction.

          Without it a new agent lands on My listings with a quota of
          zero and the message "choose a plan to start listing" — and
          the only way to choose one is a payment gateway that may not
          be configured yet. The account works, the form works, and
          nothing can be posted. That is the whole funnel blocked at
          the first step.

          /pricing has advertised "first 14 days free" all along and
          nothing implemented it. plans.trial_days is read rather than
          hardcoded, so changing the offer is a database update, not a
          deploy.
        */
        const [trialPlan] = await tx
          .select({ id: plans.id, trialDays: plans.trialDays })
          .from(plans)
          .where(and(eq(plans.id, TRIAL_PLAN_ID), eq(plans.active, true)))
          .limit(1);

        if (trialPlan && trialPlan.trialDays > 0) {
          const endsAt = new Date(
            Date.now() + trialPlan.trialDays * 24 * 60 * 60 * 1000,
          );
          await tx.insert(subscriptions).values({
            userId: created.id,
            planId: trialPlan.id,
            // 'trialing', not 'active': the UI can say so, and nobody
            // reading the subscriber list mistakes a trial for revenue.
            status: "trialing",
            endsAt,
            trialEndsAt: endsAt,
          });
        }

        await tx.insert(agentProfiles).values({
          userId: created.id,
          displayName,
          // Published contact defaults to what they signed up with;
          // they can change it without changing their login.
          publicPhone: phone,
          publicEmail: email,
          // Unverified until Zubia checks them. The badge is a claim
          // Zubia makes, never one an account makes about itself.
          verification: "unverified",
        });
      }

      return created.id;
    });
  } catch {
    // Two people signing up with the same email at the same moment: the
    // unique index catches what the check above raced past.
    return {
      ok: false,
      message: "That email already has an account. Sign in instead.",
      errors: { email: "This email is already registered." },
    };
  }

  const { token, expiresAt } = await createSession(userId, await requestMeta());
  await setSessionCookie(token, expiresAt);

  /*
    In a modal the caller stays put.

    A redirect here would close the dialog by navigating the page,
    which is the opposite of what a join-in-place flow is for — the
    person came from /pricing to start a plan, and landing them on a
    listings page instead loses the thing they were buying.

    The session cookie is already set either way, so the caller is
    signed in whichever branch runs.
  */
  if (String(formData.get("inModal") ?? "") === "1") {
    return { ok: true, message: wantsAgent ? "agent" : "user" };
  }

  redirect(wantsAgent ? "/account/listings" : "/account");
}

export async function signOutUser() {
  if (isDatabaseConfigured()) await signOutCurrent();
  redirect("/");
}

/*
  ───────────────────────────────────────────────────────────────
  Google and SMS sign-in

  These are the two methods the public site is moving to. Both are
  stubs, and deliberately so: neither has a provider behind it yet,
  and a sign-in form that looks like it sent you a code when nothing
  was sent is worse than one that says it cannot.

  Each returns the same "not set up" result until its provider is
  configured. Wiring one means filling in the body below — the form
  that calls it does not change.
  ───────────────────────────────────────────────────────────────
*/

const SMS_NOT_SET_UP: AuthResult = {
  ok: false,
  message: "Sign in by SMS isn't set up yet.",
};

/**
 * Step one: take a phone number and send a code to it.
 *
 * The number is normalised here rather than in the browser, because
 * the browser's copy is a convenience and this one is the record.
 *
 * TODO(auth): generate a 6-digit code, store a hash of it against the
 * number with a short expiry and an attempt counter, then hand it to
 * the gateway. Hash it: a codes table in plaintext is a list of live
 * credentials. Rate-limit per number and per IP, or this becomes a way
 * to spend someone else's SMS credit.
 */
export async function startPhoneSignIn(
  _prev: AuthResult | null,
  formData: FormData,
): Promise<AuthResult> {
  const input = String(formData.get("phone") ?? "").trim();
  const phone = normalizeUgPhone(input);
  if (!phone) {
    return {
      ok: false,
      message: "Use a Ugandan number, e.g. 0772 123 456.",
      errors: { phone: "Use a Ugandan number, e.g. 0772 123 456." },
    };
  }
  if (!isSmsConfigured()) return SMS_NOT_SET_UP;
  if (!isDatabaseConfigured()) return NOT_CONNECTED;

  return SMS_NOT_SET_UP;
}

/**
 * Step two: check the code and start a session.
 *
 * TODO(auth): compare against the stored hash, within the expiry and
 * the attempt limit; delete the code once it is used so it cannot be
 * replayed. Then find or create the user by phone and call
 * createSession/setSessionCookie, exactly as signInUser does.
 */
export async function verifyPhoneCode(
  _prev: AuthResult | null,
  formData: FormData,
): Promise<AuthResult> {
  const code = String(formData.get("code") ?? "").replace(/\D/g, "");
  if (code.length !== 6) {
    return {
      ok: false,
      message: "Enter the 6-digit code.",
      errors: { code: "Enter the 6-digit code." },
    };
  }
  if (!isSmsConfigured()) return SMS_NOT_SET_UP;
  if (!isDatabaseConfigured()) return NOT_CONNECTED;

  return SMS_NOT_SET_UP;
}

/**
 * Where "Continue with Google" sends you.
 *
 * TODO(auth): add the OAuth start and callback routes, then return the
 * start route here. Auth.js covers both with a provider block; by hand
 * it is an authorise redirect, a code exchange and a state check — the
 * state check is not optional, it is what stops a login CSRF.
 */
export async function googleSignInHref(): Promise<string | null> {
  return isGoogleConfigured() ? "/api/auth/google" : null;
}
