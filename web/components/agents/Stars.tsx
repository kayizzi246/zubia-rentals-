import { Star } from "lucide-react";

/** Five stars, filled to the nearest whole one. */
export function Stars({ rating, className = "size-4" }: { rating: number; className?: string }) {
  const full = Math.round(rating);
  return (
    <span role="img" aria-label={`${rating} out of 5 stars`} className="inline-flex gap-0.5">
      {[1, 2, 3, 4, 5].map((n) => (
        <Star
          key={n}
          aria-hidden="true"
          className={`${className} ${n <= full ? "fill-primary text-primary" : "text-line"}`}
        />
      ))}
    </span>
  );
}

/** "4.6 (12 reviews)", or that there are none. Never a made-up score. */
export function RatingLine({ rating, count }: { rating: number | null; count: number }) {
  if (rating === null) {
    return (
      <span className="inline-flex items-center gap-1.5 text-sm text-subtle">
        <Star className="size-4" aria-hidden="true" /> No reviews yet
      </span>
    );
  }
  return (
    <span className="inline-flex items-center gap-1.5 text-sm text-subtle">
      <Star className="size-4 fill-primary text-primary" aria-hidden="true" />
      <b className="text-ink">{rating.toFixed(1)}</b>({count} {count === 1 ? "review" : "reviews"})
    </span>
  );
}
