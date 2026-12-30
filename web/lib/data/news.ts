import "server-only";
import type { Entitlements } from "@/lib/billing/entitlements";
import { kampalaDay, stateOf, type myListings } from "@/lib/data/my-listings";

/*
  The agent's news: what happened to their listings.

  Worked out from the rows each time instead of stored, so it can never
  say something that has stopped being true. Each has an id that stays the
  same while it means the same thing, which is how the app knows what the
  person has already read.
*/

export interface News {
  id: string;
  kind: "views" | "whatsapp" | "call" | "live" | "refused" | "ending" | "plan";
  text: string;
  listingId: string | null;
}

const times = (n: number) => (n === 1 ? "once" : n === 2 ? "twice" : `${n} times`);

export function newsFor(
  mine: Awaited<ReturnType<typeof myListings>>,
  plan: Entitlements,
): News[] {
  const today = kampalaDay();
  const now = Date.now();
  const news: News[] = [];

  if (plan.endsAt) {
    const days = Math.ceil((plan.endsAt.getTime() - now) / 864e5);
    if (days <= 5) {
      news.push({
        id: `plan:${kampalaDay(plan.endsAt)}`,
        kind: "plan",
        text: `Your ${plan.trialing ? "free trial" : "plan"} ends ${days <= 1 ? "within a day" : `in ${days} days`}.`,
        listingId: null,
      });
    }
  }

  for (const { row, numbers } of mine) {
    const add = (kind: News["kind"], id: string, text: string) =>
      news.push({ id: `${kind}:${row.id}:${id}`, kind, text, listingId: row.id });
    const { views, whatsapp, calls } = numbers.today;

    if (calls) add("call", `${today}:${calls}`, `Call was pressed ${times(calls)} today on ${row.title}.`);
    if (whatsapp) add("whatsapp", `${today}:${whatsapp}`, `WhatsApp was pressed ${times(whatsapp)} today on ${row.title}.`);
    if (views) add("views", `${today}:${views}`, `${row.title} was opened ${times(views)} today.`);

    const reviewed = row.reviewedAt?.getTime() ?? 0;
    const state = stateOf(row);
    if (state === "live" && now - reviewed < 7 * 864e5) add("live", String(reviewed), `${row.title} is live.`);
    if (state === "refused") add("refused", String(reviewed), `${row.title} was not accepted.${row.rejectionReason ? ` ${row.rejectionReason}` : ""}`);
    if (state === "ended") add("ending", "over", `${row.title} has come off the site. Put it back any time.`);
    else if (state === "live" && row.expiresAt) {
      const days = Math.ceil((row.expiresAt.getTime() - now) / 864e5);
      if (days <= 5) add("ending", "soon", `${row.title} comes off the site in ${days} ${days === 1 ? "day" : "days"}.`);
    }
  }
  return news.slice(0, 50);
}
