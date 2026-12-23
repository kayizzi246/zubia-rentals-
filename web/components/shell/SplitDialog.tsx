"use client";

import { X } from "lucide-react";
import { Dialog, DialogClose, DialogContent } from "@/components/ui/dialog";

/*
  The shape every dialog on the site uses.

  Two panels: the case on the left, the work on the right. The left
  says what this is and why it is worth finishing — a modal that opens
  with nothing but a form gives somebody no reason to fill it in, and
  the reason they clicked is already two scrolls up the page behind
  the overlay.

  The left panel is hidden below lg. On a phone it would push the
  fields below the fold, and a reason you have to scroll past is worse
  than no reason at all.

  p-0 on the content because the panels own their own padding, and the
  gradient has to reach the edge or the corner radius shows white
  through it.
*/
export function SplitDialog({
  open,
  onOpenChange,
  aside,
  children,
  label,
}: {
  open: boolean;
  onOpenChange: (v: boolean) => void;
  aside: React.ReactNode;
  children: React.ReactNode;
  /** For screen readers, since the visible title lives in `children`. */
  label: string;
}) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent
        showCloseButton={false}
        aria-label={label}
        /*
          Closing is a decision, not an accident.

          A click on the backdrop used to throw away however many steps
          somebody had filled in, with no warning and nothing to undo
          it. On a signup flow that is the difference between a dropped
          customer and a finished one, so the backdrop no longer
          dismisses: the X does.

          Escape is blocked too, by decision. WAI-ARIA expects Escape
          to close a modal, so this is a departure and worth knowing
          about rather than discovering.

          What stops it being a keyboard trap is the X. Radix keeps
          focus inside the dialog, the X is a real button at the top
          of the tab order, and it carries an accessible name — so a
          keyboard user tabs to it and presses Enter. Verified by
          test, not assumed. If the X is ever replaced with something
          unfocusable, this preventDefault has to go with it.
        */
        onInteractOutside={(e) => e.preventDefault()}
        onEscapeKeyDown={(e) => e.preventDefault()}
        className="max-h-[94dvh] w-[calc(100%-1.5rem)] max-w-5xl overflow-hidden rounded-2xl p-0 sm:max-w-5xl"
      >
        <div className="grid max-h-[94dvh] lg:grid-cols-[minmax(0,0.95fr)_minmax(0,1.05fr)]">
          <div className="hidden bg-gradient-to-br from-primary-dark via-primary to-primary-dark p-10 lg:block">
            {aside}
          </div>

          <div className="relative overflow-y-auto bg-white p-6 sm:p-10">
            {/* Inside the scrolling panel, not floating over it, so it
                cannot sit on top of the content it scrolls past. */}
            <DialogClose
              aria-label="Close"
              className="absolute right-4 top-4 flex size-9 items-center justify-center rounded-full text-subtle transition-colors hover:bg-surface hover:text-ink"
            >
              <X className="size-4" aria-hidden="true" />
            </DialogClose>
            {children}
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}

/** The left-hand case: a badge, a promise, and what you get. */
export function DialogAside({
  badge,
  title,
  subtitle,
  points,
  footer,
}: {
  badge: string;
  title: string;
  subtitle: string;
  points: { icon: React.ComponentType<{ className?: string }>; title: string; body: string }[];
  footer?: React.ReactNode;
}) {
  return (
    <div className="flex h-full flex-col">
      <span className="inline-flex w-fit items-center gap-2 rounded-full bg-white/15 px-3 py-1.5 text-[11px] font-bold uppercase tracking-[0.1em] text-white">
        <span className="size-1.5 rounded-full bg-action" aria-hidden="true" />
        {badge}
      </span>

      <p className="mt-6 font-display text-[30px] font-black leading-[1.1] tracking-[-0.02em] text-white">
        {title}
      </p>
      <p className="mt-2.5 text-[14.5px] leading-relaxed text-white/80">{subtitle}</p>

      <ul className="mt-6 space-y-2.5">
        {points.map((p) => (
          <li
            key={p.title}
            className="flex gap-3.5 rounded-xl bg-white/10 p-4 ring-1 ring-inset ring-white/10"
          >
            <span className="flex size-9 shrink-0 items-center justify-center rounded-lg bg-white/15 text-white">
              <p.icon className="size-[18px]" />
            </span>
            <span className="min-w-0">
              <span className="block text-[14.5px] font-bold text-white">{p.title}</span>
              <span className="mt-0.5 block text-[13px] leading-relaxed text-white/75">
                {p.body}
              </span>
            </span>
          </li>
        ))}
      </ul>

      {footer && (
        <div className="mt-auto pt-6 text-[12px] text-white/70">{footer}</div>
      )}
    </div>
  );
}
