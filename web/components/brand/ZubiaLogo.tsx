/*
  Zubia logo. The house mark is inline SVG so it stays crisp at every size and
  can be recoloured for dark backgrounds; the wordmark is live text in Geist
  (font-wordmark) so it scales and stays selectable.

  The original artwork lives in public/brand/zubia-logo.png.
*/

type Tone = "brand" | "light";

/*
  Two tones, because the mark is a shaded house: a lit roof face and a
  shadowed one. They have to be far enough apart in lightness or the
  two facets merge into one blob at 32px.

  Primary with primary-dark would be the obvious pairing and the wrong
  one: they are one step apart, and the two faces stop reading as
  separate planes at 32px. Primary against ink keeps the shading
  legible and stays inside the palette.

  The original pair was this green #1C771D with a flat blue #004BBB.
  The blue face is gone, so the mark no longer carries a hue that
  appears nowhere else on the site.

  The light tone is for dark backgrounds, where ink would disappear.
*/
const ROOF_LEFT = { brand: "#1C771D", light: "#9BD79C" };
const ROOF_RIGHT = { brand: "#10291F", light: "#FFFFFF" };
const WINDOW = { brand: "#1C771D", light: "#9BD79C" };

export function ZubiaMark({
  className = "size-7",
  tone = "brand",
}: {
  className?: string;
  tone?: Tone;
}) {
  return (
    <svg viewBox="0 0 64 64" className={className} aria-hidden="true">
      {/* chimney, drawn first so the right roof face overlaps it cleanly */}
      <path d="M44 16h8v24h-8z" fill={ROOF_RIGHT[tone]} />
      <path d="M32 8v15L16 40H2z" fill={ROOF_LEFT[tone]} />
      <path d="M32 8l30 32H48L32 23z" fill={ROOF_RIGHT[tone]} />
      <g fill={WINDOW[tone]}>
        <rect x="26.8" y="29.5" width="4.6" height="4.6" />
        <rect x="32.6" y="29.5" width="4.6" height="4.6" />
        <rect x="26.8" y="35.3" width="4.6" height="4.6" />
        <rect x="32.6" y="35.3" width="4.6" height="4.6" />
      </g>
    </svg>
  );
}

/*
  Full lockup: mark + "Zubia Rentals" wordmark, with the tagline shown only where
  there is room for it (the footer and the sign-in / setup screens).
*/
export function ZubiaLogo({
  className = "",
  markClassName = "size-10",
  wordClassName = "text-[24px]",
  tone = "brand",
  tagline = false,
}: {
  className?: string;
  markClassName?: string;
  wordClassName?: string;
  tone?: Tone;
  tagline?: boolean;
}) {
  return (
    <span className={`inline-flex items-center gap-2 ${className}`}>
      <ZubiaMark className={markClassName} tone={tone} />
      <span className="flex flex-col leading-none">
        <span
          /*
            900, matching the header nav.

            --font-wordmark is Geist, which is loaded across the full
            100-900 range, so this is a real 900 rather than a request
            that clamps. tracking-[-0.03em] is tighter than the
            tracking-tight it replaces: the heavier the cut, the more
            air sits between the letters, and a wordmark has to read
            as one object rather than five letters in a row.
          */
          className={`font-wordmark font-black tracking-[-0.03em] ${wordClassName} ${
            tone === "light" ? "text-white" : "text-ink"
          }`}
        >
          {/*
            Two weights, one word-space.

            "Zubia Rentals" set uniformly at 900 is a long dense block
            that fills the header and reads as two equal names. The
            second word drops to 600 so the eye still lands on Zubia,
            which is the name, while Rentals says what it is.

            Written as separate spans rather than one string so the
            weights differ; it is still one accessible name, because
            the spans sit inside one element with a plain space
            between them.
          */}
          Zubia <span className="font-semibold">Rentals</span>
        </span>
        {tagline && (
          <span
            className={`mt-1 text-[9px] font-medium uppercase tracking-[0.18em] ${
              tone === "light" ? "text-white/70" : "text-subtle"
            }`}
          >
            Real Estate Online Broker
          </span>
        )}
      </span>
    </span>
  );
}
