import { Flag, Megaphone, MessageCircle } from "lucide-react";
import type { Metadata } from "next";
import { Suspense } from "react";
import { ContactForm, ContactFormFromUrl } from "@/components/ContactForm";
import { PageHero } from "@/components/PageHero";

export const metadata: Metadata = {
  title: "Contact us | Zubia",
  description: "Questions, listing plans, advertising, or a listing that looks wrong.",
};

const REASONS = [
  { icon: Flag, title: "Report a listing", body: "Asked for money before a viewing? Photos that don't match? Tell us and we'll check it." },
  { icon: Megaphone, title: "Plans and advertising", body: "Agents, agencies and developers: we'll set up your account and listings." },
  { icon: MessageCircle, title: "Anything else", body: "Questions about Zubia, your account or how listings work." },
];

export default function ContactPage() {
  return (
    <main className="flex-1 pb-14">
      <PageHero
        title="Contact us"
        intro="We usually reply within one working day, on WhatsApp or by email."
        photo="/sample/photos/apartment-3.webp"
        overlap
      />
      {/* The form comes first on a phone: it is what people came for. */}
      <div className="mx-auto -mt-12 grid w-full max-w-6xl items-start gap-6 px-4 sm:px-6 lg:grid-cols-[1fr_1.5fr] lg:px-8">
        <ul className="relative order-2 space-y-6 rounded-card bg-white p-6 shadow-card lg:order-1 md:p-8">
          {REASONS.map((r) => (
            <li key={r.title} className="flex gap-4">
              <span className="flex size-11 shrink-0 items-center justify-center rounded-xl bg-primary/10 text-primary">
                <r.icon className="size-5" />
              </span>
              <div>
                <p className="text-lg font-bold text-ink">{r.title}</p>
                <p className="mt-0.5 leading-relaxed text-subtle">{r.body}</p>
              </div>
            </li>
          ))}
        </ul>
        <div className="relative order-1 rounded-card bg-white p-6 shadow-card lg:order-2 md:p-8">
          <Suspense fallback={<ContactForm />}>
            <ContactFormFromUrl />
          </Suspense>
        </div>
      </div>
    </main>
  );
}
