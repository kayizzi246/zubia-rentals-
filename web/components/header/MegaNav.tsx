"use client";

import { ArrowRight, ChevronDown } from "lucide-react";
import Image from "next/image";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import type { Menu } from "@/lib/data/menus";

/** Long enough that crossing the header on the way elsewhere opens nothing. */
const OPEN_MS = 120;
/** Long enough to forgive a pointer that slips off the edge for a moment. */
const CLOSE_MS = 220;

/*
  The main links, each with a panel under it.

  The word is still a plain link: a click goes to the page, and it works
  before any script has loaded. Hovering with a mouse opens the panel.
  A finger never opens it, because on a touch screen the first tap would
  be spent on the menu instead of the page.

  From the keyboard, each word is followed by a small arrow button that
  shows when it has focus. Escape closes.

  The panels are in the page from the start, closed, so search engines
  can follow the links in them. Only the photo waits for the first open.
*/
export function MegaNav({ menus }: { menus: Menu[] }) {
  const [open, setOpen] = useState<string | null>(null);
  const [seen, setSeen] = useState<string[]>([]);
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const nav = useRef<HTMLElement>(null);

  function show(label: string | null) {
    clearTimeout(timer.current);
    setOpen(label);
    if (label) setSeen((s) => (s.includes(label) ? s : [...s, label]));
  }

  function later(label: string | null, ms: number) {
    clearTimeout(timer.current);
    timer.current = setTimeout(() => show(label), ms);
  }

  useEffect(() => () => clearTimeout(timer.current), []);

  useEffect(() => {
    if (!open) return;
    function onKey(e: KeyboardEvent) {
      if (e.key !== "Escape") return;
      // Focus must not be left on a link that has just been hidden.
      const panel = nav.current?.querySelector(`[data-panel="${open}"]`);
      if (panel?.contains(document.activeElement)) {
        nav.current?.querySelector<HTMLElement>(`[data-toggle="${open}"]`)?.focus();
      }
      show(null);
    }
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [open]);

  return (
    <nav
      ref={nav}
      aria-label="Browse"
      className="hidden items-center xl:flex"
      onPointerLeave={(e) => e.pointerType === "mouse" && later(null, CLOSE_MS)}
      onBlur={(e) => {
        if (e.relatedTarget && !e.currentTarget.contains(e.relatedTarget)) show(null);
      }}
      onClick={(e) => {
        if ((e.target as HTMLElement).closest("a")) show(null);
      }}
    >
      {menus.map((menu) => {
        const isOpen = open === menu.label;
        const id = `menu-${menu.label.toLowerCase().replaceAll(" ", "-")}`;
        return (
          <div key={menu.label}>
            <div
              className="flex h-16 items-center"
              onPointerEnter={(e) => e.pointerType === "mouse" && later(menu.label, OPEN_MS)}
            >
              <Link
                href={menu.href}
                className={`relative flex h-full items-center px-3.5 text-base font-medium transition-colors after:absolute after:inset-x-3.5 after:bottom-0 after:h-[3px] after:rounded-t-full after:bg-primary after:transition-opacity ${
                  isOpen ? "text-primary after:opacity-100" : "text-ink after:opacity-0 hover:text-primary"
                }`}
              >
                {menu.label}
              </Link>
              <button
                type="button"
                data-toggle={menu.label}
                aria-expanded={isOpen}
                aria-controls={id}
                aria-label={`${menu.label} menu`}
                onClick={() => show(isOpen ? null : menu.label)}
                className="sr-only focus-visible:not-sr-only focus-visible:flex focus-visible:size-8 focus-visible:items-center focus-visible:justify-center focus-visible:rounded-md"
              >
                <ChevronDown className={`size-4 ${isOpen ? "rotate-180" : ""}`} />
              </button>
            </div>

            <div
              id={id}
              data-panel={menu.label}
              onPointerEnter={() => clearTimeout(timer.current)}
              className={`absolute inset-x-0 top-full z-10 max-h-[calc(100dvh-4rem)] overflow-y-auto border-b border-line bg-white shadow-[0_24px_40px_-20px_rgb(16_41_31/0.35)] transition-[opacity,visibility] duration-150 motion-reduce:transition-none ${
                isOpen ? "visible opacity-100" : "invisible opacity-0"
              }`}
            >
              <Panel menu={menu} withPhoto={seen.includes(menu.label)} />
            </div>
          </div>
        );
      })}

      {/* Quiets the page behind an open menu. */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-x-0 bottom-0 top-16 bg-ink/25 transition-opacity duration-150 ${
          open ? "opacity-100" : "opacity-0"
        }`}
      />
    </nav>
  );
}

function Panel({ menu, withPhoto }: { menu: Menu; withPhoto: boolean }) {
  return (
    <div className="mx-auto flex max-w-[1400px] gap-10 px-8 pb-7 pt-7">
      <div className="flex min-w-0 flex-1 flex-col">
        <div
          className="grid gap-x-8"
          style={{ gridTemplateColumns: `repeat(${menu.columns.length}, minmax(0, 1fr))` }}
        >
          {menu.columns.map((column) => (
            <div key={column.title} className="min-w-0">
              <p className="px-2 pb-2 text-sm font-bold text-ink">{column.title}</p>
              <ul>
                {column.links.map((link) => (
                  <li key={link.label}>
                    <Link
                      href={link.href}
                      prefetch={false}
                      className="group/link flex min-h-9 items-center gap-2 rounded-lg px-2 py-1 text-base text-ink transition-colors hover:bg-primary-tint hover:text-primary"
                    >
                      <span className="min-w-0 truncate">
                        {link.label}
                        {link.note && <span className="ml-1.5 text-sm text-subtle">{link.note}</span>}
                      </span>
                      {link.count !== undefined && (
                        <span className="ml-auto shrink-0 text-sm tabular-nums text-subtle group-hover/link:text-primary">
                          {link.count}
                        </span>
                      )}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>

        {menu.guides.length > 0 && (
          <div className="mt-auto flex flex-wrap items-center gap-x-6 gap-y-1 px-2 pt-6 text-sm">
            <span className="text-subtle">Good to know</span>
            {menu.guides.map((g) => (
              <Link key={g.label} href={g.href} prefetch={false} className="font-semibold text-primary hover:underline">
                {g.label}
              </Link>
            ))}
          </div>
        )}
      </div>

      <div className="flex w-72 shrink-0 flex-col">
        {menu.card && (
          <Link href={menu.card.href} prefetch={false} className="group/card block">
            <span className="relative block aspect-[16/10] overflow-hidden rounded-card bg-surface">
              {withPhoto && (
                <Image
                  src={menu.card.photo}
                  alt=""
                  fill
                  sizes="288px"
                  className="object-cover transition-transform duration-500 group-hover/card:scale-105 motion-reduce:transition-none"
                />
              )}
            </span>
            <span className="mt-3 block font-display text-xl font-black tracking-[-0.02em] text-ink">
              {menu.card.title}
            </span>
            <span className="block truncate text-sm text-subtle">{menu.card.note}</span>
          </Link>
        )}
        {menu.promo && (
          <div className="flex-1 rounded-card bg-primary-tint p-5">
            <p className="font-display text-xl font-black tracking-[-0.02em] text-ink">{menu.promo.title}</p>
            <p className="mt-1.5 text-sm leading-relaxed text-subtle">{menu.promo.note}</p>
          </div>
        )}
        <Link
          href={menu.cta.href}
          prefetch={false}
          className="mt-4 flex h-11 items-center justify-center gap-2 rounded-lg bg-primary text-base font-bold text-white transition-colors hover:bg-primary-dark"
        >
          {menu.cta.label}
          <ArrowRight className="size-4" />
        </Link>
      </div>
    </div>
  );
}
