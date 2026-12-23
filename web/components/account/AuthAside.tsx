import { BadgeCheck, Infinity as InfinityIcon, ShieldCheck } from "lucide-react";

/*
  What an account is for, on the sign-in page's right panel.

  Every line here is something the code actually does today. That
  matters more than usual on this page: the sign-in page used to
  promise "keep your saved homes", which signing in does not do, and
  the first promise a property site makes about accounts is a bad one
  to break in a market where people are already wary of scams.

  So: the trial is real and granted at signup, the quota during it is
  real, and the review step is real. Leads and the verified badge are
  deliberately absent — neither is reachable yet.
*/
const POINTS = [
  {
    icon: BadgeCheck,
    title: "14 days of Agent Pro, free",
    body: "Starts the moment you sign up. No card, nothing to cancel.",
  },
  {
    icon: InfinityIcon,
    title: "List as much as you like while it runs",
    body: "No cap on listings during the trial.",
  },
  {
    icon: ShieldCheck,
    title: "Every listing is checked",
    body: "Zubia reviews each one before buyers see it, which is why they trust what they find.",
  },
];

export function AuthAside() {
  return (
    <div className="w-full max-w-sm">
      <p className="font-display text-[24px] font-black leading-tight tracking-[-0.02em] text-white">
        List your property on Zubia
      </p>

      <ul className="mt-7 space-y-5">
        {POINTS.map((p) => (
          <li key={p.title} className="flex gap-3.5">
            <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-white/15 text-white">
              <p.icon className="size-[18px]" aria-hidden="true" />
            </span>
            <span>
              <span className="block text-[14.5px] font-bold text-white">
                {p.title}
              </span>
              <span className="mt-0.5 block text-[13.5px] leading-relaxed text-white/80">
                {p.body}
              </span>
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}
