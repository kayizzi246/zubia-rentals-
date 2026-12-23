import type { Metadata } from "next";
import Link from "next/link";
import { CheckCircle2, Clock, XCircle } from "lucide-react";
import { applyTransaction, type FulfilOutcome } from "@/lib/billing/fulfil";
import { isPesapalConfigured } from "@/lib/billing/pesapal";

export const metadata: Metadata = { title: "Payment | Zubia" };
export const instant = false;

/*
  Where Pesapal sends the customer back.

  The query string carries OrderTrackingId and nothing about the
  result, so this page does the same thing the IPN does: fetch the real
  status and apply it. Both run, often within a second of each other,
  and applyTransaction is written to survive that.

  It is deliberately not the only path. A customer who closes the tab
  never loads this page, and their payment is still confirmed by the
  IPN. This page exists so the person sees an answer, not so the system
  learns one.
*/

function View({ outcome }: { outcome: FulfilOutcome }) {
  switch (outcome.kind) {
    case "paid": {
      /*
        Worded by what was bought. A title check in particular must not
        read as "done" -- the badge appears when somebody at Zubia has
        actually searched the registry, not when the money arrives.
      */
      const body =
        outcome.purchase === "boost"
          ? `${outcome.planName ?? "Your boost"} is live. Your listing is at the top of search now.`
          : outcome.purchase === "title_check"
            ? "We'll search the title at the land registry and add the badge to your listing once it checks out. We'll be in touch either way."
            : outcome.planName
              ? `You're on ${outcome.planName}. You can start listing now.`
              : "Your payment went through.";
      return (
        <Shell
          icon={<CheckCircle2 className="size-8 text-primary" />}
          title={outcome.purchase === "title_check" ? "Title check ordered" : "Payment received"}
          body={body}
          cta={{ href: "/account/listings", label: "Go to my listings" }}
        />
      );
    }
    case "pending":
      return (
        <Shell
          icon={<Clock className="size-8 text-warning" />}
          title="Waiting for your confirmation"
          body="Approve the payment on your phone. This page doesn't need to stay open — we'll apply it as soon as it clears."
          cta={{ href: "/account/listings", label: "My listings" }}
        />
      );
    case "failed":
      return (
        <Shell
          icon={<XCircle className="size-8 text-destructive" />}
          title="Payment didn't go through"
          body={`${outcome.reason} Nothing was charged. You can try again.`}
          cta={{ href: "/pricing", label: "Try again" }}
        />
      );
    case "reversed":
      return (
        <Shell
          icon={<XCircle className="size-8 text-destructive" />}
          title="Payment reversed"
          body="This payment was reversed, so the plan isn't active. Get in touch if that looks wrong."
          cta={{ href: "/contact?topic=plans", label: "Contact us" }}
        />
      );
    case "mismatch":
      return (
        <Shell
          icon={<XCircle className="size-8 text-destructive" />}
          title="Something didn't add up"
          body={`${outcome.reason} We haven't applied the plan. Please get in touch and we'll sort it out.`}
          cta={{ href: "/contact?topic=plans", label: "Contact us" }}
        />
      );
    default:
      return (
        <Shell
          icon={<Clock className="size-8 text-subtle" />}
          title="We couldn't find that payment"
          body="If money left your account, send us the confirmation message and we'll trace it."
          cta={{ href: "/contact?topic=plans", label: "Contact us" }}
        />
      );
  }
}

function Shell({
  icon,
  title,
  body,
  cta,
}: {
  icon: React.ReactNode;
  title: string;
  body: string;
  cta: { href: string; label: string };
}) {
  return (
    <main className="mx-auto w-full max-w-md flex-1 px-4 sm:px-6 lg:px-8 py-16 text-center">
      <div className="mx-auto flex size-16 items-center justify-center rounded-full bg-surface">
        {icon}
      </div>
      <h1 className="mt-5 font-display text-[24px] font-black tracking-[-0.02em] text-ink">
        {title}
      </h1>
      <p className="mt-3 text-[14px] leading-relaxed text-ink">{body}</p>
      <Link
        href={cta.href}
        className="mt-7 inline-flex min-h-11 items-center rounded-lg bg-action px-5 text-[14px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
      >
        {cta.label}
      </Link>
    </main>
  );
}

export default async function PaymentReturnPage({
  searchParams,
}: {
  // Written out rather than PageProps<"/account/billing/return">: the
  // generated route types only exist after a build, so a fresh clone
  // would not typecheck until someone had built once.
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  const params = await searchParams;
  const trackingId = String(params.OrderTrackingId ?? "");

  if (!trackingId || !isPesapalConfigured()) {
    return <View outcome={{ kind: "unknown" }} />;
  }

  let outcome: FulfilOutcome;
  try {
    outcome = await applyTransaction(trackingId);
  } catch (error) {
    console.error(
      "Pesapal return check failed:",
      error instanceof Error ? error.message : error,
    );
    // The IPN is the reliable path; say so rather than claiming failure.
    outcome = { kind: "pending" };
  }

  return <View outcome={outcome} />;
}
