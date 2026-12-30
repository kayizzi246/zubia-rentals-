/*
  How the maps look — and deliberately free of any Leaflet import.

  Leaflet touches `window` the moment it is imported, so anything that
  pulls it in cannot be rendered on the server. The loading fallbacks
  are server-rendered and still need the backdrop colour, so the plain
  values live here and lib/map.ts, which imports Leaflet, reads them.

  The phone app uses the same styles: _mapUrl in flutterflow/search.dart
  and _TileMap in flutterflow/listing.dart.
*/

/**
 * Mapbox public token. It starts "pk." and is meant to be seen: every
 * browser that draws the map sends it. Never put a secret "sk." token
 * here.
 */
const MAPBOX_TOKEN =
  "pk.eyJ1Ijoia2F5aXp6aWZ4MTIzIiwiYSI6ImNteWE0N3NqZTB4OG8yenV0OHRsZzkxM2oifQ.-zdZ0_Fgch5ckUvqW-RoKw";

export type MapLook = "streets" | "satellite";

/**
 * Standard is Mapbox's newest design. Its tiles work, but Mapbox does
 * not promise them yet, so a tile that fails is asked for once more in
 * the older Streets design, which it does.
 */
const STYLES: Record<MapLook | "backup", string> = {
  streets: "standard",
  backup: "streets-v12",
  satellite: "satellite-streets-v12",
};

/**
 * Where the tiles come from.
 *
 * Mapbox counts requests, not megabytes, so the tiles are the 512px
 * ones: each covers four times the ground of an ordinary 256px tile
 * and still counts once. WebP is less than half the download of PNG.
 */
export function mapTileUrl(look: MapLook | "backup", sharp: boolean) {
  return (
    `https://api.mapbox.com/styles/v1/mapbox/${STYLES[look]}/tiles/512/` +
    `{z}/{x}/{y}${sharp ? "@2x" : ""}.webp?access_token=${MAPBOX_TOKEN}`
  );
}

/** Credit for the tiles — a licence requirement, not decoration. */
export const MAP_ATTRIBUTION =
  '&copy; <a href="https://www.mapbox.com/about/maps/" target="_blank" rel="noreferrer">Mapbox</a> ' +
  '&copy; <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer">OpenStreetMap</a>';

/** The land colour of the streets, so a missing tile is not a flash. */
export const MAP_BACKDROP = "#f3f0ef";
