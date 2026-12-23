/*
  Register the IPN URL with Pesapal, once per environment.

  Pesapal hands back an ipn_id that must accompany every order. It does
  not change, so it belongs in the environment rather than being
  re-registered per request — doing it per request would mint a new id
  each time and leave a trail of dead registrations.

  Pesapal rejects localhost, so this needs a public URL. In development
  that means a tunnel (cloudflared, ngrok) pointed at the dev server.

    npm run pesapal:register-ipn -- https://your-tunnel.example.com

  Then put the printed id in .env.local as PESAPAL_IPN_ID.
*/
import { isLiveMode, pesapalBase, registerIpn } from "../lib/billing/pesapal";

async function main() {
  const base = process.argv[2] ?? process.env.NEXT_PUBLIC_SITE_URL;
  if (!base) {
    console.error("Give the public site URL, e.g. https://zubia.ug");
    process.exit(1);
  }
  if (/localhost|127\.0\.0\.1/.test(base)) {
    console.error(
      "Pesapal cannot reach localhost. Use a public tunnel URL instead.",
    );
    process.exit(1);
  }

  const url = `${base.replace(/\/$/, "")}/api/payments/pesapal/ipn`;
  console.log(`Mode:  ${isLiveMode() ? "LIVE" : "sandbox (test)"}`);
  console.log(`API:   ${pesapalBase()}`);
  console.log(`IPN:   ${url}\n`);

  const { ipnId } = await registerIpn(url);
  console.log(`Registered. Add this to .env.local:\n\n  PESAPAL_IPN_ID=${ipnId}\n`);
}

main().catch((e) => {
  console.error("Failed:", e instanceof Error ? e.message : e);
  process.exit(1);
});
