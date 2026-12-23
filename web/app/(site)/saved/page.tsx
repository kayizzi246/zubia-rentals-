import type { Metadata } from "next";
import { SavedList } from "@/components/SavedList";
import { SavedSearches } from "@/components/SavedSearches";
import { getPublicListings } from "@/lib/data/listings";

export const metadata: Metadata = {
  title: "Saved homes | Zubia",
};

export default async function SavedPage() {
  const listings = await getPublicListings();
  return (
    <main className="mx-auto w-full max-w-7xl flex-1 px-4 sm:px-6 lg:px-8 py-8">
      <h1 className="font-display text-3xl font-bold text-ink">Saved homes</h1>
      <p className="mb-6 mt-1 text-subtle">
        {/*
          Stale twice over: sign-in shipped months ago, and it still
          does not carry saved homes between devices. Says what is
          actually true until saved_listings exists.
        */}
        Saved in this browser only. Clearing your browser, or opening Zubia on
        another phone, will not show these.
      </p>
      <SavedSearches />
      <SavedList listings={listings} />
    </main>
  );
}
