"use client";

import { List, Map as MapIcon } from "lucide-react";
import dynamic from "next/dynamic";
import { useSearchParams } from "next/navigation";
import { useMemo, useState } from "react";
import { Dropdown } from "@/components/Dropdown";
import { ListingCard } from "@/components/ListingCard";
import {
  applyFilters,
  DEFAULT_FILTERS,
  describeSearch,
  filtersToQuery,
  parseFilters,
  sortOptionsFor,
  type SearchFilters,
  type SortKey,
} from "@/lib/search";
import { MAP_BACKDROP } from "@/lib/mapStyle";
import type { Listing } from "@/lib/types";
import { FilterBar } from "./FilterBar";

// Leaflet needs the browser's window, so the map loads only in the browser.
const ListingsMap = dynamic(() => import("./ListingsMap"), {
  ssr: false,
  loading: () => (
    <div
      className="flex h-full items-center justify-center text-sm text-subtle"
      style={{ background: MAP_BACKDROP }}
    >
      Loading map…
    </div>
  ),
});

interface SearchViewProps {
  listings: Listing[];
  filters: SearchFilters;
}

/** Reads filters from the URL. Must sit inside <Suspense>. */
export function SearchFromUrl({ listings }: { listings: Listing[] }) {
  const filters = parseFilters(useSearchParams());
  return <SearchView listings={listings} filters={filters} />;
}

export function SearchView({ listings, filters }: SearchViewProps) {
  const [hoveredId, setHoveredId] = useState<string | null>(null);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [mobileView, setMobileView] = useState<"list" | "map">("list");

  const results = useMemo(() => applyFilters(listings, filters), [listings, filters]);

  function update(patch: Partial<SearchFilters>) {
    // Next.js picks up this URL change and re-renders with the new filters.
    window.history.replaceState(null, "", `/search?${filtersToQuery({ ...filters, ...patch })}`);
    setSelectedId(null);
  }

  return (
    <>
      <div className="shrink-0 border-b border-line bg-white">
        <FilterBar
          filters={filters}
          resultCount={results.length}
          onChange={update}
          onClear={() => update({ ...DEFAULT_FILTERS, type: filters.type, sort: filters.sort })}
        />
      </div>

      <div className="relative flex min-h-0 flex-1">
        {/* Map: fills the space on desktop; full screen on phones when toggled. */}
        <div className={`${mobileView === "map" ? "block" : "hidden"} min-w-0 flex-1 lg:block`}>
          <ListingsMap
            listings={results}
            selectedId={selectedId}
            hoveredId={hoveredId}
            onSelect={setSelectedId}
          />
        </div>

        {/* Results: scrolls on its own, like Zillow. */}
        <section
          aria-label="Results"
          className={`${mobileView === "list" ? "block" : "hidden"} w-full overflow-y-auto bg-white px-4 pb-24 lg:block lg:w-[min(780px,46%)] lg:border-l lg:border-line lg:px-6 lg:pb-8`}
        >
          {/*
            A sticky results header, the way the big portals keep sort
            reachable no matter how far down a long list you are.

            It pins to the top of the scrolling panel - full-bleed via
            the negative margins that cancel the panel's own padding -
            and sits on a translucent white so the cards read as sliding
            underneath it rather than colliding with it. The title is a
            step smaller than before, which also tightens the whole
            column.
          */}
          <div className="sticky top-0 z-20 -mx-4 mb-3 flex items-end justify-between gap-3 border-b border-line bg-white/92 px-4 pb-3 pt-3 backdrop-blur lg:-mx-6 lg:px-6">
            <div className="min-w-0">
              <h1 className="truncate font-display text-[20px] font-black tracking-[-0.02em] text-ink md:text-[22px]">
                {describeSearch(filters)}
              </h1>
              <p className="mt-0.5 text-[13px] text-subtle" aria-live="polite">
                {results.length} {results.length === 1 ? "listing" : "listings"}
              </p>
            </div>
            <div className="flex shrink-0 items-center gap-1.5 text-sm text-subtle">
              <span id="sort-label">Sort:</span>
              <Dropdown
                ariaLabel="Sort results"
                value={filters.sort}
                onValueChange={(v) => update({ sort: v as SortKey })}
                options={sortOptionsFor(filters.type).map((s) => ({
                  value: s.value,
                  label: s.label,
                }))}
                triggerClassName="min-h-11 w-auto gap-2 border-0 bg-transparent px-2 font-bold text-primary"
              />
            </div>
          </div>

          {results.length === 0 ? (
            <div className="rounded-card border border-line bg-surface p-8 text-center">
              <p className="font-semibold text-ink">Nothing matches yet</p>
              <p className="mt-1 text-sm text-subtle">
                {filters.type === "rent"
                  ? // Name the filter most likely to be the cause, rather
                    // than leaving someone to guess which one to loosen.
                    filters.selfContained
                      ? "Self-contained rooms are fewer and cost more. Try turning that off, or look at a nearby area."
                      : filters.maxMoveIn
                        ? "Try raising the money you can put down, or look at a nearby area."
                        : "Try a different room type, a higher budget, or a nearby area."
                  : "Try removing a filter or searching a nearby area."}
              </p>
            </div>
          ) : (
            <div className="grid gap-4 sm:grid-cols-2">
              {results.map((listing) => (
                <ListingCard
                  key={listing.id}
                  listing={listing}
                  highlighted={listing.id === selectedId}
                  onHoverChange={setHoveredId}
                />
              ))}
            </div>
          )}
        </section>

        {/* Phones: switch between list and map. */}
        <button
          type="button"
          onClick={() => setMobileView(mobileView === "list" ? "map" : "list")}
          className="absolute bottom-5 left-1/2 z-[700] flex h-12 -translate-x-1/2 items-center gap-2 rounded-full bg-ink px-6 font-semibold text-white shadow-xl lg:hidden"
        >
          {mobileView === "list" ? <MapIcon className="size-5" /> : <List className="size-5" />}
          {mobileView === "list" ? "Map" : "List"}
        </button>
      </div>
    </>
  );
}
