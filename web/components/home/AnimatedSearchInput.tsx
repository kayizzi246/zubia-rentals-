"use client";

import { useEffect, useRef, useState } from "react";

/*
  The hero search box, with a placeholder that types itself.

  It is there to answer "what can I put in this?" — a Ugandan renter
  who has only used Facebook groups does not know whether this wants a
  district, a budget or a sentence. Cycling real examples shows them
  in the one place they are already looking.

  THINGS THAT WOULD MAKE THIS ANNOYING, AND WHY IT IS NOT

  - It stops the moment you focus the field or type anything, and
    never restarts. An animation competing with your own cursor is
    the worst version of this pattern.
  - It honours prefers-reduced-motion: that setting exists partly for
    people who get motion sick or have vestibular conditions, and a
    looping typewriter is exactly the kind of thing it covers. They
    get the first example, static.
  - It is a real <input> with a real name, rendered server-side with
    a plain placeholder. With JavaScript off, or before hydration,
    the box works and reads sensibly — the animation is decoration
    layered on, never the thing itself.
*/

const EXAMPLES = [
  "Ntinda",
  "2 bedroom in Kololo",
  "Self-contained in Kireka",
  "Land in Wakiso",
  "Single room under 300K",
  "Title checked plot in Mukono",
];

/** Rough typewriter speeds, in ms. */
const TYPE = 55;
const DELETE = 28;
const HOLD = 1600;

export function AnimatedSearchInput({
  id,
  name,
  className,
  staticPlaceholder,
}: {
  id: string;
  name: string;
  className: string;
  /** What it says before hydration, and for reduced motion. */
  staticPlaceholder: string;
}) {
  const [text, setText] = useState("");
  const [animate, setAnimate] = useState(false);
  const stopped = useRef(false);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)");
    if (reduce.matches) return;
    setAnimate(true);
  }, []);

  useEffect(() => {
    if (!animate) return;

    let phrase = 0;
    let letters = 0;
    let deleting = false;
    let timer: ReturnType<typeof setTimeout>;

    const tick = () => {
      if (stopped.current) return;
      const target = EXAMPLES[phrase];

      if (!deleting) {
        letters += 1;
        setText(target.slice(0, letters));
        if (letters === target.length) {
          deleting = true;
          timer = setTimeout(tick, HOLD);
          return;
        }
      } else {
        letters -= 1;
        setText(target.slice(0, letters));
        if (letters === 0) {
          deleting = false;
          phrase = (phrase + 1) % EXAMPLES.length;
        }
      }
      timer = setTimeout(tick, deleting ? DELETE : TYPE);
    };

    timer = setTimeout(tick, 600);
    return () => clearTimeout(timer);
  }, [animate]);

  /** Once the person is involved, the animation is over for good. */
  function stop() {
    stopped.current = true;
    setAnimate(false);
  }

  return (
    <input
      id={id}
      name={name}
      type="search"
      autoComplete="off"
      /*
        Falls back whenever there is nothing typed out yet. The cycle
        deletes a phrase one letter at a time, so without this the
        placeholder reads Try "" for a beat between phrases — empty
        quotes, which looks like a bug rather than an animation.
      */
      placeholder={animate && text ? `Try "${text}"` : staticPlaceholder}
      onFocus={stop}
      onInput={stop}
      className={className}
    />
  );
}
