import { PageHero } from "@/components/PageHero";

/** How running text is set, wherever it appears. */
export const PROSE =
  "space-y-4 leading-relaxed text-ink [&>h2:first-child]:mt-0 [&_a]:font-semibold [&_a]:text-primary [&_a:hover]:underline [&_h2]:mt-10 [&_h2]:scroll-mt-24 [&_h2]:font-display [&_h2]:text-2xl [&_h2]:font-extrabold [&_h3]:mt-6 [&_h3]:font-semibold [&_li]:ml-5 [&_li]:list-disc [&_li]:pl-1 [&_ul]:space-y-1.5";

/** Shared layout for text pages (Terms, Privacy). */
export function TextPage({
  title,
  intro,
  note,
  children,
}: {
  title: string;
  intro?: string;
  /** Yellow notice under the title, e.g. "Draft". */
  note?: string;
  children: React.ReactNode;
}) {
  return (
    <main className="flex-1 pb-14">
      <PageHero title={title} intro={intro} width="max-w-4xl" overlap />
      <div className="mx-auto -mt-12 w-full max-w-4xl px-4 sm:px-6 lg:px-8">
        <div className="relative rounded-card bg-white p-5 shadow-card md:p-10">
          {note && (
            <p className="mb-7 rounded-lg border border-warning/40 bg-warning-tint px-4 py-3 text-sm text-ink">
              {note}
            </p>
          )}
          <div className={PROSE}>{children}</div>
        </div>
      </div>
    </main>
  );
}
