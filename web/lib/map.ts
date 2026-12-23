import L from "leaflet";
import { MAP_ATTRIBUTION, MAP_TILE_URL } from "@/lib/mapStyle";

/*
  Shared Leaflet settings for every map on the site.

  This module imports Leaflet, which touches `window`, so it can only be
  reached from code that runs in the browser. Anything server-rendered
  that needs the look — the loading fallback, the container's backdrop —
  imports from lib/mapStyle.ts instead, which has no Leaflet in it.
*/

export function addBaseTiles(map: L.Map) {
  L.tileLayer(MAP_TILE_URL, {
    attribution: MAP_ATTRIBUTION,
    maxZoom: 19,
  }).addTo(map);

  /*
    The credit goes behind an "i", the way Apple Maps and Mapbox do it.

    It cannot simply be deleted. OpenStreetMap data is ODbL and
    attribution is a condition of using it, so a map with no credit
    anywhere is a licence breach rather than a clean design. But
    nothing in the licence says it has to be a bar of text printed
    across the corner of every map: OSM's own guidance accepts the
    credit behind a clearly marked control where space is tight, which
    on a phone-sized map it always is.

    So: the default bar goes, a 26px "i" takes its place, and pressing
    it shows the credit as a real link to the copyright page. The same
    credit also sits in the site footer, so it is findable without
    pressing anything - though not on /search, which is full-bleed map
    and has no footer at all. That page is exactly why this control has
    to carry the credit itself rather than lean on the footer.

    Built as a Leaflet control rather than an absolutely positioned
    div, so it keeps the map's own stacking and pointer handling and
    cannot end up under a tile or swallow a drag.
  */
  map.attributionControl.remove();

  const Credit = L.Control.extend({
    options: { position: "bottomright" as L.ControlPosition },

    onAdd() {
      const wrap = L.DomUtil.create("div", "zb-credit");

      const panel = L.DomUtil.create("div", "zb-credit__panel", wrap);
      panel.innerHTML = MAP_ATTRIBUTION;
      panel.hidden = true;

      const button = L.DomUtil.create("button", "zb-credit__btn", wrap);
      button.type = "button";
      button.textContent = "i";
      button.setAttribute("aria-label", "Map data credit");
      button.setAttribute("aria-expanded", "false");

      // Without this a press on the control pans the map underneath,
      // and a scroll over it zooms.
      L.DomEvent.disableClickPropagation(wrap);
      L.DomEvent.disableScrollPropagation(wrap);

      L.DomEvent.on(button, "click", () => {
        const open = panel.hidden;
        panel.hidden = !open;
        button.setAttribute("aria-expanded", String(open));
      });

      return wrap;
    },
  });

  new Credit().addTo(map);
}
