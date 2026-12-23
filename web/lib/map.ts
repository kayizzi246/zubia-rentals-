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
    Drop the "Leaflet |" prefix, keep the OpenStreetMap credit.

    These are two different things wearing one bar. Leaflet puts its
    own name there by default as a courtesy to itself - its licence
    does not ask for it, and no map on the web is expected to carry
    it. The OpenStreetMap credit is not a courtesy: the map data is
    ODbL, and using it without attribution is a licence breach, not an
    untidy corner. So the first half goes and the second stays, in
    smaller, quieter type (see globals.css).

    setPrefix(false) rather than setPrefix("") - an empty string still
    leaves Leaflet drawing the " | " separator before the credit.
  */
  map.attributionControl.setPrefix(false);
}
