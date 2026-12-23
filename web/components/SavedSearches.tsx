"use client";

import { Search, X } from "lucide-react";
import Link from "next/link";
import { removeSavedSearch, useSavedSearches } from "@/lib/saved-searches";

/*
  Saved searches, above the saved homes.

  They answer a different question — "show me what is new in Ntinda
  under 600K" rather than "show me the four places I liked" — and the
  first is the one that brings somebody back. So it leads.

  It renders nothing when there are none: an empty "Saved searches"
  heading over a blank row teaches people the feature is broken rather
  than unused. The saved-homes empty state below already explains how
  the page works.
*/
export function SavedSearches() {
  const searches = useSavedSearches();
  if (searches.length === 0) return null;

  return (
    <section className="mt-7">
      <h2 className="font-display text-[17px] font-bold text-ink">
        Saved searches
      </h2>
      <p className="mt-1 text-[13px] text-subtle">
        Open one to see what matches today.
      </p>

      <ul className="mt-3 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
        {searches.map((s) => (
          <li
            key={s.query}
            className="flex items-center gap-2 rounded-card bg-white p-2 pl-4 shadow-[0_1px_2px_rgb(16_41_31/0.08),0_8px_20px_-8px_rgb(16_41_31/0.22)]"
          >
            <span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-primary-tint">
              <Search className="size-4 text-primary" aria-hidden="true" />
            </span>
            <Link
              href={`/search?${s.query}`}
              className="min-w-0 flex-1 truncate py-2 text-[13.5px] font-semibold text-ink hover:text-primary"
            >
              {s.label}
            </Link>
            <button
              type="button"
              aria-label={`Remove saved search: ${s.label}`}
              onClick={() => removeSavedSearch(s.query)}
              className="flex size-11 shrink-0 items-center justify-center rounded-lg text-subtle hover:bg-surface hover:text-destructive"
            >
              <X className="size-4" aria-hidden="true" />
            </button>
          </li>
        ))}
      </ul>
    </section>
  );
}
