/*
  Reconcile subscription statuses and finished boosts with the clock.

  Run it on a schedule — daily is plenty. Running it late, twice, or
  never changes nobody's access: entitlement is decided by the dates,
  not by these columns. See lib/billing/expire.ts.

    npm run billing:expire
*/
import { expireLapsed } from "../lib/billing/expire";

async function main() {
  const r = await expireLapsed();
  console.log(
    `Subscriptions marked expired: ${r.subscriptionsExpired}\n` +
      `Finished boosts cleared:     ${r.boostsCleared}`,
  );
  process.exit(0);
}
main().catch((e) => {
  console.error("Failed:", e instanceof Error ? e.message : e);
  process.exit(1);
});
