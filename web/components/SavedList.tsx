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
      <section className="mt-6 rounded-card border border-line bg-surface px-6 py-14 text-center">
        <span className="mx-auto flex size-14 items-center justify-center rounded-full bg-white">
          <Heart className="size-6 text-clay" aria-hidden="true" />
        </span>
        <p className="mt-4 font-display text-[19px] font-extrabold text-ink">
          Nothing saved yet
        </p>
        <p className="mx-auto mt-2 max-w-sm text-[13.5px] leading-relaxed text-ink">
          Tap the heart on any listing and it will wait for you here, so you
          can compare places side by side instead of hunting for them again.
        </p>
        <Link
          href="/search"
          className="mt-6 inline-flex min-h-12 items-center rounded-lg bg-action px-6 text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
        >
          Start searching
        </Link>
      </section>
    );
  }

  return (
    <section className="mt-6">
      <h2 className="font-display text-[17px] font-bold text-ink">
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
