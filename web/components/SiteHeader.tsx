import Link from "next/link";
import { Suspense } from "react";
import { ZubiaLogo } from "@/components/brand/ZubiaLogo";
import { getSessionUser } from "@/lib/auth/session";

const LEFT_LINKS = [
  { href: "/search?type=buy", label: "Buy" },
  { href: "/search?type=rent", label: "Rent" },
  { href: "/search?type=land", label: "Land" },
  { href: "/agents", label: "Find an agent" },
];

const RIGHT_LINKS = [
  { href: "/pricing", label: "For agents" },
  { href: "/saved", label: "Saved homes" },
];

/*
  The last link depends on who is asking, and that is why it streams.

  It used to say "Sign in" to everybody, signed in or not, so signing
  in changed nothing you could see anywhere except /account — which
  there was then no link to. People re-signed in, doubted it had
  worked, and never found their own listings.

  Reading the session in the header itself made every page on the site
  dynamic, because the header is on every page: /listing/[id] stopped
  prerendering entirely. On the connections this codebase works hard
  to protect, that is a real cost for one word.

  So only this link waits. The rest of the header prerenders, and the
  fallback is "Sign in" because most visitors are not signed in — the
  common case renders immediately and is already correct.
*/
async function AccountLink() {
  const user = await getSessionUser();
  return (
    <Link
      href={user ? "/account" : "/sign-in"}
      className={linkClass}
    >
      {user ? "My account" : "Sign in"}
    </Link>
  );
}

function SignInFallback() {
  return (
    <Link href="/sign-in" className={linkClass}>
      Sign in
    </Link>
  );
}

/*
  Bolder and tighter than before, with the hover drawn as a filled pill
  rather than a colour change on the word.

  At medium weight these read as body copy that happens to be clickable;
  the eye skims past them to the logo. Semibold with tightened tracking
  makes them register as the navigation, and the pill gives the pointer
  a target with edges instead of three letters to aim at.
*/
/*
  Set in Geist at 900, not in the body face.

  Host Grotesk carries the body copy, and its weight axis stops at
  800 — asking it for 900 does not fail loudly, it just clamps and
  renders 800, so the nav would have looked unchanged. Geist is loaded
  across the full 100–900 range and is already the heading face, which
  is where navigation belongs anyway: it is chrome, not prose.

  Semibold, 600. It ran at 900 for a while, which read as a headline
  sitting in the chrome rather than as navigation.

  Tracking relaxes to -0.01em with it. The tighter -0.02em was
  compensating for the width that heavy letterforms gain; at 600 the
  letters are already narrower, and keeping the tight setting would
  leave the words looking cramped instead of solid.

  At 16px/900 the full row — four links, the logo, three more links
  and the button — measures about 1040px. That is wider than the lg
  breakpoint it used to appear at, so the desktop nav now starts at
  xl and tablets between 1024 and 1280 get the menu button instead.
  Overflowing navigation is worse than collapsed navigation.
*/
const linkClass =
  "flex min-h-11 items-center rounded-lg px-4 font-display text-[16px] font-semibold tracking-[-0.01em] text-ink transition-colors hover:bg-primary-tint hover:text-primary";

export function SiteHeader() {
  return (
    <header className="sticky top-0 z-30 border-b border-line bg-white">
      <div className="mx-auto grid h-16 max-w-[1500px] grid-cols-[1fr_auto_1fr] items-center px-4 sm:px-6 lg:px-8">
        {/* Left: main links on desktop, menu button on phones. */}
        <div className="flex items-center">
          <nav aria-label="Browse" className="hidden items-center xl:flex">
            {LEFT_LINKS.map((link) => (
              <Link key={link.label} href={link.href} className={linkClass}>
                {link.label}
              </Link>
            ))}
          </nav>

          {/* <details> opens without JavaScript, so it works on slow phones. */}
          <details className="group relative xl:hidden">
            <summary
              aria-label="Menu"
              className="flex size-11 cursor-pointer list-none items-center justify-center rounded-lg hover:bg-surface [&::-webkit-details-marker]:hidden"
            >
              <svg viewBox="0 0 24 24" className="size-6" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                <path d="M4 7h16M4 12h16M4 17h16" />
              </svg>
            </summary>
            <nav
              aria-label="Menu"
              className="absolute left-0 top-12 w-64 rounded-card border border-line bg-white p-2 shadow-xl"
            >
              {[...LEFT_LINKS, ...RIGHT_LINKS].map((link) => (
                <Link key={link.label} href={link.href} className={`${linkClass} w-full`}>
                  {link.label}
                </Link>
              ))}
              <Suspense fallback={<SignInFallback />}>
                <AccountLink />
              </Suspense>
            </nav>
          </details>
        </div>

        <Link href="/" aria-label="Zubia home" className="flex items-center">
          <ZubiaLogo markClassName="size-9" wordClassName="text-[23px]" />
        </Link>

        <div className="flex items-center justify-end gap-1">
          <nav aria-label="Account" className="hidden items-center xl:flex">
            {RIGHT_LINKS.map((link) => (
              <Link key={link.label} href={link.href} className={linkClass}>
                {link.label}
              </Link>
            ))}
            <Suspense fallback={<SignInFallback />}>
              <AccountLink />
            </Suspense>
          </nav>
          {/*
            Amber, not blue. This is the only action in the header, and
            the rule for the whole palette is that amber means "press
            this". In blue it was the same colour as the three links
            beside it and read as a fourth link.

            Ink text, not white: white on this amber measures 3.46:1 and
            fails.
          */}
          <Link
            href="/pricing"
            className="ml-2 flex min-h-11 items-center rounded-lg bg-action px-5 font-display text-[15px] font-black tracking-[-0.02em] text-ink transition-colors hover:bg-action-dark hover:text-white"
          >
            <span className="hidden sm:inline">List a property</span>
            <span className="sm:hidden">List</span>
          </Link>
        </div>
      </div>
    </header>
  );
}
