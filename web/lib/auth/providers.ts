/*
  Which sign-in methods have a provider behind them.

  This is a plain module, not a "use server" one, on purpose: a file
  marked "use server" may only export async functions, so these
  synchronous checks cannot live beside the actions that use them.

  Both read env at call time rather than at import, so adding
  credentials and restarting is enough — no code change, and the
  sign-in page lights the method up on its own.
*/

/** Google OAuth: needs a client id and secret from Google Cloud. */
export function isGoogleConfigured(): boolean {
  return Boolean(process.env.GOOGLE_CLIENT_ID && process.env.GOOGLE_CLIENT_SECRET);
}

/**
 * An SMS gateway for the one-time codes.
 *
 * Africa's Talking is the usual choice for Uganda: local sender IDs,
 * billed in UGX. Twilio works but routes internationally, which costs
 * more per message and is likelier to be filtered by local networks.
 */
export function isSmsConfigured(): boolean {
  return Boolean(process.env.SMS_API_KEY && process.env.SMS_SENDER_ID);
}
