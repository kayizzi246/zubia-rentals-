import { NextResponse } from "next/server";
import { applyTransaction } from "@/lib/billing/fulfil";
import { isPesapalConfigured } from "@/lib/billing/pesapal";

/*
  Pesapal's payment notification.

  WHAT PESAPAL SENDS, AND WHAT IT DOES NOT

  Three values: OrderTrackingId, OrderMerchantReference and
  OrderNotificationType. No amount. No status. The notification says
  only "something changed on this order" — the result exists solely at
  GetTransactionStatus, which applyTransaction calls.

  That is the whole reason this handler cannot be a few lines that read
  a status off the body: there is no status on the body to read.

  WHY THERE IS NO SIGNATURE CHECK

  Pesapal does not sign the notification, and the docs advise against
  allow-listing their IP addresses because those change without notice.
  The endpoint is therefore open, and that is safe here only because
  nothing it receives is trusted: a tracking id is the key to a lookup,
  not an instruction. Anyone who posts a random id gets an answer about
  an order that does not exist. Anyone who posts a real one causes the
  same status fetch Pesapal would have caused. Neither can move money.

  WHY IT ALWAYS ANSWERS 200

  Pesapal retries anything that is not acknowledged. A 500 from a bug
  of ours would have it redeliver the same notification for hours. The
  body's own `status` field is how the docs say to report trouble --
  200 processed, 500 received but not finished -- so a failure is
  reported there and the HTTP layer stays quiet.
*/

interface Notification {
  trackingId: string;
  merchantRef: string;
  type: string;
}

function reply(n: Notification, ok: boolean) {
  return NextResponse.json({
    orderNotificationType: n.type,
    orderTrackingId: n.trackingId,
    orderMerchantReference: n.merchantRef,
    // 200 processed, 500 received but not finished. Pesapal reads this,
    // not the HTTP status.
    status: ok ? 200 : 500,
  });
}

async function handle(n: Notification) {
  if (!n.trackingId) {
    return NextResponse.json(
      { orderNotificationType: n.type, status: 500 },
      { status: 200 },
    );
  }
  if (!isPesapalConfigured()) return reply(n, false);

  try {
    const outcome = await applyTransaction(n.trackingId);
    // "pending" is a real, expected state while the customer is still
    // approving on their handset. Acknowledging it stops Pesapal
    // retrying; they will notify again when it settles.
    return reply(n, outcome.kind !== "unknown");
  } catch (error) {
    console.error(
      "Pesapal IPN failed:",
      n.trackingId,
      error instanceof Error ? error.message : error,
    );
    // Not finished — ask Pesapal to try again.
    return reply(n, false);
  }
}

/** Registered as POST, but GET is accepted so a change of registration
 *  type does not silently stop payments being confirmed. */
export async function GET(request: Request) {
  const p = new URL(request.url).searchParams;
  return handle({
    trackingId: p.get("OrderTrackingId") ?? "",
    merchantRef: p.get("OrderMerchantReference") ?? "",
    type: p.get("OrderNotificationType") ?? "IPNCHANGE",
  });
}

export async function POST(request: Request) {
  let body: Record<string, unknown> = {};
  try {
    body = (await request.json()) as Record<string, unknown>;
  } catch {
    // Some gateways post form-encoded even when registered as JSON.
    // Falling through with an empty body yields the same "no tracking
    // id" answer rather than a 500 that would be retried forever.
  }
  return handle({
    trackingId: String(body.OrderTrackingId ?? ""),
    merchantRef: String(body.OrderMerchantReference ?? ""),
    type: String(body.OrderNotificationType ?? "IPNCHANGE"),
  });
}
