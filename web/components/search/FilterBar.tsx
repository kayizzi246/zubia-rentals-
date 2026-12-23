"use client";

import { ChevronDown, Search, SlidersHorizontal, X } from "lucide-react";
import { useState } from "react";
import { toast } from "sonner";
import { Dropdown } from "@/components/Dropdown";
import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover";
import { formatPriceShort, TENURE_LABELS } from "@/lib/format";
import { saveSearch } from "@/lib/saved-searches";
import {
  describeSearch,
  DISTRICTS,
  filtersToQuery,
  LISTING_TYPES,
  MOVE_IN_STEPS,
  PRICE_STEPS,
  SELLER_TYPES,
  type SearchFilters,
} from "@/lib/search";
import type { ListingType, SellerType, Tenure, UnitType } from "@/lib/types";
import { UNIT_LABELS, UNIT_LOCAL_NAMES, UNIT_NOTES, UNIT_TYPES } from "@/lib/uganda";

interface FilterBarProps {
  filters: SearchFilters;
  /** Live count, so each panel can say what the selection yields. */
  resultCount: number;
  onChange: (patch: Partial<SearchFilters>) => void;
  onClear: () => void;
}

const TYPE_BUTTON_LABELS: Record<ListingType, string> = {
  buy: "For sale",
  rent: "For rent",
  land: "Land",
};

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

/*
  One filter panel: a titled header, a body that scrolls on its own,
  and a footer that says what the current selection yields.

  The bare panel this replaces had none of that. Filters apply as you
  pick them, so the only way to find out whether a choice left you
  with forty listings or none was to dismiss the panel and look. The
  footer answers that in place, and doubles as the obvious way to
  close -- a panel you can only leave by clicking off it is a panel
  people poke at.

  Clear sits in the header and only appears when the filter holds
  something, so it never offers to undo nothing.
*/
function FilterButton({
  label,
  title,
  active,
  icon,
  children,
  // Capped to the viewport: a fixed 20rem panel is wider than a
  // 360px phone, so the filters hung off the side of the screen.
  width = 'w-[min(20rem,calc(100vw-2rem))]',
  resultCount,
  onClear,
}: {
  label: string;
  /** Heading inside the panel. Falls back to the trigger's label. */
  title?: string;
  active: boolean;
  icon?: React.ReactNode;
  children: React.ReactNode;
  width?: string;
  resultCount: number;
  onClear?: () => void;
}) {
  const [open, setOpen] = useState(false);

  return (
    <Popover open={open} onOpenChange={setOpen}>
      {/*
        Pills, not rectangles. Every control on this bar is optional and
        independent, and a full radius is what says "chip you can pick
        up" rather than "field you must fill in" — which matters on a
        row of nine where most people touch one or two.
      */}
      <PopoverTrigger
        className={`group flex h-11 shrink-0 items-center gap-1.5 rounded-full border-2 px-4 text-sm font-semibold transition-colors data-[state=open]:border-primary ${
          active
            ? 'border-primary bg-primary/10 text-primary'
            : 'border-line bg-white text-ink hover:border-ink/40'
        }`}
      >
        {icon}
        {label}
        <ChevronDown className="size-4 opacity-70 transition-transform duration-150 group-data-[state=open]:rotate-180" />
      </PopoverTrigger>
      {/*
        The dropdowns inside these panels render into a portal, so a
        click on one of their items lands outside the popover's own
        DOM and Radix reads it as "dismiss". Without this guard,
        choosing a price would shut the price panel.
      */}
      <PopoverContent
        align="start"
        className={`${width} overflow-hidden p-0`}
        onInteractOutside={(e) => {
          const target = e.target as HTMLElement | null;
          if (target?.closest("[data-slot='select-content']")) {
            e.preventDefault();
          }
        }}
      >
        <div className="flex items-center justify-between gap-3 border-b border-line px-4 py-3">
          <p className="text-[13px] font-bold text-ink">{title ?? label}</p>
          {onClear && active && (
            <button
              type="button"
              onClick={onClear}
              className="-mr-1 rounded px-1.5 py-0.5 text-[12.5px] font-semibold text-primary hover:underline"
            >
              Clear
            </button>
          )}
        </div>

        {/*
          Capped rather than left to grow. The tenure and district
          lists are long enough to run past the bottom of a laptop
          screen, which puts the footer somewhere you cannot reach.
        */}
        <div className="max-h-[min(60vh,420px)] overflow-y-auto px-4 py-3.5">
          {children}
        </div>

        <div className="border-t border-line bg-surface p-2.5">
          <button
            type="button"
            onClick={() => setOpen(false)}
            className="flex h-10 w-full items-center justify-center rounded-lg bg-action text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
          >
            {resultCount === 0
              ? 'No listings match'
              : `Show ${resultCount} ${resultCount === 1 ? 'listing' : 'listings'}`}
          </button>
        </div>
      </PopoverContent>
    </Popover>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <fieldset className="space-y-2 [&+&]:mt-5">
      <legend className="mb-2 text-sm font-semibold text-ink">{title}</legend>
      {children}
    </fieldset>
  );
}

/** A row of joined buttons where one is picked, e.g. Any | 1+ | 2+ | 3+. */
function Segmented<T extends string | number | null>({
  options,
  value,
  onPick,
}: {
  options: { value: T; label: string }[];
  value: T;
  onPick: (v: T) => void;
}) {
  return (
    <div className="flex overflow-hidden rounded-lg border border-line">
      {options.map((o, i) => (
        <button
          key={o.label}
          type="button"
          aria-pressed={value === o.value}
          onClick={() => onPick(o.value)}
          className={`h-11 flex-1 text-sm font-medium ${i > 0 ? "border-l border-line" : ""} ${
            value === o.value ? "bg-primary text-white" : "bg-white text-ink hover:bg-surface"
          }`}
        >
          {o.label}
        </button>
      ))}
    </div>
  );
}

/**
 * A list of choices shown as stacked radio-style buttons. An option can
 * carry a `hint`, used to show the local word for a room type ("muzigo")
 * under its English label.
 */
function ChoiceList<T extends string | null>({
  options,
  value,
  onPick,
}: {
  options: { value: T; label: string; hint?: string }[];
  value: T;
  onPick: (v: T) => void;
}) {
  return (
    <div className="space-y-1">
      {options.map((o) => (
        <button
          key={o.label}
          type="button"
          role="radio"
          aria-checked={value === o.value}
          onClick={() => onPick(o.value)}
          className="flex min-h-11 w-full items-center gap-3 rounded-lg px-2 py-1.5 text-left text-sm text-ink hover:bg-surface"
        >
          <span
            className={`flex size-5 shrink-0 items-center justify-center rounded-full border-2 ${
              value === o.value ? "border-primary" : "border-line"
            }`}
          >
            {value === o.value && <span className="size-2.5 rounded-full bg-primary" />}
          </span>
          <span className="min-w-0">
            <span className="block font-medium">{o.label}</span>
            {o.hint && (
              <span className="block text-xs text-subtle">{o.hint}</span>
            )}
          </span>
        </button>
      ))}
    </div>
  );
}

const COUNT_OPTIONS: { value: number | null; label: string }[] = [
  { value: null, label: "Any" },
  ...[1, 2, 3, 4, 5].map((n) => ({ value: n, label: `${n}+` })),
];

// ---------------------------------------------------------------------------
// The bar
// ---------------------------------------------------------------------------

export function FilterBar({ filters, resultCount, onChange, onClear }: FilterBarProps) {
  const [draft, setDraft] = useState(filters.q);
  const steps = PRICE_STEPS[filters.type];
  const isLand = filters.type === "land";
  const isRent = filters.type === "rent";

  // What the "Room type" button says once something is picked, e.g.
  // "Single room · Self-contained".
  const roomLabel = filters.unit
    ? [UNIT_LABELS[filters.unit], filters.selfContained && "Self-contained"]
        .filter(Boolean)
        .join(" · ")
    : filters.selfContained
      ? "Self-contained"
      : "Room type";

  const priceLabel =
    filters.minPrice && filters.maxPrice
      ? `UGX ${formatPriceShort(filters.minPrice)}–${formatPriceShort(filters.maxPrice)}`
      : filters.minPrice
        ? `UGX ${formatPriceShort(filters.minPrice)}+`
        : filters.maxPrice
          ? `Up to UGX ${formatPriceShort(filters.maxPrice)}`
          : "Price";

  const bedsLabel =
    filters.beds || filters.baths
      ? [filters.beds && `${filters.beds}+ bd`, filters.baths && `${filters.baths}+ ba`].filter(Boolean).join(", ")
      : "Beds & baths";

  const moreCount = [
    filters.district,
    filters.seller,
    !isRent && filters.titleChecked,
  ].filter(Boolean).length;
  const hasAnyFilter =
    moreCount > 0 ||
    filters.minPrice ||
    filters.maxPrice ||
    filters.beds ||
    filters.baths ||
    filters.tenure ||
    filters.unit ||
    filters.selfContained ||
    filters.maxMoveIn ||
    filters.q;

  function handleSave() {
    const query = filtersToQuery(filters);
    // For a rental the room type is already in describeSearch, so the
    // extra detail worth keeping is the price, not the bed count.
    const detail = isRent
      ? [priceLabel !== "Price" && priceLabel]
      : [priceLabel !== "Price" && priceLabel, bedsLabel !== "Beds & baths" && bedsLabel];
    const label = [describeSearch(filters), ...detail].filter(Boolean).join(" · ");
    if (saveSearch(query, label)) {
      toast.success("Search saved", { description: "Find it any time under Saved homes." });
    } else {
      toast.info("You've already saved this search.");
    }
  }

  /*
    On a phone the search box used to sit inside the same horizontal
    scroll strip as the nine chips — so typing a place meant scrolling
    the strip back to the far left to find the field. It now has its
    own row, and only the chips scroll.
  */
  return (
    <div className="flex flex-col gap-2 px-3 py-2 md:flex-row md:items-center md:px-4">
      {/* Location search */}
      <form
        role="search"
        onSubmit={(e) => {
          e.preventDefault();
          onChange({ q: draft });
        }}
        className="relative w-full shrink-0 md:w-80"
      >
        <label htmlFor="search-q" className="sr-only">
          Area, district or keyword
        </label>
        <input
          id="search-q"
          type="text"
          value={draft}
          onChange={(e) => setDraft(e.target.value)}
          placeholder="Area, district or keyword"
          className="h-11 w-full rounded-full border-2 border-line bg-white pl-4 pr-20 text-[14px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none"
        />
        {draft && (
          <button
            type="button"
            aria-label="Clear search"
            onClick={() => {
              setDraft("");
              onChange({ q: "" });
            }}
            className="absolute right-10 top-1/2 flex size-8 -translate-y-1/2 items-center justify-center rounded-full text-subtle hover:text-ink"
          >
            <X className="size-4" />
          </button>
        )}
        <button
          type="submit"
          aria-label="Search"
          className="absolute right-1 top-1/2 flex size-9 -translate-y-1/2 items-center justify-center rounded-full text-ink hover:bg-surface"
        >
          <Search className="size-5" />
        </button>
      </form>

      <div className="no-scrollbar flex items-center gap-2 overflow-x-auto md:flex-1">
      {/* For sale / For rent / Land */}
      <FilterButton
        label={TYPE_BUTTON_LABELS[filters.type]}
        title="What are you looking for"
        active
        width="w-[min(16rem,calc(100vw-2rem))]"
        resultCount={resultCount}
      >
        <ChoiceList
          options={LISTING_TYPES.map((t) => ({ value: t.value, label: TYPE_BUTTON_LABELS[t.value] }))}
          value={filters.type}
          // Price steps differ by type, and the room-type filters only
          // apply to rentals, so clear all of them when the type changes.
          onPick={(type) =>
            onChange({
              type,
              minPrice: null,
              maxPrice: null,
              unit: null,
              selfContained: false,
              maxMoveIn: null,
            })
          }
        />
      </FilterButton>

      {/* Price */}
      <FilterButton
        label={priceLabel}
        title={filters.type === 'rent' ? 'Rent and move-in cost' : 'Price'}
        active={priceLabel !== 'Price' || filters.maxMoveIn !== null}
        resultCount={resultCount}
        onClear={() =>
          onChange({ minPrice: null, maxPrice: null, maxMoveIn: null })
        }
      >
        <Section title={filters.type === "rent" ? "Rent per month" : "Price range"}>
          <div className="flex items-center gap-2">
            <Dropdown
              ariaLabel="Minimum price"
              value={filters.minPrice?.toString() ?? ""}
              onValueChange={(v) => onChange({ minPrice: Number(v) || null })}
              options={[
                { value: "", label: "No min" },
                ...steps.map((p) => ({
                  value: p.toString(),
                  label: `UGX ${formatPriceShort(p)}`,
                })),
              ]}
            />
            <span className="text-subtle">–</span>
            <Dropdown
              ariaLabel="Maximum price"
              value={filters.maxPrice?.toString() ?? ""}
              onValueChange={(v) => onChange({ maxPrice: Number(v) || null })}
              options={[
                { value: "", label: "No max" },
                ...steps.map((p) => ({
                  value: p.toString(),
                  label: `UGX ${formatPriceShort(p)}`,
                })),
              ]}
            />
          </div>
        </Section>

        {/*
          The monthly rent is not what stops people moving. The lump sum
          does: advance plus deposit plus any broker fee is commonly three
          to four months' rent in Kampala. Letting people filter on the
          money they can actually raise is the point of this filter.
        */}
        {isRent && (
          <Section title="Money you can raise to move in">
            <Dropdown
              ariaLabel="Maximum move-in cost"
              value={filters.maxMoveIn?.toString() ?? ""}
              onValueChange={(v) => onChange({ maxMoveIn: Number(v) || null })}
              options={[
                { value: "", label: "Any amount" },
                ...MOVE_IN_STEPS.map((p) => ({
                  value: p.toString(),
                  label: `Up to UGX ${formatPriceShort(p)}`,
                })),
              ]}
            />
            <p className="mt-2 text-xs leading-relaxed text-subtle">
              Advance rent, the security deposit and any broker fee added
              together. This is the cash you need before you get the keys.
            </p>
          </Section>
        )}
      </FilterButton>

      {/*
        Room type. This replaces beds-and-baths for rentals, because
        someone renting in Uganda asks "single room or double room, and is
        it self-contained?" rather than counting bathrooms.
      */}
      {isRent && (
        <FilterButton
          label={roomLabel}
          title="Room type"
          active={roomLabel !== 'Room type'}
          width="w-[min(20rem,calc(100vw-2rem))]"
          resultCount={resultCount}
          onClear={() => onChange({ unit: null, selfContained: false })}
        >
          <Section title="What kind of place?">
            <ChoiceList<UnitType | null>
              options={[
                { value: null, label: "Any kind" },
                ...UNIT_TYPES.map((u) => ({
                  value: u,
                  label: UNIT_LABELS[u],
                  hint: UNIT_LOCAL_NAMES[u],
                })),
              ]}
              value={filters.unit}
              onPick={(unit) => onChange({ unit })}
            />
          </Section>

          {filters.unit && (
            <p className="mt-3 rounded-lg bg-surface p-3 text-xs leading-relaxed text-subtle">
              {UNIT_NOTES[filters.unit]}
            </p>
          )}

          <Section title="Toilet and shower">
            <label className="flex min-h-11 cursor-pointer items-start gap-3 rounded-lg px-1 text-sm text-ink">
              <input
                type="checkbox"
                checked={filters.selfContained}
                onChange={(e) => onChange({ selfContained: e.target.checked })}
                className="mt-0.5 size-5 accent-primary"
              />
              <span>
                <span className="block font-medium">Self-contained only</span>
                <span className="block text-xs text-subtle">
                  The toilet and shower are inside your own unit, not shared
                  with the yard.
                </span>
              </span>
            </label>
          </Section>
        </FilterButton>
      )}

      {/* Beds & baths stays for buying, where room counts are how people shop. */}
      {!isLand && !isRent && (
        <FilterButton
          label={bedsLabel}
          title="Beds & baths"
          active={bedsLabel !== 'Beds & baths'}
          width="w-[min(24rem,calc(100vw-2rem))]"
          resultCount={resultCount}
          onClear={() => onChange({ beds: null, baths: null })}
        >
          <Section title="Bedrooms">
            <Segmented options={COUNT_OPTIONS} value={filters.beds} onPick={(beds) => onChange({ beds })} />
          </Section>
          <Section title="Bathrooms">
            <Segmented options={COUNT_OPTIONS} value={filters.baths} onPick={(baths) => onChange({ baths })} />
          </Section>
        </FilterButton>
      )}

      {/*
        Tenure is what you check before buying land. A tenant renting a
        room does not care whether the plot is mailo or freehold, so this
        is left out of the rental search to keep it short.
      */}
      {!isRent && (
        <FilterButton
          label={filters.tenure ? TENURE_LABELS[filters.tenure] : 'Tenure'}
          title="Land tenure"
          active={!!filters.tenure}
          width="w-[min(16rem,calc(100vw-2rem))]"
          resultCount={resultCount}
          onClear={() => onChange({ tenure: null })}
        >
          <ChoiceList<Tenure | null>
            options={[
              { value: null, label: "Any tenure" },
              ...(Object.keys(TENURE_LABELS) as Tenure[]).map((t) => ({ value: t, label: TENURE_LABELS[t] })),
            ]}
            value={filters.tenure}
            onPick={(tenure) => onChange({ tenure })}
          />
        </FilterButton>
      )}

      {/* More filters */}
      <FilterButton
        label={moreCount ? `Filters (${moreCount})` : 'Filters'}
        title="More filters"
        active={moreCount > 0}
        icon={<SlidersHorizontal className="size-4" />}
        resultCount={resultCount}
        onClear={() =>
          onChange({ district: '', seller: null, titleChecked: false })
        }
      >
        <Section title="District">
          <Dropdown
            ariaLabel="District"
            value={filters.district}
            onValueChange={(v) => onChange({ district: v })}
            options={[
              { value: "", label: "All districts" },
              ...DISTRICTS.map((d) => ({ value: d, label: d })),
            ]}
          />
        </Section>
        <Section title="Listed by">
          <Dropdown
            ariaLabel="Listed by"
            value={filters.seller ?? ""}
            onValueChange={(v) => onChange({ seller: (v || null) as SellerType | null })}
            options={[
              { value: "", label: "Anyone" },
              // On a rental the owner is the landlord.
              ...SELLER_TYPES.map((s) => ({
                value: s.value,
                label: isRent && s.value === "owner" ? "Landlord" : s.label,
              })),
            ]}
          />
        </Section>
        {!isRent && (
          <Section title="Land title">
            <label className="flex min-h-11 cursor-pointer items-center gap-3 rounded-lg px-1 text-sm text-ink">
              <input
                type="checkbox"
                checked={filters.titleChecked}
                onChange={(e) => onChange({ titleChecked: e.target.checked })}
                className="size-5 accent-primary"
              />
              Only show listings with a checked title
            </label>
          </Section>
        )}
        {hasAnyFilter && (
          <button
            type="button"
            onClick={() => {
              setDraft("");
              onClear();
            }}
            className="mt-4 h-11 w-full rounded-lg border border-line text-sm font-semibold text-primary hover:bg-surface"
          >
            Clear all filters
          </button>
        )}
      </FilterButton>

        <button
          type="button"
          onClick={handleSave}
          className="flex h-11 shrink-0 items-center rounded-lg bg-primary px-5 text-sm font-bold text-white hover:bg-primary-dark"
        >
          Save search
        </button>
      </div>
    </div>
  );
}
