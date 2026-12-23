import "server-only";

/*
  Pesapal API 3.0 client.

  TWO THINGS ABOUT THIS API THAT SHAPE EVERYTHING BELOW

  1. Failure usually arrives as HTTP 200.
     Pesapal answers almost every error with a 200 whose body carries
     `status: "500"` and an `error` object. `res.ok` therefore tells you
     almost nothing, and code that checks it reports a declined card as
     a successful payment. Every call here reads the body.

  2. The notification tells you nothing about the payment.
     The IPN carries three values -- OrderTrackingId,
     OrderMerchantReference, OrderNotificationType -- and neither an
     amount nor a status. The result only exists at
     GetTransactionStatus, which is why that call is the only place in
     this codebase allowed to decide that money arrived.

  Test mode is the default. Sandbox and live use different credentials
  entirely, so a live key in a sandbox deployment fails at the first
  call rather than quietly charging somebody.
*/

const SANDBOX_BASE = "https://cybqa.pesapal.com/pesapalv3";
const LIVE_BASE = "https://pay.pesapal.com/v3";

/** Live only when explicitly asked for. Anything else is the sandbox. */
export function isLiveMode(): boolean {
  return process.env.PESAPAL_ENV === "live";
}

export function pesapalBase(): string {
  return isLiveMode() ? LIVE_BASE : SANDBOX_BASE;
}

export function isPesapalConfigured(): boolean {
  return Boolean(
    process.env.PESAPAL_CONSUMER_KEY && process.env.PESAPAL_CONSUMER_SECRET,
  );
}

export class PesapalError extends Error {
  constructor(
    message: string,
    readonly code?: string,
  ) {
    super(message);
    this.name = "PesapalError";
  }
}

interface Envelope {
  status?: string | number;
  error?: { error_type?: string; code?: string; message?: string } | null;
  message?: string;
}

/**
 * Read a Pesapal response and throw unless it actually succeeded.
 *
 * `status` comes back as the string "200" from most endpoints and as
 * the number 200 from others, so it is compared loosely on purpose.
 */
function unwrap<T extends Envelope>(body: T, what: string): T {
  const ok = String(body.status ?? "") === "200";
  if (!ok || body.error) {
    const err = body.error;
    throw new PesapalError(
      err?.message || body.message || `Pesapal rejected the ${what}.`,
      err?.code,
    );
  }
  return body;
}

/*
  Token cache.

  Pesapal says a token lasts "at most 5 minutes", so this refreshes a
  minute early rather than at the stated expiry — a token that expires
  in flight fails the call it was fetched for.

  Module scope, so it is per server instance. That is the right scope:
  a token is cheap to fetch and sharing one across instances would mean
  another moving part for a 5-minute secret.
*/
let cachedToken: { token: string; expires: number } | null = null;

export async function pesapalToken(): Promise<string> {
  if (!isPesapalConfigured()) {
    throw new PesapalError("Pesapal isn't configured.", "not_configured");
  }
  if (cachedToken && Date.now() < cachedToken.expires) return cachedToken.token;

  const res = await fetch(`${pesapalBase()}/api/Auth/RequestToken`, {
    method: "POST",
    headers: { Accept: "application/json", "Content-Type": "application/json" },
    body: JSON.stringify({
      consumer_key: process.env.PESAPAL_CONSUMER_KEY,
      consumer_secret: process.env.PESAPAL_CONSUMER_SECRET,
    }),
    cache: "no-store",
  });

  const body = unwrap(
    (await res.json()) as Envelope & { token?: string; expiryDate?: string },
    "token request",
  );
  if (!body.token) throw new PesapalError("Pesapal returned no token.");

  const expiry = body.expiryDate ? Date.parse(body.expiryDate) : NaN;
  cachedToken = {
    token: body.token,
    // One minute of headroom, and a 4-minute fallback if the date is
    // unparseable — never trust a remote string to be a date.
    expires: Number.isFinite(expiry)
      ? expiry - 60_000
      : Date.now() + 4 * 60_000,
  };
  return body.token;
}

async function call<T extends Envelope>(
  path: string,
  init: RequestInit,
  what: string,
): Promise<T> {
  const token = await pesapalToken();
  const res = await fetch(`${pesapalBase()}${path}`, {
    ...init,
    headers: {
      Accept: "application/json",
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
      ...(init.headers ?? {}),
    },
    cache: "no-store",
  });

  let body: T;
  try {
    body = (await res.json()) as T;
  } catch {
    // A non-JSON body means something upstream of the API answered —
    // a proxy, an outage page. HTTP status is all there is to report.
    throw new PesapalError(`Pesapal sent a non-JSON reply (HTTP ${res.status}).`);
  }
  return unwrap(body, what);
}

/**
 * Register the URL Pesapal notifies, once per environment.
 *
 * The returned ipn_id must be sent with every order, so it belongs in
 * the environment rather than being re-registered per request —
 * registering on each call would create a new id every time and leave
 * a trail of dead registrations.
 *
 * Pesapal rejects localhost, so this cannot be done from a dev machine
 * without a public tunnel. See scripts/pesapal-register-ipn.ts.
 */
export async function registerIpn(url: string): Promise<{ ipnId: string }> {
  const body = await call<Envelope & { ipn_id?: string }>(
    "/api/URLSetup/RegisterIPN",
    {
      method: "POST",
      // POST rather than GET: the values arrive as a JSON body instead
      // of in a query string, so they stay out of access logs.
      body: JSON.stringify({ url, ipn_notification_type: "POST" }),
    },
    "IPN registration",
  );
  if (!body.ipn_id) throw new PesapalError("Pesapal returned no ipn_id.");
  return { ipnId: body.ipn_id };
}

export interface SubmitOrderInput {
  /** Our own reference. The payments row id, so the IPN can find it. */
  id: string;
  amount: number;
  currency: string;
  /** Pesapal caps this at 100 characters. */
  description: string;
  callbackUrl: string;
  email?: string | null;
  phone?: string | null;
  firstName?: string | null;
  lastName?: string | null;
}

export async function submitOrder(input: SubmitOrderInput): Promise<{
  orderTrackingId: string;
  redirectUrl: string;
}> {
  const notificationId = process.env.PESAPAL_IPN_ID;
  if (!notificationId) {
    throw new PesapalError(
      "PESAPAL_IPN_ID isn't set — register the IPN URL first.",
      "no_ipn_id",
    );
  }
  // Pesapal needs at least one of these to reach the payer.
  if (!input.email && !input.phone) {
    throw new PesapalError("A phone number or email is needed to pay.");
  }

  const body = await call<
    Envelope & { order_tracking_id?: string; redirect_url?: string }
  >(
    "/api/Transactions/SubmitOrderRequest",
    {
      method: "POST",
      body: JSON.stringify({
        id: input.id,
        currency: input.currency,
        // A JSON number, not a string: Pesapal rejects "120000".
        amount: input.amount,
        description: input.description.slice(0, 100),
        callback_url: input.callbackUrl,
        notification_id: notificationId,
        billing_address: {
          email_address: input.email ?? undefined,
          phone_number: input.phone ?? undefined,
          country_code: "UG",
          first_name: input.firstName ?? undefined,
          last_name: input.lastName ?? undefined,
        },
      }),
    },
    "order",
  );

  if (!body.order_tracking_id || !body.redirect_url) {
    throw new PesapalError("Pesapal returned no redirect URL.");
  }
  return {
    orderTrackingId: body.order_tracking_id,
    redirectUrl: body.redirect_url,
  };
}

export interface TransactionStatus {
  /** 0 invalid, 1 completed, 2 failed, 3 reversed. */
  statusCode: number;
  description: string;
  amount: number;
  currency: string;
  method: string | null;
  confirmationCode: string | null;
  paymentAccount: string | null;
  merchantReference: string;
}

/**
 * The only call allowed to decide that money arrived.
 *
 * Neither the browser callback nor the IPN carries a result, so every
 * fulfilment path in this codebase ends here.
 */
export async function getTransactionStatus(
  orderTrackingId: string,
): Promise<TransactionStatus> {
  const body = await call<
    Envelope & {
      status_code?: number;
      payment_status_description?: string;
      description?: string;
      amount?: number;
      currency?: string;
      payment_method?: string;
      confirmation_code?: string;
      payment_account?: string;
      merchant_reference?: string;
    }
  >(
    `/api/Transactions/GetTransactionStatus?orderTrackingId=${encodeURIComponent(orderTrackingId)}`,
    { method: "GET" },
    "status check",
  );

  return {
    statusCode: Number(body.status_code ?? 0),
    description:
      body.payment_status_description ?? body.description ?? "Unknown",
    amount: Number(body.amount ?? 0),
    currency: body.currency ?? "UGX",
    method: body.payment_method ?? null,
    confirmationCode: body.confirmation_code ?? null,
    paymentAccount: body.payment_account ?? null,
    merchantReference: body.merchant_reference ?? "",
  };
}

/** Pesapal's status_code, named. 1 is the only one that means paid. */
export const PESAPAL_COMPLETED = 1;
export const PESAPAL_FAILED = 2;
export const PESAPAL_REVERSED = 3;
