/** Shared layout for text pages (About, Help, Terms, Privacy). */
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
    <main className="mx-auto w-full max-w-3xl flex-1 px-4 sm:px-6 lg:px-8 py-10">
      <h1 className="page-title">{title}</h1>
      {intro && <p className="mt-3 text-lg text-subtle">{intro}</p>}
      {note && <p className="mt-4 rounded-lg border border-warning/40 bg-warning-tint px-4 py-3 text-sm text-ink">{note}</p>}
      <div className="mt-6 rounded-card bg-white p-5 shadow-card space-y-4 md:p-8 [&>h2:first-child]:mt-0 leading-relaxed text-ink [&_a]:font-semibold [&_a]:text-primary [&_a:hover]:underline [&_h2]:mt-10 [&_h2]:font-display [&_h2]:text-2xl [&_h2]:font-bold [&_h3]:mt-6 [&_h3]:font-semibold [&_li]:ml-5 [&_li]:list-disc [&_li]:pl-1 [&_ul]:space-y-1.5">
        {children}
      </div>
    </main>
  );
}
