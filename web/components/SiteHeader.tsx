import { ChevronDown } from "lucide-react";
import Link from "next/link";
import { Suspense } from "react";
import { ZubiaLogo } from "@/components/brand/ZubiaLogo";
import { MegaNav } from "@/components/header/MegaNav";
import { MobileMenu } from "@/components/header/MobileMenu";
import { getSessionUser } from "@/lib/auth/session";
import { getMenus } from "@/lib/data/menus";

/*
  One header for every page, the map search included: browse links on
  the left, the logo in the middle, the owner's side on the right.
*/
const RIGHT_LINKS = [
  { href: "/account/listings", label: "Manage rentals" },
  { href: "/pricing", label: "Advertise" },
  { href: "/help", label: "Get help" },
];

const linkClass =
  "flex min-h-11 items-center rounded-lg px-3.5 text-base font-medium text-ink transition-colors hover:text-primary";

const drawerClass =
  "flex min-h-12 w-full items-center rounded-lg px-3 font-display text-lg font-semibold tracking-[-0.01em] text-ink hover:bg-primary-tint hover:text-primary";

/*
  The one part that depends on who is asking, so the one part that
  streams. Reading the session in the header itself would make every
  page on the site dynamic. The fallback is "Sign in", which is already
  right for most visitors.
*/
async function Account({ drawer = false }: { drawer?: boolean }) {
  const user = await getSessionUser();
  if (!user) return <SignIn drawer={drawer} />;
  if (drawer) {
    return (
      <Link href="/account" className={drawerClass}>
        My account
      </Link>
    );
  }

  const words = (user.fullName ?? user.email).trim().split(/\s+/);
  const initials = (words[0][0] + (words.length > 1 ? words[words.length - 1][0] : "")).toUpperCase();
  return (
    <Link
      href="/account"
      aria-label="My account"
      title="My account"
      className="ml-2 flex size-10 shrink-0 items-center justify-center rounded-full bg-primary-dark text-sm font-bold text-white transition-colors hover:bg-primary"
    >
      {initials}
    </Link>
  );
}

function SignIn({ drawer = false }: { drawer?: boolean }) {
  return (
    <Link href="/sign-in" className={drawer ? drawerClass : `${linkClass} whitespace-nowrap`}>
      Sign in
    </Link>
  );
}

export async function SiteHeader() {
  const menus = await getMenus();

  return (
    <header className="sticky top-0 z-30 shrink-0 border-b border-line bg-white">
      <div className="grid h-16 grid-cols-[1fr_auto_1fr] items-center px-3 sm:px-5">
        <div className="flex items-center">
          <MegaNav menus={menus} />

          <MobileMenu>
            {menus.map((menu) => (
              <details key={menu.label} name="drawer" className="group/item border-b border-line">
                <summary className={`${drawerClass} cursor-pointer list-none justify-between [&::-webkit-details-marker]:hidden`}>
                  {menu.label}
                  <ChevronDown className="size-5 text-subtle transition-transform group-open/item:rotate-180" />
                </summary>
                <div className="pb-3">
                  <Link href={menu.cta.href} className="flex min-h-11 items-center px-3 text-base font-bold text-primary">
                    {menu.cta.label}
                  </Link>
                  {menu.columns.map((column) => (
                    <div key={column.title} className="pt-2">
                      <p className="px-3 pb-1 text-sm font-bold text-ink">{column.title}</p>
                      {column.links.map((link) => (
                        <Link
                          key={link.label}
                          href={link.href}
                          prefetch={false}
                          className="flex min-h-11 items-center justify-between gap-3 rounded-lg px-3 text-base text-ink hover:bg-primary-tint"
                        >
                          {link.label}
                          {link.count !== undefined && (
                            <span className="text-sm tabular-nums text-subtle">{link.count}</span>
                          )}
                        </Link>
                      ))}
                    </div>
                  ))}
                </div>
              </details>
            ))}

            <div className="py-2">
              <Suspense fallback={<SignIn drawer />}>
                <Account drawer />
              </Suspense>
              <Link href="/saved" className={drawerClass}>
                Saved homes
              </Link>
              {RIGHT_LINKS.map((link) => (
                <Link key={link.label} href={link.href} className={drawerClass}>
                  {link.label}
                </Link>
              ))}
            </div>

            {/* The action lives at the bottom, where a thumb is. */}
            <Link
              href="/pricing"
              className="mt-auto flex min-h-12 shrink-0 items-center justify-center rounded-lg bg-action px-4 font-display text-lg font-black tracking-[-0.02em] text-ink transition-colors hover:bg-action-dark hover:text-white"
            >
              List a property
            </Link>
          </MobileMenu>
        </div>

        <Link href="/" aria-label="Zubia home" className="flex items-center">
          <ZubiaLogo markClassName="size-10" wordClassName="text-[22px]" />
        </Link>

        <div className="flex items-center justify-end">
          <nav aria-label="Account" className="hidden items-center xl:flex">
            <Link href="/saved" className={`${linkClass} whitespace-nowrap`}>
              Saved
            </Link>
            {RIGHT_LINKS.map((link) => (
              <Link key={link.label} href={link.href} className={`${linkClass} whitespace-nowrap`}>
                {link.label}
              </Link>
            ))}
            <Suspense fallback={<SignIn />}>
              <Account />
            </Suspense>
          </nav>
          {/* Ink on amber, not white: white measures 3.46:1 and fails. */}
          <Link
            href="/pricing"
            className="flex min-h-11 items-center rounded-lg bg-action px-4 font-display text-lg font-black tracking-[-0.02em] text-ink transition-colors hover:bg-action-dark hover:text-white xl:hidden"
          >
            List
          </Link>
        </div>
      </div>
    </header>
  );
}
