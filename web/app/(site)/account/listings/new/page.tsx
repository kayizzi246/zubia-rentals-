import type { Metadata } from "next";
import Link from "next/link";
import { redirect } from "next/navigation";
import { NewListingForm } from "@/components/account/NewListingForm";
import { canAgent } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";

export const metadata: Metadata = { title: "Add a listing | Zubia" };
export const instant = false;

export default async function NewListingPage() {
  const user = await getSessionUser();
  if (!user) redirect("/sign-in");
  // The action checks this again. This is only so the page does not
  // render a form that could never succeed.
  if (!canAgent(user.role, "listings.own.manage")) redirect("/account/listings");

  return (
    <main className="mx-auto w-full max-w-xl flex-1 px-4 py-10">
      <Link
        href="/account/listings"
        className="text-[13px] font-semibold text-primary hover:underline"
      >
        &larr; My listings
      </Link>
      <h1 className="mt-3 font-display text-[26px] font-black tracking-[-0.02em] text-ink">
        Add a listing
      </h1>
      <p className="mt-2 text-[13.5px] leading-relaxed text-ink">
        Zubia reviews every listing before it goes live. Be accurate about the
        tenure and the price — those are the two things buyers check.
      </p>

      <div className="mt-6 rounded-card border border-line bg-white p-5">
        <NewListingForm />
      </div>
    </main>
  );
}
