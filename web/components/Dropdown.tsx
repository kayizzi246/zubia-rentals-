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
          data-[size=default]:h-auto is doing real work.

          shadcn's SelectTrigger sets its height with a variant class,
          data-[size=default]:h-8. That is an attribute selector, so it
          outranks a plain h-11 or h-14 in specificity no matter what
          order the classes are written in or what tailwind-merge does
          with them — the trigger came out 32px tall inside a 56px
          search bar, a short pill floating in a band of amber.

          Cancelling the variant once here lets every caller set the
          height the ordinary way.
        */
        className={`h-11 w-full rounded-lg border-2 border-line bg-white px-3 text-[14px] font-medium text-ink data-[size=default]:h-auto data-[state=open]:border-primary ${triggerClassName ?? ""} ${className ?? ""}`}
      >
        <SelectValue placeholder={placeholder} />
      </SelectTrigger>
      <SelectContent className="max-h-72">
        {options.map((o) => (
          <SelectItem key={o.value} value={o.value === "" ? ANY : o.value}>
            {o.label}
          </SelectItem>
        ))}
      </SelectContent>
    </Select>
  );
}
