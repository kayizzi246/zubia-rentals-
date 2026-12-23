import type { Metadata } from "next";
import Link from "next/link";
import { AuthForms } from "@/components/AuthForms";
import { isGoogleConfigured, isSmsConfigured } from "@/lib/auth/providers";

export const metadata: Metadata = { title: "Sign in | Zubia" };

export default function SignInPage() {
  /*
    Read on the server, so the page knows which methods are real
    before it renders one. Adding credentials and restarting is enough
    to switch a method on — no code change here.
  */
  const googleEnabled = isGoogleConfigured();
  const smsEnabled = isSmsConfigured();
  const anyEnabled = googleEnabled || smsEnabled;

  return (
    <main className="mx-auto w-full max-w-md flex-1 px-4 py-12">
      <h1 className="text-center font-display text-[26px] font-black tracking-[-0.02em] text-ink">
        Welcome to Zubia
      </h1>
      <p className="mb-8 mt-2 text-center text-[14px] text-ink">
        {/*
          Was "...and keep your saved homes". It does not: saved homes
          live in this browser's localStorage and an account does
          nothing for them yet. The first promise the site makes about
          accounts should not be one it breaks.
        */}
        Sign in to list a property and manage your listings.
      </p>

      {/*
        One notice, naming only what is actually off. It used to blame
        the database for everything; the database is not why Google
        sign-in does not work.
      */}
      {!anyEnabled && (
        <p className="mb-6 rounded-lg border border-warning/40 bg-warning-tint px-4 py-3 text-[13px] leading-relaxed text-ink">
          Google and SMS sign-in aren&apos;t connected yet. You can still
          create an account with an email and password below.
        </p>
      )}

      <div className="rounded-card border border-line bg-white p-6 shadow-sm">
        <AuthForms googleEnabled={googleEnabled} smsEnabled={smsEnabled} />
      </div>

      <p className="mt-6 text-center text-[13px] text-ink">
        By creating an account you agree to our{" "}
        <Link href="/terms" className="text-primary underline">terms</Link> and{" "}
        <Link href="/privacy" className="text-primary underline">privacy notice</Link>.
      </p>
    </main>
  );
}
