"use server";

import { getSessionUser } from "@/lib/auth/session";
import { submitReview } from "@/lib/data/reviews";
import { isDatabaseConfigured } from "@/lib/db";

export interface ReviewResult {
  ok: boolean;
  message: string;
}

export async function sendReview(_prev: ReviewResult | null, form: FormData): Promise<ReviewResult> {
  if (!isDatabaseConfigured()) return { ok: false, message: "Reviews are not switched on yet." };
  const user = await getSessionUser();
  if (!user) return { ok: false, message: "Sign in to leave a review." };

  const { ok, message } = await submitReview(user, {
    agent: String(form.get("agent") ?? ""),
    rating: Number(form.get("rating")),
    body: String(form.get("body") ?? ""),
  });
  return { ok, message };
}
