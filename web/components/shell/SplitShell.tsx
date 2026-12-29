import Image from "next/image";
import Link from "next/link";
import { ZubiaLogo } from "@/components/brand/ZubiaLogo";

/*
  The two-column shell: work on the left, context on the right.

  The right panel is not decoration. On a form of any length the
  question "what am I actually making here?" is the one people cannot
  answer, and answering it beside the fields is worth more than
  answering it after submit. So the panel always says it in words; the
  photo behind them is a real street here, faint enough to stay behind.

  It disappears below lg, and the left column simply becomes the page.
  A preview is a luxury of a wide screen; on a phone the fields are
  the whole job and anything beside them is in the way.

  The green over the photo never drops below 80%, so white text reads
  on it wherever it falls.
*/
export function SplitShell({
  children,
  aside,
}: {
  children: React.ReactNode;
  /** The right-hand panel. Omitted, the right side is plain colour. */
  aside?: React.ReactNode;
}) {
  return (
    <div className="flex min-h-dvh flex-1 flex-col bg-white lg:flex-row">
      <div className="flex w-full flex-col bg-white px-5 py-8 lg:w-1/2 lg:px-12 lg:py-10">
        <Link href="/" aria-label="Zubia home" className="inline-flex w-fit">
          <ZubiaLogo markClassName="size-9" wordClassName="text-[22px]" />
        </Link>

        {/* Centred in the column, not pinned to the top: a short form
            marooned under a logo looks unfinished. */}
        {/* justify-center as well as items-center: the column is half
            a wide screen, and a form pinned to its left edge sits oddly
            far from the panel it belongs with. */}
        <div className="flex flex-1 items-center justify-center py-10">
          <div className="w-full max-w-md">{children}</div>
        </div>

        <p className="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-subtle">
          <Link href="/terms" className="hover:text-ink hover:underline">
            Terms and conditions
          </Link>
          <span aria-hidden="true">•</span>
          <Link href="/privacy" className="hover:text-ink hover:underline">
            Privacy notice
          </Link>
        </p>
      </div>

      <div className="relative isolate hidden overflow-hidden bg-primary-dark lg:flex lg:w-1/2 lg:items-center lg:justify-center lg:p-12">
        <Image
          src="/sample/photos/area-2.webp"
          alt=""
          fill
          sizes="50vw"
          quality={75}
          className="-z-20 object-cover"
        />
        <div
          aria-hidden="true"
          className="absolute inset-0 -z-10 bg-gradient-to-br from-primary-dark/95 via-primary-dark/85 to-primary/80"
        />
        {aside}
      </div>
    </div>
  );
}

/** The stepper above a wizard question. */
export function StepBar({
  step,
  total,
  onBack,
  showCount = true,
}: {
  step: number;
  total: number;
  /** Omitted on the first step, where there is nowhere to go back to. */
  onBack?: () => void;
  /** Off where the caller already prints "Step 2 of 4" above the bar. */
  showCount?: boolean;
}) {
  return (
    <div className="flex items-center gap-4">
      {onBack ? (
        <button
          type="button"
          onClick={onBack}
          className="inline-flex items-center gap-1.5 text-sm font-semibold text-ink hover:text-primary"
        >
          <span aria-hidden="true">&larr;</span> Back
        </button>
      ) : (
        <span className="w-[58px]" aria-hidden="true" />
      )}

      {/* Segments, not a bar: it shows how many steps remain, which a
          continuous bar only implies. */}
      <ol className="flex flex-1 gap-1.5" aria-label={`Step ${step} of ${total}`}>
        {Array.from({ length: total }, (_, i) => (
          <li
            key={i}
            aria-current={i + 1 === step ? "step" : undefined}
            className={`h-1.5 flex-1 rounded-full ${
              i + 1 <= step ? "bg-primary" : "bg-line"
            }`}
          />
        ))}
      </ol>

      {showCount && (
        <span className="shrink-0 text-sm font-semibold text-subtle">
          {step} of {total}
        </span>
      )}
    </div>
  );
}
