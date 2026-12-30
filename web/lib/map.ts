import L from "leaflet";
import { MAP_ATTRIBUTION, mapTileUrl, type MapLook } from "@/lib/mapStyle";

/*
  Shared Leaflet settings for every map on the site.

  This module imports Leaflet, which touches `window`, so it can only be
  reached from code that runs in the browser. Anything server-rendered
  that needs the look imports from lib/mapStyle.ts instead.

  Mapbox is free up to a monthly number of tile requests. Everything
  here is set so that a visit uses as few of them as it can.
*/

/** Uganda and a margin around it. Nothing outside is ever requested. */
const BOUNDS = L.latLngBounds([-4.5, 26], [7.5, 38.5]);

const MIN_ZOOM = 7;
const MAX_ZOOM = 18;

function tileLayer(look: MapLook) {
  // The photo is soft at any size; only the streets need the sharp tile.
  const saveData = (navigator as { connection?: { saveData?: boolean } }).connection?.saveData;
  const sharp = look === "streets" && L.Browser.retina && !saveData;
  const layer = L.tileLayer(mapTileUrl(look, sharp), {
    tileSize: 512,
    zoomOffset: -1,
    minZoom: MIN_ZOOM,
    maxZoom: MAX_ZOOM,
    bounds: BOUNDS,
    // Load once the map stops, and not at every zoom level on the way.
    updateWhenIdle: true,
    updateWhenZooming: false,
    keepBuffer: 1,
  });

  if (look === "streets") {
    const retried = new WeakSet<HTMLImageElement>();
    layer.on("tileerror", ({ tile, coords }) => {
      const img = tile as HTMLImageElement;
      if (retried.has(img)) return;
      retried.add(img);
      // coords.z is the map's zoom; the 512px tile is one step behind.
      img.src = L.Util.template(mapTileUrl("backup", sharp), {
        x: coords.x,
        y: coords.y,
        z: coords.z - 1,
      });
    });
  }
  return layer;
}

/** Adds the map picture and its credit. Returns the streets/satellite switch. */
export function addBaseTiles(map: L.Map): (look: MapLook) => void {
  map.setMinZoom(MIN_ZOOM);
  map.setMaxZoom(MAX_ZOOM);
  map.setMaxBounds(BOUNDS);

  let layer = tileLayer("streets").addTo(map);
  let current: MapLook = "streets";
  addCredit(map);

  return (look) => {
    if (look === current) return;
    current = look;
    layer.remove();
    layer = tileLayer(look).addTo(map);
  };
}

function addCredit(map: L.Map) {
  /*
    The credit goes behind an "i", with the Mapbox logo opposite.

    Neither can be deleted: both are conditions of using the map. The
    default bar of text goes, a 26px "i" takes its place, and pressing it
    shows the credit as real links. The site footer repeats it, but
    /search has no footer, so this control has to carry it alone.

    Built as Leaflet controls rather than absolutely positioned divs, so
    they keep the map's own stacking and pointer handling.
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

  const Logo = L.Control.extend({
    options: { position: "bottomleft" as L.ControlPosition },

    onAdd() {
      const link = L.DomUtil.create("a", "zb-mapbox");
      link.href = "https://www.mapbox.com/";
      link.target = "_blank";
      link.rel = "noreferrer";
      link.setAttribute("aria-label", "Mapbox");
      return link;
    },
  });

  new Logo().addTo(map);
}
