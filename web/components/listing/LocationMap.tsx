"use client";

// Small map with one pin for the listing page.
// Uses Leaflet directly (not react-leaflet): the map is created in an effect and
// fully removed on cleanup, so React re-mounting it (dev mode, the listing
// pop-up) can never leave a half-removed map behind.

import "leaflet/dist/leaflet.css";
import L from "leaflet";
import { useEffect, useRef, useState } from "react";
import { SatelliteButton } from "@/components/ui/SatelliteButton";
import { addBaseTiles } from "@/lib/map";
import { MAP_BACKDROP, type MapLook } from "@/lib/mapStyle";

export default function LocationMap({ lat, lng }: { lat: number; lng: number }) {
  const ref = useRef<HTMLDivElement>(null);
  const setLookRef = useRef<((look: MapLook) => void) | null>(null);
  const [near, setNear] = useState(false);
  const [look, setLook] = useState<MapLook>("streets");

  // Most people never scroll this far, and every map drawn is counted.
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    const seen = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        setNear(true);
        seen.disconnect();
      },
      { rootMargin: "200px" },
    );
    seen.observe(el);
    return () => seen.disconnect();
  }, []);

  useEffect(() => {
    const el = ref.current;
    if (!el || !near) return;

    const map = L.map(el, { center: [lat, lng], zoom: 14, scrollWheelZoom: false });
    setLookRef.current = addBaseTiles(map);
    L.marker([lat, lng], {
      icon: L.divIcon({
        className: "zb-pin-anchor",
        iconSize: [0, 0],
        html: '<div class="zb-pin zb-pin--active">Here</div>',
      }),
      keyboard: false,
    }).addTo(map);

    // The pop-up animates open; re-measure so tiles fill the box.
    const observer = new ResizeObserver(() => map.invalidateSize());
    observer.observe(el);

    return () => {
      observer.disconnect();
      setLookRef.current = null;
      map.remove();
    };
  }, [lat, lng, near]);

  useEffect(() => {
    setLookRef.current?.(look);
  }, [look, lat, lng, near]);

  return (
    <div
      className="relative isolate h-64 overflow-hidden rounded-card md:h-80"
      style={{ background: MAP_BACKDROP }}
    >
      <div ref={ref} className="h-full w-full" />
      <SatelliteButton look={look} onChange={setLook} className="absolute right-3 top-3 z-[500]" />
    </div>
  );
}
