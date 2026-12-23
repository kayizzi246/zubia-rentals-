import Link from "next/link";
import { ZubiaLogo } from "@/components/brand/ZubiaLogo";

/*
  The two-column shell: work on the left, context on the right.

  The right panel is not decoration. On a form of any length the
  question "what am I actually making here?" is the one people cannot
  answer, and answering it beside the fields is worth more than
  answering it after submit. So the panel shows the thing being built,
  or what the account is for — never a stock photograph.

  It disappears below lg, and the left column simply becomes the page.
  A preview is a luxury of a wide screen; on a phone the fields are
  the whole job and anything beside them is in the way.

  The gradient is primary-dark into primary at an angle, so the panel
  reads as one surface rather than a flat block, and white sits on the
  darker end where it measures 10.97:1.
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
    <div className="flex min-h-[calc(100dvh-4rem)] flex-1 flex-col lg:flex-row">
      <div className="flex w-full flex-col px-5 py-8 lg:w-1/2 lg:px-12 lg:py-10">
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

        <p className="flex flex-wrap items-center gap-x-3 gap-y-1 text-[12.5px] text-subtle">
          <Link href="/terms" className="hover:text-ink hover:underline">
            Terms and conditions
          </Link>
          <span aria-hidden="true">•</span>
          <Link href="/privacy" className="hover:text-ink hover:underline">
            Privacy notice
          </Link>
        </p>
      </div>

      <div className="hidden bg-gradient-to-br from-primary-dark via-primary to-primary-dark lg:flex lg:w-1/2 lg:items-center lg:justify-center lg:p-12">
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
          className="inline-flex items-center gap-1.5 text-[13.5px] font-semibold text-ink hover:text-primary"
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
        <span className="shrink-0 text-[13px] font-semibold text-subtle">
          {step} of {total}
        </span>
      )}
    </div>
  );
}
