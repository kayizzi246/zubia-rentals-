import Image from "next/image";

/*
  The opening band of every information page.

  Home opened on a photograph and everything behind the footer links
  opened on a small black heading over nothing, so following a link from
  one to the other felt like leaving the site. This is the home hero at a
  third of the height: the same kind of picture, the same ink-green wash,
  the same white title.

  The wash is heaviest on the left, under the words, and never lighter
  than ink/70 there, so the title reads whatever the photo is doing.
*/
export function PageHero({
  title,
  intro,
  photo = "/sample/photos/area-1.webp",
  width = "max-w-6xl",
  overlap = false,
  children,
}: {
  title: string;
  intro?: string;
  photo?: string;
  /** Matches the column below it, so the title lines up with the content. */
  width?: string;
  /** Leaves room for the first card to ride up over the band. */
  overlap?: boolean;
  children?: React.ReactNode;
}) {
  return (
    <section className="relative isolate overflow-hidden bg-ink">
      <Image
        src={photo}
        alt=""
        fill
        priority
        sizes="100vw"
        quality={75}
        className="-z-20 object-cover object-center"
      />
      <div
        aria-hidden="true"
        className="absolute inset-0 -z-10 bg-gradient-to-r from-ink/95 via-primary-dark/85 to-primary-dark/45"
      />
      <div
        className={`mx-auto w-full ${width} px-4 pt-10 sm:px-6 md:pt-14 lg:px-8 ${
          overlap ? "pb-20 md:pb-24" : "pb-10 md:pb-12"
        }`}
      >
        <h1 className="font-display text-4xl font-black leading-[1.05] tracking-[-0.03em] text-white md:text-5xl">
          {title}
        </h1>
        {intro && (
          <p className="mt-3 max-w-2xl text-lg leading-relaxed text-white/90">
            {intro}
          </p>
        )}
        {children}
      </div>
    </section>
  );
}
