"use client";

import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";

/*
  One dropdown for the whole site.

  The native <select> was functional and plain: the browser drew it,
  so it carried none of the site's type, radius or green, and on
  Windows it is a grey box that looks nothing like the controls beside
  it. This wraps Radix Select once, so every dropdown on the site gets
  the same trigger, the same panel and the same keyboard behaviour
  rather than eight near-copies of five subcomponents.

  Two things it has to paper over:

  1. Radix reserves the empty string. `value=""` is how you clear a
     Select, so an option cannot use it — and "No min", "Anyone" and
     "All districts" all did. ANY is the sentinel, swapped in on the
     way down and back out to "" on the way up, so callers keep
     working in the empty string they already store.

  2. A native select submits with the form; a Radix one only does so
     when given a name, and then through a hidden native select it
     renders itself. Pass `name` wherever the dropdown is inside a
     real form rather than driving client state.
*/

/** Stands in for "" where Radix will not accept it. */
const ANY = "__any__";

export interface DropdownOption {
  value: string;
  label: string;
}

export function Dropdown({
  value,
  onValueChange,
  options,
  name,
  ariaLabel,
  placeholder,
  className,
  triggerClassName,
}: {
  value: string;
  onValueChange?: (value: string) => void;
  options: DropdownOption[];
  name?: string;
  ariaLabel?: string;
  placeholder?: string;
  className?: string;
  triggerClassName?: string;
}) {
  return (
    <Select
      name={name}
      value={value === "" ? ANY : value}
      onValueChange={(v) => onValueChange?.(v === ANY ? "" : v)}
    >
      <SelectTrigger
        aria-label={ariaLabel}
        /*
          Height is a min-height here, and that is deliberate.

          shadcn's SelectTrigger sets its height with a variant class,
          data-[size=default]:h-8. An attribute selector outranks a
          plain h-11 or h-14 whatever the class order and whatever
          tailwind-merge does, so a caller's height never won.
          Cancelling it with h-auto did not help either: h-auto is the
          same variant and still outranked the caller, leaving the
          trigger as tall as its text and pinned to the top of a 56px
          row.

          min-h-* is in a different property group, so nothing in the
          primitive competes with it. The variant stays cancelled, the
          caller's minimum decides the height, and items-center puts
          the label in the middle of it.
        */
        className={`min-h-11 w-full items-center rounded-lg border-2 border-line bg-white px-3 py-0 text-[14px] font-medium leading-none text-ink data-[size=default]:h-auto data-[state=open]:border-primary ${triggerClassName ?? ""} ${className ?? ""}`}
      >
        <SelectValue placeholder={placeholder} />
      </SelectTrigger>
      {/*
        The open panel, styled rather than left at the primitive's
        defaults: a wider radius to match the triggers, a real shadow
        so it reads as floating over the page, and rows tall enough to
        hit on a phone. 44px is the smallest target that is reliably
        tappable, and these lists are picked from on phones.
      */}
      <SelectContent className="max-h-72 w-[min(var(--radix-select-trigger-width),calc(100vw-2rem))] min-w-[var(--radix-select-trigger-width)] rounded-xl p-1.5 shadow-[0_16px_40px_-12px_rgb(16_41_31/0.35)] ring-1 ring-ink/10">
        {options.map((o) => (
          <SelectItem
            key={o.value}
            value={o.value === "" ? ANY : o.value}
            className="h-11 rounded-lg px-3 text-[14px] font-medium text-ink focus:bg-surface data-[state=checked]:bg-primary-tint data-[state=checked]:font-semibold data-[state=checked]:text-primary"
          >
            {o.label}
          </SelectItem>
        ))}
      </SelectContent>
    </Select>
  );
}
