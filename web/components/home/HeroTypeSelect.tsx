"use client";

import { useState } from "react";
import { Dropdown, type DropdownOption } from "@/components/Dropdown";

/*
  The hero's "what are you looking for" control.

  This was a styled native <select>, kept native so the hero worked
  before JavaScript arrived. It is now the site's Dropdown like every
  other one, which does need JavaScript to open.

  That trade is survivable because the choice is not only here: Buy,
  Rent and Land sit in the header as plain links, and those are
  ordinary anchors that work with scripting off. Someone without
  JavaScript loses the dropdown, not the ability to pick a type.

  name="type" makes Radix render a hidden native select, so the value
  still reaches /search through the form.
*/
export function HeroTypeSelect({ options }: { options: DropdownOption[] }) {
  const [value, setValue] = useState("rent");

  return (
    <div className="w-full shrink-0 sm:w-48">
      {/*
        No border and no radius of its own: it is a segment inside the
        white block, not a control sitting on top of one. The hairline
        divider does the separating, which is one line instead of two
        competing outlines.

        Semibold, not bold. This shows a chosen value, and setting it
        as heavily as the Search button made the bar read as having two
        things to press.
      */}
      <Dropdown
        name="type"
        ariaLabel="What are you looking for"
        value={value}
        onValueChange={setValue}
        options={options}
        triggerClassName="min-h-14 self-stretch rounded-none border-0 bg-transparent px-4 text-[15px] font-semibold text-ink hover:bg-surface sm:min-h-16"
      />
    </div>
  );
}
