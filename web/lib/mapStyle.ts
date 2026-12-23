/*
  How the maps look — and deliberately free of any Leaflet import.

  Leaflet touches `window` the moment it is imported, so anything that
  pulls it in cannot be rendered on the server. The map component itself
  is loaded with `ssr: false` for that reason, but its loading fallback
  and the page around it are ordinary server-rendered React, and they
  still need the backdrop colour.

  So the plain values live here and lib/map.ts, which does import
  Leaflet, reads them from this file.

  Kept in step with the phone app's search.dart, which washes the same
  tiles out the same way.
*/

export type MapStyle = "muted" | "standard";

/**
 * The one line to change.
 *
 * `muted` is the default: a pale, low-contrast basemap, the look every
 * property portal uses. It replaced a dark basemap — inverting the
 * tiles gave a strong-looking map, but it fought the rest of the site,
 * which is white, and a night-time map under a daytime page reads as a
 * widget borrowed from somewhere else.
 */
export const MAP_STYLE: MapStyle = "muted";

/*
  OpenStreetMap's own tiles, for both styles.

  There is no second URL here any more. CARTO's light and dark basemaps
  were used until they began returning a single "API KEY REQUIRED"
  placeholder for every tile — the request still answers 200 with a
  valid PNG, which is exactly why a status check did not catch it. Every
  coordinate came back byte-identical.

  So the look is made here instead of fetched: the same OSM tiles,
  desaturated and lifted in the browser. No key, no second provider,
  and nothing to expire.

  TODO(maps): OSM's tiles are free and aimed at modest traffic. Before
  launch, move to a provider with a production free tier (MapTiler,
  Mapbox) or self-host, or they will be cut off.
*/
export const MAP_TILE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png";

/**
 * Credit for the tiles — a licence requirement, not decoration.
 *
 * OpenStreetMap only, now that no second party draws them. Filtering
 * someone's tiles in a browser does not make them a new work.
 */
export const MAP_ATTRIBUTION =
  '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors';

/**
 * What turns raw OSM into the pale basemap.
 *
 * Applied to Leaflet's tile pane only — see .zb-map--muted in
 * globals.css. Filtering the whole map would wash out the price pins
 * along with the streets.
 */
export const MAP_MUTED_CLASS = MAP_STYLE === "muted" ? "zb-map--muted" : "";

/**
 * What shows behind the tiles before they arrive.
 *
 * Close to the filtered land colour, so a tile that has not loaded is
 * a gap in the detail rather than a flash of a different map.
 */
export const MAP_BACKDROP = MAP_STYLE === "muted" ? "#f2f3f4" : "#eef2f8";
