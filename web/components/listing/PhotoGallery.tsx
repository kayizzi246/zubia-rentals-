"use client";

import { ChevronLeft, ChevronRight, Heart, Images, Link2, Share2 } from "lucide-react";
import Image from "next/image";
import { useCallback, useEffect, useRef, useState } from "react";
import { toast } from "sonner";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { Dialog, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { toggleSaved, useSavedIds } from "@/lib/saved-store";

interface PhotoGalleryProps {
  title: string;
  photos: string[];
  /** Needed for the Save and Share controls inside the viewer. */
  listingId?: string;
}

/*
  Big photo + two smaller ones on the page; tapping any of them opens
  the showcase, a full-screen viewer with a thumbnail strip.

  The viewer deliberately does not copy every control from the portal
  this was modelled on. That one carries 3D tour, Floor plan, Virtual
  staging and Map tabs; Zubia has none of those, and a tab that opens
  nothing is worse than no tab. What is here is backed by real data:
  the photos, saving, and sharing.
*/
export function PhotoGallery({ title, photos, listingId }: PhotoGalleryProps) {
  const [open, setOpen] = useState(false);
  const [index, setIndex] = useState(0);

  const count = photos.length;
  const go = useCallback(
    (step: number) => setIndex((i) => (i + step + count) % count),
    [count],
  );

  const openAt = (i: number) => {
    setIndex(i);
    setOpen(true);
  };

  /*
    Arrow keys. Radix already closes on Escape and traps focus, which
    is most of the reason the viewer is a Dialog at all rather than a
    hand-rolled overlay.
  */
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "ArrowRight") go(1);
      if (e.key === "ArrowLeft") go(-1);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, go]);

  // Swipe, since most of the traffic here is a phone.
  const touchX = useRef<number | null>(null);
  const onTouchStart = (e: React.TouchEvent) => {
    touchX.current = e.touches[0].clientX;
  };
  const onTouchEnd = (e: React.TouchEvent) => {
    if (touchX.current === null) return;
    const dx = e.changedTouches[0].clientX - touchX.current;
    // 48px, so a slightly crooked tap is not read as a swipe.
    if (Math.abs(dx) > 48) go(dx < 0 ? 1 : -1);
    touchX.current = null;
  };

  if (count === 0) {
    return <div className="aspect-[16/9] rounded-card bg-line" />;
  }

  const [main, ...rest] = photos;
  // Zillow's mosaic: one large, then four in a square when there are
  // five. Fewer photos fill the column rather than leaving a blank half.
  const side = rest.slice(0, count >= 5 ? 4 : 2);

  return (
    <>
      <div className="relative">
      <div className={`grid gap-2 overflow-hidden rounded-card ${side.length === 4 ? "md:grid-cols-2" : side.length ? "md:grid-cols-[2fr_1fr]" : ""}`}>
        <button
          type="button"
          onClick={() => openAt(0)}
          className="relative aspect-[16/10] bg-line md:aspect-auto md:h-[440px]"
          aria-label={`Open all ${count} photos`}
        >
          <Image src={main} alt={`${title}, main photo`} fill preload loading="eager" sizes="(min-width: 768px) 66vw, 100vw" className="object-cover" />
        </button>
        {side.length > 0 && (
          <div className={`hidden gap-2 md:grid ${side.length > 1 ? "md:grid-rows-2" : ""} ${side.length === 4 ? "md:grid-cols-2" : ""}`}>
            {side.map((src, i) => (
              <button
                key={i}
                type="button"
                onClick={() => openAt(i + 1)}
                className="relative bg-line"
                aria-label={`Open photo ${i + 2}`}
              >
                <Image src={src} alt="" fill sizes="33vw" className="object-cover" />
              </button>
            ))}
          </div>
        )}
      </div>
      <button
        type="button"
        onClick={() => openAt(0)}
        className="absolute bottom-3 right-3 inline-flex min-h-11 items-center gap-2 rounded-lg bg-white px-4 text-sm font-semibold text-ink shadow-card hover:bg-surface"
      >
        <Images className="size-4" />
        See all {count} {count === 1 ? "photo" : "photos"}
      </button>
      </div>

      <Dialog open={open} onOpenChange={setOpen}>
        {/*
          Full-bleed and dark. Every one of these classes is undoing a
          default on DialogContent -- it is centred, narrow, rounded,
          padded and light out of the box.
        */}
        <DialogContent
          showCloseButton={false}
          className="top-0 bottom-0 left-0 h-dvh w-screen max-w-none translate-x-0 translate-y-0 gap-0 rounded-none bg-ink p-0 ring-0 sm:max-w-none"
        >
          <DialogTitle className="sr-only">{title}</DialogTitle>
          <DialogDescription className="sr-only">
            Photo {index + 1} of {count}. Use the arrow keys to move between photos.
          </DialogDescription>

          <div className="flex h-dvh flex-col">
            <Showcase
              title={title}
              photos={photos}
              index={index}
              listingId={listingId}
              onClose={() => setOpen(false)}
              onGo={go}
              onPick={setIndex}
              onTouchStart={onTouchStart}
              onTouchEnd={onTouchEnd}
            />
          </div>
        </DialogContent>
      </Dialog>
    </>
  );
}

const ROUND =
  "flex size-10 items-center justify-center rounded-full bg-white/15 text-white backdrop-blur transition-colors hover:bg-white/25";

function Showcase({
  title,
  photos,
  index,
  listingId,
  onClose,
  onGo,
  onPick,
  onTouchStart,
  onTouchEnd,
}: {
  title: string;
  photos: string[];
  index: number;
  listingId?: string;
  onClose: () => void;
  onGo: (step: number) => void;
  onPick: (i: number) => void;
  onTouchStart: (e: React.TouchEvent) => void;
  onTouchEnd: (e: React.TouchEvent) => void;
}) {
  const savedIds = useSavedIds();
  const saved = listingId ? savedIds.includes(listingId) : false;
  const count = photos.length;

  return (
    <>
      <div className="absolute inset-x-0 top-0 z-20 flex items-start justify-between gap-3 p-3">
        <button type="button" onClick={onClose} aria-label="Close photos" className={ROUND}>
          <ChevronLeft className="size-5" />
        </button>

        <div className="flex items-center gap-2">
          {listingId && (
            <>
              <button
                type="button"
                onClick={() => toggleSaved(listingId)}
                aria-pressed={saved}
                aria-label={saved ? "Remove from saved" : "Save this place"}
                className="flex h-10 items-center gap-2 rounded-full bg-white/15 px-4 text-sm font-semibold text-white backdrop-blur transition-colors hover:bg-white/25"
              >
                {/* Clay when saved, matching the heart on the cards. */}
                <Heart className="size-4" fill={saved ? "#A8441F" : "none"} />
                {saved ? "Saved" : "Save"}
              </button>

              <ShareButton listingId={listingId} title={title} />
            </>
          )}
          <span className="flex h-10 items-center rounded-full bg-white/15 px-4 text-sm font-semibold text-white backdrop-blur">
            {index + 1} / {count}
          </span>
        </div>
      </div>

      <div
        className="relative min-h-0 flex-1"
        onTouchStart={onTouchStart}
        onTouchEnd={onTouchEnd}
      >
        {/*
          object-contain, not cover. This is the one place someone
          looks at a photo to judge a room, and cropping it to fill a
          16:9 hole is exactly what they do not want here.
        */}
        <Image
          key={photos[index]}
          src={photos[index]}
          alt={`${title}, photo ${index + 1} of ${count}`}
          fill
          quality={90}
          sizes="100vw"
          className="object-contain"
          priority
        />

        {count > 1 && (
          <>
            <button
              type="button"
              onClick={() => onGo(-1)}
              aria-label="Previous photo"
              className={`${ROUND} absolute left-3 top-1/2 -translate-y-1/2`}
            >
              <ChevronLeft className="size-5" />
            </button>
            <button
              type="button"
              onClick={() => onGo(1)}
              aria-label="Next photo"
              className={`${ROUND} absolute right-3 top-1/2 -translate-y-1/2`}
            >
              <ChevronRight className="size-5" />
            </button>
          </>
        )}
      </div>

      {count > 1 && (
        <div className="shrink-0 overflow-x-auto px-3 pb-3 pt-2">
          <div className="flex gap-2">
            {photos.map((src, i) => (
              <button
                key={src + i}
                type="button"
                onClick={() => onPick(i)}
                aria-label={`Photo ${i + 1}`}
                aria-current={i === index}
                className={`relative h-16 w-24 shrink-0 overflow-hidden rounded-md bg-white/10 transition-opacity ${
                  i === index ? "ring-2 ring-white" : "opacity-60 hover:opacity-100"
                }`}
              >
                <Image src={src} alt="" fill sizes="96px" className="object-cover" />
              </button>
            ))}
          </div>
        </div>
      )}
    </>
  );
}

function ShareButton({ listingId, title }: { listingId: string; title: string }) {
  const url = () => `${window.location.origin}/listing/${listingId}`;

  return (
    <DropdownMenu>
      <DropdownMenuTrigger
        aria-label="Share this place"
        className="flex h-10 items-center gap-2 rounded-full bg-white/15 px-4 text-sm font-semibold text-white backdrop-blur transition-colors hover:bg-white/25"
      >
        <Share2 className="size-4" />
        Share
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-52">
        <DropdownMenuItem
          onSelect={() => {
            const text = `${title} ${url()}`;
            window.open(`https://wa.me/?text=${encodeURIComponent(text)}`, "_blank", "noopener,noreferrer");
          }}
        >
          <svg viewBox="0 0 24 24" className="size-4" fill="currentColor" aria-hidden="true">
            <path d="M12 3a9 9 0 0 0-7.8 13.5L3 21l4.6-1.2A9 9 0 1 0 12 3z" />
          </svg>
          Share on WhatsApp
        </DropdownMenuItem>
        <DropdownMenuItem
          onSelect={async () => {
            try {
              await navigator.clipboard.writeText(url());
              toast.success("Link copied");
            } catch {
              toast.error("Couldn't copy the link");
            }
          }}
        >
          <Link2 /> Copy link
        </DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
