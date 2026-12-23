"use client";

import { ArrowRight, CheckCircle2, Loader2 } from "lucide-react";
import Link from "next/link";
import { startTransition, useActionState, useEffect, useState } from "react";
import { signUpUser } from "@/app/(auth)/sign-in/actions";
import { startPlanCheckout } from "@/app/(site)/account/billing/actions";
import { StepBar } from "@/components/shell/SplitShell";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from "@/components/ui/dialog";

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

  const [isAgent, setIsAgent] = useState(true);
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
      ? !isAgent || agencyName.trim().length >= 2
      : step === 2
        ? fullName.trim().length >= 2
        : step === 3
          ? /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
          : password.length >= 10;

  function submit() {
    const data = new FormData();
    data.set("inModal", "1");
    data.set("accountType", isAgent ? "agent" : "user");
    data.set("agencyName", agencyName);
    data.set("fullName", fullName);
    data.set("email", email);
    data.set("phone", phone);
    data.set("password", password);
    startTransition(() => action(data));
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-h-[90dvh] overflow-y-auto sm:max-w-lg">
        <DialogTitle className="sr-only">
          {done ? "Account created" : `Join Zubia on ${planName}`}
        </DialogTitle>
        <DialogDescription className="sr-only">
          {done
            ? "Your account is ready."
            : `Step ${step} of ${STEPS} of creating your account.`}
        </DialogDescription>

        {done ? (
          <Finished planId={planId} planName={planName} />
        ) : (
          <>
            <StepBar
              step={step}
              total={STEPS}
              onBack={step > 1 ? () => setStep((v) => v - 1) : undefined}
            />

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
                  <Ask
                    title={`Start on ${planName}`}
                    hint="First, what will you use Zubia for?"
                  />
                  <div className="grid gap-2 sm:grid-cols-2">
                    {[
                      { agent: true, label: "An agent or owner", hint: "List property" },
                      { agent: false, label: "Looking for a place", hint: "Save and enquire" },
                    ].map((o) => (
                      <button
                        key={o.label}
                        type="button"
                        onClick={() => setIsAgent(o.agent)}
                        aria-pressed={isAgent === o.agent}
                        className={`rounded-lg border-2 px-4 py-3 text-left transition-colors ${
                          isAgent === o.agent
                            ? "border-primary bg-primary/10"
                            : "border-line bg-white hover:border-ink/30"
                        }`}
                      >
                        <span className="block text-[14px] font-bold text-ink">{o.label}</span>
                        <span className="block text-[12.5px] text-subtle">{o.hint}</span>
                      </button>
                    ))}
                  </div>
                  {isAgent && (
                    <Field
                      label="Name buyers will see"
                      value={agencyName}
                      onChange={setAgencyName}
                      placeholder="Your agency, or your own name"
                      error={err.agencyName}
                    />
                  )}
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
                <p role="alert" className="rounded-lg bg-destructive/10 px-3 py-2 text-[13px] text-destructive">
                  {state.message}
                </p>
              )}

              <button
                type="submit"
                disabled={!canContinue || pending}
                className="flex h-13 w-full items-center justify-center gap-2 rounded-lg bg-action py-3.5 text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:cursor-not-allowed disabled:opacity-55 disabled:hover:bg-action disabled:hover:text-ink"
              >
                {pending && <Loader2 className="size-5 animate-spin" />}
                {step < STEPS ? "Continue" : "Create account"}
                {!pending && <ArrowRight className="size-4" aria-hidden="true" />}
              </button>

              <p className="text-center text-[12px] text-subtle">
                Already have an account?{" "}
                <Link href="/sign-in" className="font-semibold text-primary hover:underline">
                  Sign in
                </Link>
              </p>
            </form>
          </>
        )}
      </DialogContent>
    </Dialog>
  );
}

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
      <h2 className="mt-4 font-display text-[22px] font-black tracking-[-0.02em] text-ink">
        You&apos;re in
      </h2>
      <p className="mx-auto mt-2 max-w-sm text-[13.5px] leading-relaxed text-ink">
        Your 14 days of Agent Pro have started. List as much as you like, and
        set up payment whenever you are ready — nothing stops until the trial
        ends.
      </p>

      <Link
        href="/account/listings/new"
        className="mt-6 flex h-13 w-full items-center justify-center gap-2 rounded-lg bg-action py-3.5 text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white"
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
            className="flex h-12 w-full items-center justify-center gap-2 rounded-lg border-2 border-line text-[14px] font-bold text-ink hover:border-ink/30 disabled:opacity-60"
          >
            {pending && <Loader2 className="size-4 animate-spin" />}
            Set up payment for {planName}
          </button>
          {state && !state.ok && (
            <p role="alert" className="mt-2 text-[12.5px] leading-relaxed text-destructive">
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
      <h2 className="font-display text-[22px] font-black leading-tight tracking-[-0.02em] text-ink">
        {title}
      </h2>
      <p className="mt-1.5 text-[13.5px] leading-relaxed text-subtle">{hint}</p>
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
      <span className="block text-[13px] font-bold text-ink">{label}</span>
      <input
        type={type}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        aria-invalid={!!error}
        className="h-14 w-full rounded-lg border-2 border-line bg-white px-4 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
      />
      {error && <span className="block text-[13px] text-destructive">{error}</span>}
    </label>
  );
}
