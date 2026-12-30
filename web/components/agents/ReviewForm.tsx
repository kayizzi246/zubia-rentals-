"use client";

import { Star } from "lucide-react";
import { useActionState, useState } from "react";
import { sendReview, type ReviewResult } from "@/app/(site)/agents/[agent]/actions";

export function ReviewForm({ agent }: { agent: string }) {
  const [state, action, pending] = useActionState<ReviewResult | null, FormData>(sendReview, null);
  const [rating, setRating] = useState(0);
  // Controlled, because React clears a form after its action and a
  // refused review should not have to be typed twice.
  const [body, setBody] = useState("");

  if (state?.ok) {
    return (
      <p role="status" className="rounded-card bg-primary-tint p-5 font-semibold text-primary">
        {state.message}
      </p>
    );
  }

  return (
    <form action={action} className="rounded-card bg-white p-5 shadow-card">
      <input type="hidden" name="agent" value={agent} />
      <input type="hidden" name="rating" value={rating} />
      <div role="radiogroup" aria-label="Your rating" className="-ml-2 flex">
        {[1, 2, 3, 4, 5].map((n) => (
          <button
            key={n}
            type="button"
            role="radio"
            aria-checked={rating === n}
            aria-label={`${n} ${n === 1 ? "star" : "stars"}`}
            onClick={() => setRating(n)}
            className="flex size-11 items-center justify-center"
          >
            <Star className={`size-7 ${n <= rating ? "fill-primary text-primary" : "text-subtle"}`} />
          </button>
        ))}
      </div>
      <label htmlFor="review-body" className="sr-only">
        Your review
      </label>
      <textarea
        id="review-body"
        name="body"
        rows={4}
        maxLength={1000}
        value={body}
        onChange={(e) => setBody(e.target.value)}
        placeholder="How did it go?"
        className="mt-2 w-full rounded-lg border-2 border-line bg-white p-3 text-base text-ink placeholder:text-subtle focus:border-primary focus:outline-none"
      />
      {state && (
        <p role="alert" className="mt-2 text-sm font-semibold text-clay">
          {state.message}
        </p>
      )}
      <button
        type="submit"
        disabled={pending}
        className="mt-3 inline-flex min-h-11 items-center rounded-lg bg-primary px-5 text-base font-bold text-white hover:bg-primary-dark disabled:opacity-60"
      >
        {pending ? "Sending…" : "Send review"}
      </button>
    </form>
  );
}
