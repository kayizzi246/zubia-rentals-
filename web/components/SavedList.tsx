"use client";

import { Heart } from "lucide-react";
import Link from "next/link";
import { useSavedIds } from "@/lib/saved-store";
import type { Listing } from "@/lib/types";
import { ListingCard } from "./ListingCard";

export function SavedList({ listings }: { listings: Listing[] }) {
  const savedIds = useSavedIds();
  const saved = listings.filter((l) => savedIds.includes(l.id));

  if (saved.length === 0) {
    return (
      <section className="mt-6 rounded-card bg-white px-6 shadow-card py-14 text-center">
        <span className="mx-auto flex size-14 items-center justify-center rounded-full bg-clay-tint">
          <Heart className="size-6 text-clay" aria-hidden="true" />
        </span>
        <p className="mt-4 font-display text-xl font-extrabold text-ink">
          Nothing saved yet
        </p>
        <p className="mx-auto mt-2 max-w-sm text-sm leading-relaxed text-ink">
          Tap the heart on any listing and it will wait for you here, so you
          can compare places side by side instead of hunting for them again.
        </p>
        <Link
          href="/search"
          className="mt-6 inline-flex min-h-12 items-center rounded-lg bg-primary px-6 text-base font-bold text-white transition-colors hover:bg-primary-dark"
        >
          Start searching
        </Link>
      </section>
    );
  }

  return (
    <section className="mt-6">
      <h2 className="font-display text-xl font-bold text-ink">
        {saved.length} saved {saved.length === 1 ? "home" : "homes"}
      </h2>
      <div className="mt-3 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {saved.map((listing) => (
          <ListingCard key={listing.id} listing={listing} />
        ))}
      </div>
    </section>
  );
}
