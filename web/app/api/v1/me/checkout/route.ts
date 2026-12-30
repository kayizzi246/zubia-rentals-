import { openCheckout } from "@/lib/billing/checkout";
import { badRequest, ok } from "../../_lib/respond";
import { agentFrom, jsonBody } from "../_agent";

/*
  POST /api/v1/me/checkout
    { "planId": "agent_pro_monthly" }  or  { "extraId": "boost_7", "listingId": "zb-…" }

  Answers with Pesapal's payment page for the app to open. The app never
  sees a card number or a Mobile Money PIN.
*/
export async function POST(request: Request) {
  const { user, no } = await agentFrom(request);
  if (no) return no;
  const body = await jsonBody(request);
  const planId = String(body.planId ?? "");
  const checkout = await openCheckout(
    user,
    planId ? { planId } : { extraId: String(body.extraId ?? ""), listingId: String(body.listingId ?? "") },
  );
  return checkout.ok ? ok({ url: checkout.url }) : badRequest(checkout.message);
}
