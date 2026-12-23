import type { PurchaseKind } from "@/lib/db/enums";

/*
  One-off purchases that attach to a listing.

  WHY THIS IS A MODULE AND NOT A TABLE

  Plans live in the database because subscriptions carry a foreign key
  to them: a plan has to survive being renamed or retired, or the
  record of what somebody bought becomes unreadable. Extras reference
  nothing. Buying one writes a payment row and changes the listing;
  afterwards the catalogue entry is of no further interest, and the
  payment row already records the amount and what it was for.

  A table would also need an admin screen to be worth anything, and a
  screen for three rows that change once a year is not worth building.

  Prices are read from here by the server. Never from the form: a price
  in a hidden field is a price the customer can edit.
*/

export interface Extra {
  id: string;
  kind: PurchaseKind;
  name: string;
  priceUgx: number;
  /** Boosts only: how long the placement lasts. */
  days?: number;
  /** Shown on the button and on the confirmation. */
  summary: string;
}

export const EXTRAS: Extra[] = [
  {
    id: "boost_7",
    kind: "boost",
    name: "Boost for 7 days",
    priceUgx: 25000,
    days: 7,
    summary: "Top of search and on the home page for a week.",
  },
  {
    id: "boost_14",
    kind: "boost",
    name: "Boost for 14 days",
    priceUgx: 40000,
    days: 14,
    summary: "Top of search and on the home page for a fortnight.",
  },
  {
    id: "boost_30",
    kind: "boost",
    name: "Boost for 30 days",
    priceUgx: 70000,
    days: 30,
    summary: "Top of search and on the home page for a month.",
  },
  {
    id: "title_check",
    kind: "title_check",
    name: "Title check",
    priceUgx: 120000,
    summary: "We search the title at the land registry.",
  },
];

export function findExtra(id: string): Extra | undefined {
  return EXTRAS.find((e) => e.id === id);
}

export const BOOSTS = EXTRAS.filter((e) => e.kind === "boost");

/*
  Photo shoot is deliberately not here.

  It is a person travelling to a property on a day both sides agreed,
  and taking payment for it online would promise a visit nobody has
  scheduled. It stays on the contact form until there is something to
  book against.
*/
