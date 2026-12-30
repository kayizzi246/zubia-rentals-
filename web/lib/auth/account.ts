import "server-only";
import { and, eq, sql } from "drizzle-orm";
import { checkPasswordStrength, hashPassword, verifyPassword } from "@/lib/auth/password";
import { db } from "@/lib/db";
import type { UserRole } from "@/lib/db/enums";
import { agentProfiles, plans, subscriptions, users } from "@/lib/db/schema";
import { NO_EMAIL, normalizeUgPhone, shownEmail } from "@/lib/format";

/*
  Making an account and finding one, for the website's forms and the
  app's API alike.

  A phone number is enough. Many people listing a room in Uganda have
  WhatsApp and no email they use, and an email nobody reads is worth
  nothing to us either. The users table needs an address, so an account
  made with only a phone gets one that can never receive anything:
  ".invalid" is reserved for that. Never show it: see shownEmail in
  lib/format.ts.

  Phone numbers are not verified yet. Nothing here may treat one as
  proof of who somebody is.
*/

/** What a new agent is put on so they can list from day one. */
const TRIAL_PLAN_ID = "agent_pro_monthly";

type Tx = Parameters<Parameters<typeof db.transaction>[0]>[0];

/**
 * The profile and the trial an agent account needs. The trial starts here
 * because /pricing promises it, and because without one the first screen
 * would be a payment page. plans.trial_days decides how long it is.
 */
async function setUpAgent(
  tx: Tx,
  userId: string,
  p: { displayName: string; phone: string | null; email: string | null },
) {
  const made = await tx
    .insert(agentProfiles)
    .values({
      userId,
      displayName: p.displayName,
      publicPhone: p.phone,
      publicEmail: p.email,
      // The badge is a claim Zubia makes, never one an account makes
      // about itself.
      verification: "unverified",
    })
    .onConflictDoNothing()
    .returning({ id: agentProfiles.id });
  if (made.length === 0) return;

  const [plan] = await tx
    .select({ id: plans.id, trialDays: plans.trialDays })
    .from(plans)
    .where(and(eq(plans.id, TRIAL_PLAN_ID), eq(plans.active, true)))
    .limit(1);
  if (!plan || plan.trialDays <= 0) return;

  const endsAt = new Date(Date.now() + plan.trialDays * 864e5);
  await tx.insert(subscriptions).values({
    userId,
    planId: plan.id,
    // 'trialing', not 'active': nobody reading the subscriber list should
    // mistake a trial for revenue.
    status: "trialing",
    endsAt,
    trialEndsAt: endsAt,
  });
}

export interface NewAccount {
  fullName: string;
  email: string;
  phone: string;
  password: string;
  agent: boolean;
  /** What buyers see. Falls back to the person's own name. */
  agencyName?: string;
}

export type AccountResult =
  | { ok: true; userId: string }
  | { ok: false; message: string; errors: Record<string, string> };

const refuse = (message: string, errors: Record<string, string>): AccountResult => ({
  ok: false,
  message,
  errors,
});

const TAKEN_EMAIL = () =>
  refuse("That email already has an account. Sign in instead.", {
    email: "This email is already registered.",
  });
const TAKEN_PHONE = () =>
  refuse("That number already has an account. Sign in instead.", {
    phone: "This number is already registered.",
  });

/** Creates the account. `needs` is what the form in front of them asked for. */
export async function createAccount(
  input: NewAccount,
  needs: "email" | "phone",
): Promise<AccountResult> {
  const fullName = input.fullName.trim();
  const email = input.email.trim().toLowerCase();
  const phone = input.phone.trim() ? normalizeUgPhone(input.phone) : null;
  const displayName = input.agencyName?.trim() || fullName;

  const errors: Record<string, string> = {};
  if (!fullName) errors.fullName = "Enter your name.";
  if (fullName.length > 120) errors.fullName = "That name is too long.";
  if ((email || needs === "email") && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    errors.email = "Enter a valid email.";
  }
  if (email.endsWith(NO_EMAIL)) errors.email = "Enter a valid email.";
  if (!phone && (input.phone.trim() || needs === "phone")) {
    errors.phone = "Use a Ugandan number, e.g. 0772 123 456.";
  }
  const weak = checkPasswordStrength(input.password);
  if (weak) errors.password = weak;
  if (input.agent && displayName.length < 2) {
    errors.agencyName = "Enter the name buyers will see.";
  }
  if (displayName.length > 120) errors.agencyName = "That name is too long.";
  if (Object.keys(errors).length > 0) {
    return refuse("Please fix the highlighted fields.", errors);
  }

  const address = email || `${phone}${NO_EMAIL}`;
  const [sameEmail] = await db
    .select({ id: users.id })
    .from(users)
    .where(sql`lower(${users.email}) = ${address}`)
    .limit(1);
  if (sameEmail) return email ? TAKEN_EMAIL() : TAKEN_PHONE();

  // Only when the phone is how they will sign in: two accounts with one
  // number could not be told apart.
  if (!email && phone) {
    const [samePhone] = await db
      .select({ id: users.id })
      .from(users)
      .where(eq(users.phone, phone))
      .limit(1);
    if (samePhone) return TAKEN_PHONE();
  }

  const passwordHash = await hashPassword(input.password);
  try {
    // One transaction: an agent without a profile is a broken account.
    const userId = await db.transaction(async (tx) => {
      const [created] = await tx
        .insert(users)
        .values({
          email: address,
          fullName,
          phone,
          passwordHash,
          role: input.agent ? "agent" : "user",
        })
        .returning({ id: users.id });
      if (input.agent) {
        await setUpAgent(tx, created.id, { displayName, phone, email: email || null });
      }
      return created.id;
    });
    return { ok: true, userId };
  } catch (error) {
    // Two sign-ups at the same moment: the unique index catches what the
    // checks above raced past. Anything else is our fault, and says so.
    const cause = (error as { cause?: { code?: string } }).cause ?? error;
    if ((cause as { code?: string }).code === "23505") {
      return email ? TAKEN_EMAIL() : TAKEN_PHONE();
    }
    console.error("Could not create an account:", error);
    return refuse("Couldn't create the account. Try again.", {});
  }
}

/** Turns an ordinary account into one that can list property. */
export async function becomeAgent(userId: string): Promise<void> {
  await db.transaction(async (tx) => {
    const [u] = await tx
      .update(users)
      .set({ role: "agent" })
      // Only ever from 'user'. An admin must not lose their role here.
      .where(and(eq(users.id, userId), eq(users.role, "user")))
      .returning({ fullName: users.fullName, phone: users.phone, email: users.email });
    if (!u) return;
    await setUpAgent(tx, userId, {
      displayName: u.fullName ?? "Agent",
      phone: u.phone,
      email: shownEmail(u.email),
    });
  });
}

export interface Account {
  id: string;
  email: string;
  fullName: string | null;
  phone: string | null;
  role: UserRole;
}

/** The account behind an email or a phone number and a password, or null. */
export async function checkSignIn(login: string, password: string): Promise<Account | null> {
  const typed = login.trim();
  const phone = typed.includes("@") ? null : normalizeUgPhone(typed);

  const rows = await db
    .select({
      id: users.id,
      email: users.email,
      fullName: users.fullName,
      phone: users.phone,
      role: users.role,
      passwordHash: users.passwordHash,
    })
    .from(users)
    .where(phone ? eq(users.phone, phone) : sql`lower(${users.email}) = lower(${typed})`)
    .limit(5);

  // Older accounts may share a number. The one made with only that number
  // is meant; failing that, a shared number means nobody.
  const user =
    rows.length > 1
      ? rows.find((r) => r.email === `${phone}${NO_EMAIL}`)
      : rows[0];

  // Checked even when no account matched, so a wrong login and a wrong
  // password take the same time and cannot be told apart.
  const valid = await verifyPassword(password, user?.passwordHash ?? null);
  if (!user || !valid) return null;
  return {
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    phone: user.phone,
    role: user.role,
  };
}
