/*
  Property icons behind the hero.

  Flat colour reads as solid and a little empty; a few large outlines
  give the band some depth without putting a photograph back — which
  is what the hero deliberately stopped using, because a scrim heavy
  enough for readable white text hides the photo it darkens.

  Rules this has to keep:

  - It never affects the text. White on primary-dark measures 9.28:1,
    and these sit at 6% white on the same green, so the headline reads
    against the band itself and the icons only lighten it a fraction.
  - aria-hidden and pointer-events-none: a screen reader should not
    meet five nameless shapes before the headline, and a stray click
    on the band should not land on an SVG.
  - Inline, not an image. It is a handful of paths; a request for a
    decorative background is a request the first visitor waits on.
  - preserveAspectRatio="xMidYMid slice" so the shapes crop rather
    than squash on a phone.
*/
export function HeroBackdrop() {
  return (
    <svg
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 size-full"
      viewBox="0 0 1200 400"
      preserveAspectRatio="xMidYMid slice"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <g className="text-white" opacity="0.06">
        {/* House, far left, mostly cropped away on a phone. */}
        <g transform="translate(40 210) scale(5.2)">
          <path d="M3 10.5 12 3l9 7.5" />
          <path d="M5 9.5V21h14V9.5" />
          <path d="M10 21v-6h4v6" />
        </g>

        {/* Key, upper middle. */}
        <g transform="translate(430 40) scale(3.6)">
          <circle cx="7.5" cy="15.5" r="4.5" />
          <path d="M10.8 12.2 21 2" />
          <path d="m16 7 3 3" />
        </g>

        {/* Map pin, right of centre. */}
        <g transform="translate(760 180) scale(4.4)">
          <path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z" />
          <circle cx="12" cy="10" r="3" />
        </g>

        {/* Plot boundary — land is a third of what Zubia lists, and a
            fenced corner plot is what that looks like here. */}
        <g transform="translate(1010 60) scale(4.8)">
          <path d="M3 5h18v14H3z" />
          <path d="M3 10h18M9 5v14" />
        </g>

        {/* Keys/door handle shape, low right, mostly off-canvas. */}
        <g transform="translate(600 300) scale(4)">
          <path d="M4 20V8l8-5 8 5v12" />
          <path d="M9 20v-7h6v7" />
        </g>
      </g>
    </svg>
  );
}
