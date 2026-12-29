import type { Metadata } from "next";
import { Info } from "lucide-react";
import { PageHero } from "@/components/PageHero";
import { SavedList } from "@/components/SavedList";
import { SavedSearches } from "@/components/SavedSearches";
import { getPublicListings } from "@/lib/data/listings";

export const metadata: Metadata = { title: "Saved homes | Zubia" };

export default async function SavedPage() {
  const listings = await getPublicListings();

  return (
    <main className="flex-1 pb-14">
      <PageHero
        title="Saved homes"
        intro="Everything you have kept, and the searches you come back to."
        photo="/sample/photos/house-2.webp"
      />
      <div className="mx-auto w-full max-w-6xl px-4 sm:px-6 lg:px-8">

      {/*
        The device warning is a notice, not a subtitle.

        Saved homes live in this browser's localStorage, so they do not
        follow you to another phone and do not survive clearing it.
        Said in passing under the heading it reads as a detail; this is
        the one thing someone needs to know before they rely on the
        page, so it gets a box of its own.

        It comes out the day saved_listings exists — see the TODO in
        lib/saved-store.ts.
      */}
      <p className="mt-5 flex items-start gap-2.5 rounded-card border border-warning/40 bg-warning-tint px-4 py-3 text-sm leading-relaxed text-ink">
        <Info className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
        <span>
          These are kept in this browser only. They will not appear on another
          phone, and clearing your browser clears them.
        </span>
      </p>

      <SavedSearches />
      <SavedList listings={listings} />
      </div>
    </main>
  );
}
