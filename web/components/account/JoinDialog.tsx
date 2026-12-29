"use client";

import { ArrowRight, BadgeCheck, CheckCircle2, Infinity as InfinityIcon, Loader2, ShieldCheck } from "lucide-react";
import Link from "next/link";
import { startTransition, useActionState, useEffect, useState } from "react";
import { signUpUser } from "@/app/(auth)/sign-in/actions";
import { startPlanCheckout } from "@/app/(site)/account/billing/actions";
import { StepBar } from "@/components/shell/SplitShell";
import { DialogAside, SplitDialog } from "@/components/shell/SplitDialog";

/*
  Join without leaving the page.

  Clicking "Start Agent Pro" used to navigate to a full-page sign-in,
  which drops somebody out of the thing they were buying and onto a
  page about something else. By the time they have signed up the plan
  they picked is gone, and so is the reason they clicked.

  So the whole join happens here: four onboarding questions, then what
  the plan actually gives them, then payment. The plan they chose
  travels with them through all of it.

  The server actions are unchanged apart from one flag. signUpUser
  normally redirects on success, which inside a dialog would close it
  by navigating the page; inModal=1 makes it return instead. The
  session cookie is set either way, so they are signed in regardless
  of which branch runs.
*/

const STEPS = 4;

export function JoinDialog({
  open,
  onOpenChange,
  planId,
  planName,
}: {
  open: boolean;
  onOpenChange: (v: boolean) => void;
  /** Null for the free owner plan: there is nothing to pay. */
  planId: string | null;
  planName: string;
}) {
  const [state, action, pending] = useActionState(signUpUser, null);
  const [step, setStep] = useState(1);
  const [done, setDone] = useState(false);

  const [agencyName, setAgencyName] = useState("");
  const [fullName, setFullName] = useState("");
  const [email, setEmail] = useState("");
  const [phone, setPhone] = useState("");
  const [password, setPassword] = useState("");

  const err = state?.errors ?? {};

  // The account exists the moment the action reports ok.
  useEffect(() => {
    if (state?.ok) setDone(true);
  }, [state]);

  const canContinue =
    step === 1
      ? agencyName.trim().length >= 2
      : step === 2
        ? fullName.trim().length >= 2
        : step === 3
          ? /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
          : password.length >= 10;

  function submit() {
    const data = new FormData();
    data.set("inModal", "1");
    // Always an agent: every route into this dialog is a plan CTA.
    data.set("accountType", "agent");
    data.set("agencyName", agencyName);
    data.set("fullName", fullName);
    data.set("email", email);
    data.set("phone", phone);
    data.set("password", password);
    startTransition(() => action(data));
  }

  return (
    <SplitDialog
      open={open}
      onOpenChange={onOpenChange}
      label={done ? "Account created" : `Join Zubia on ${planName}`}
      aside={
        <DialogAside
          badge={planName}
          title="List your property on Zubia"
          subtitle="Four questions, then you can post. Payment comes later."
          points={JOIN_POINTS}
          footer={
            <span className="flex items-center gap-2">
              <ShieldCheck className="size-3.5" aria-hidden="true" />
              Pay by Mobile Money or card, through Pesapal
            </span>
          }
        />
      }
    >
      <>
        {done ? (
          <Finished planId={planId} planName={planName} />
        ) : (
          <>
            <p className="mb-2 text-xs font-semibold text-subtle">
              Step {step} of {STEPS} · {["Your name", "About you", "Contact", "Password"][step - 1]}
            </p>
            {/* Clear of the dialog's X, which sits in this corner. */}
            <div className="pr-10">
              <StepBar
                step={step}
                total={STEPS}
                showCount={false}
                onBack={step > 1 ? () => setStep((v) => v - 1) : undefined}
              />
            </div>

            <form
              noValidate
              onSubmit={(e) => {
                e.preventDefault();
                if (step < STEPS) {
                  setStep((v) => v + 1);
                  return;
                }
                submit();
              }}
              className="mt-5 space-y-4"
            >
              {step === 1 && (
                <>
                  {/*
                    No "are you looking for a place?" here.

                    Everything that opens this dialog is a plan CTA, so
                    the person has already said they want to list. Asking
                    again is a question with one right answer, and
                    offering the wrong one would quietly make them a
                    buyer account that cannot use the plan they clicked.

                    The sign-in page keeps the choice, because arriving
                    there says nothing about which you are.
                  ${''}*/}
                  <Ask
                    title={`Start on ${planName}`}
                    hint="First, the name buyers will see on your listings."
                  />
                  <Field
                    label="Name buyers will see"
                    value={agencyName}
                    onChange={setAgencyName}
                    placeholder="Your agency, or your own name"
                    error={err.agencyName}
                  />
                </>
              )}

              {step === 2 && (
                <>
                  <Ask title="What is your name?" hint="So Zubia knows who to speak to." />
                  <Field label="Your name" value={fullName} onChange={setFullName} error={err.fullName} />
                </>
              )}

              {step === 3 && (
                <>
                  <Ask title="How do we reach you?" hint="Your email signs you in." />
                  <Field label="Email" type="email" value={email} onChange={setEmail} error={err.email} />
                  <Field label="Phone (optional)" type="tel" value={phone} onChange={setPhone} placeholder="0772 123 456" error={err.phone} />
                </>
              )}

              {step === 4 && (
                <>
                  <Ask title="Pick a password" hint="At least 10 characters." />
                  <Field label="Password" type="password" value={password} onChange={setPassword} error={err.password} />
                </>
              )}

              {state && !state.ok && !state.errors && (
                <p role="alert" className="rounded-lg bg-destructive/10 px-3 py-2 text-sm text-destructive">
                  {state.message}
                </p>
              )}

              <button
                type="submit"
                disabled={!canContinue || pending}
                className="flex h-13 w-full items-center justify-center gap-2 rounded-lg bg-primary py-3.5 text-lg font-bold text-white transition-colors hover:bg-primary-dark disabled:cursor-not-allowed disabled:opacity-55"
              >
                {pending && <Loader2 className="size-5 animate-spin" />}
                {step < STEPS ? "Continue" : "Create account"}
                {!pending && <ArrowRight className="size-4" aria-hidden="true" />}
              </button>

              <p className="text-center text-xs text-subtle">
                Already have an account?{" "}
                <Link href="/sign-in" className="font-semibold text-primary hover:underline">
                  Sign in
                </Link>
              </p>
            </form>
          </>
        )}
      </>
    </SplitDialog>
  );
}

/*
  Every line is something the code does today. The trial is granted at
  signup, the quota during it is real, and the review step is real.
  Leads and the verified badge are deliberately absent — neither is
  reachable yet, and a modal is a bad place to start promising.
*/
const JOIN_POINTS = [
  {
    icon: BadgeCheck,
    title: "14 days free",
    body: "Starts now. No card, nothing to cancel.",
  },
  {
    icon: InfinityIcon,
    title: "List as much as you like",
    body: "No cap on listings while the trial runs.",
  },
  {
    icon: ShieldCheck,
    title: "Every listing is checked",
    body: "Zubia reviews each one before buyers see it.",
  },
];

/*
  The last step, and the one place this flow could lie.

  The trial is granted at signup, so the honest thing to say is that
  they can list right now and pay later — not to put a payment wall in
  front of something they have already been given. Paying is offered,
  not demanded, and the button says which.
*/
function Finished({ planId, planName }: { planId: string | null; planName: string }) {
  const [state, action, pending] = useActionState(startPlanCheckout, null);

  return (
    <div className="py-2 text-center">
      <span className="mx-auto flex size-14 items-center justify-center rounded-full bg-primary-tint">
        <CheckCircle2 className="size-7 text-primary" aria-hidden="true" />
      </span>
      <h2 className="mt-4 font-display text-2xl font-black tracking-[-0.02em] text-ink">
        You&apos;re in
      </h2>
      <p className="mx-auto mt-2 max-w-sm text-sm leading-relaxed text-ink">
        Your 14 days of Agent Pro have started. List as much as you like, and
        set up payment whenever you are ready — nothing stops until the trial
        ends.
      </p>

      <Link
        href="/account/listings/new"
        className="mt-6 flex h-13 w-full items-center justify-center gap-2 rounded-lg bg-primary py-3.5 text-lg font-bold text-white transition-colors hover:bg-primary-dark"
      >
        Add your first listing
        <ArrowRight className="size-4" aria-hidden="true" />
      </Link>

      {planId && (
        <form
          className="mt-2"
          onSubmit={(e) => {
            e.preventDefault();
            const data = new FormData();
            data.set("planId", planId);
            startTransition(() => action(data));
          }}
        >
          <button
            type="submit"
            disabled={pending}
            className="flex h-12 w-full items-center justify-center gap-2 rounded-lg border-2 border-line text-base font-bold text-ink hover:border-ink/30 disabled:opacity-60"
          >
            {pending && <Loader2 className="size-4 animate-spin" />}
            Set up payment for {planName}
          </button>
          {state && !state.ok && (
            <p role="alert" className="mt-2 text-xs leading-relaxed text-destructive">
              {state.message}
            </p>
          )}
        </form>
      )}
    </div>
  );
}

function Ask({ title, hint }: { title: string; hint: string }) {
  return (
    <div>
      <h2 className="font-display text-2xl font-black leading-tight tracking-[-0.02em] text-ink">
        {title}
      </h2>
      <p className="mt-1.5 text-sm leading-relaxed text-subtle">{hint}</p>
    </div>
  );
}

function Field({
  label,
  value,
  onChange,
  type = "text",
  placeholder,
  error,
}: {
  label: string;
  value: string;
  onChange: (v: string) => void;
  type?: string;
  placeholder?: string;
  error?: string;
}) {
  return (
    <label className="block space-y-1.5">
      <span className="block text-sm font-bold text-ink">{label}</span>
      <input
        type={type}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        aria-invalid={!!error}
        className="h-14 w-full rounded-lg border-2 border-line bg-white px-4 text-lg text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
      />
      {error && <span className="block text-sm text-destructive">{error}</span>}
    </label>
  );
}
