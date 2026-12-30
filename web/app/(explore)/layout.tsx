import { SiteHeader } from "@/components/SiteHeader";

/*
  The map search fills the window: the site header, then the map and the
  list, each scrolling on its own. No footer.

  isolate keeps the layers inside the page (the map's go up to 700)
  under the header's menus.
*/
export default function ExploreLayout({ children }: LayoutProps<"/">) {
  return (
    <div className="flex h-dvh flex-col overflow-hidden">
      <SiteHeader />
      <div className="isolate flex min-h-0 min-w-0 flex-1 flex-col">{children}</div>
    </div>
  );
}
