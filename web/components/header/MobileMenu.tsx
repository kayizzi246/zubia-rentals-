"use client";

/*
  The drawer on phones and tablets, built on <details>.

  <details> opens before any script has loaded and with scripting off,
  which on a slow connection is exactly when somebody taps the menu.
  The script adds one thing: following a link closes the drawer, because
  the header stays put when the page under it changes.

  The panel and backdrop start below the header, so the button stays
  visible and tappable to close it.
*/
export function MobileMenu({ children }: { children: React.ReactNode }) {
  return (
    <details
      className="group/menu xl:hidden"
      onClick={(e) => {
        if ((e.target as HTMLElement).closest("a")) e.currentTarget.open = false;
      }}
    >
      <summary
        aria-label="Menu"
        className="flex size-11 cursor-pointer list-none items-center justify-center rounded-lg text-ink transition-colors hover:bg-surface group-open/menu:bg-surface [&::-webkit-details-marker]:hidden"
      >
        {/* A cross when open: it says what it will do next. */}
        <svg viewBox="0 0 24 24" className="size-6" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
          <path d="M4 7h16M4 12h16M4 17h16" className="group-open/menu:hidden" />
          <path d="M6 6l12 12M18 6L6 18" className="hidden group-open/menu:block" />
        </svg>
      </summary>
      <div aria-hidden="true" className="fixed inset-x-0 bottom-0 top-16 z-40 bg-ink/40 backdrop-blur-[2px]" />
      <nav
        aria-label="Menu"
        className="fixed bottom-0 left-0 top-16 z-50 flex w-[86%] max-w-sm flex-col overflow-y-auto border-r border-line bg-white px-3 py-3 shadow-2xl"
      >
        {children}
      </nav>
    </details>
  );
}
