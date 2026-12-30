"use client";

import { Map as MapIcon, Satellite } from "lucide-react";
import type { MapLook } from "@/lib/mapStyle";

/** Swaps a map between streets and satellite. Says where it leads. */
export function SatelliteButton({
  look,
  onChange,
  className = "",
}: {
  look: MapLook;
  onChange: (look: MapLook) => void;
  className?: string;
}) {
  const satellite = look === "satellite";
  const Icon = satellite ? MapIcon : Satellite;
  return (
    <button
      type="button"
      aria-label={satellite ? "Street map" : "Satellite"}
      title={satellite ? "Street map" : "Satellite"}
      onClick={() => onChange(satellite ? "streets" : "satellite")}
      className={`flex size-11 items-center justify-center rounded-full bg-white text-ink shadow-md ring-1 ring-black/10 hover:bg-surface ${className}`}
    >
      <Icon className="size-5" />
    </button>
  );
}
