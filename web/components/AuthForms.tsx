"use client";

import { Loader2, Phone } from "lucide-react";
import { startTransition, useActionState, useEffect, useRef, useState } from "react";
import {
  signInUser,
  signUpUser,
  startPhoneSignIn,
  verifyPhoneCode,
  type AuthResult,
} from "@/app/(site)/sign-in/actions";
import { formatPhone, normalizeUgPhone } from "@/lib/format";

/*
  Two ways in: Google, or a code by SMS.

  Email and password are gone from this page. Almost nobody signing up
  for a property site in Kampala wants to invent a twelfth password,
  and a phone number is the thing they will be contacted on anyway —
  the enquiry form asks for one either way, so asking for it here
  means one less thing to type later.

  Neither method is live yet. Rather than hide them, both are shown
  and disabled with the reason written out, because the shape of the
  page is the thing being decided now. What is not here is a form that
  accepts a number and claims a code is on its way: nothing is sent,
  and pretending otherwise would have people sitting waiting for an
  SMS that was never going to arrive.
*/

interface AuthFormsProps {
  googleEnabled: boolean;
  smsEnabled: boolean;
}

export function AuthForms({ googleEnabled, smsEnabled }: AuthFormsProps) {
  /*
    The mode lives here, not inside the email form, because the heading
    has to follow it. "Welcome to Zubia" over a Create account form is
    a page that does not know what it is asking for, and the wizard
    next door leads every step with the question it wants answered.
  */
  const [mode, setMode] = useState<"in" | "up">("up");

  return (
    <div className="space-y-5">
      <div>
        <h1 className="font-display text-[30px] font-black leading-[1.1] tracking-[-0.03em] text-ink">
          {mode === "up" ? "Create your account" : "Welcome back"}
        </h1>
        <p className="mt-2 text-[14px] leading-relaxed text-subtle">
          {mode === "up"
            ? "List property, manage your listings, and start a free trial."
            : "Sign in to manage your listings."}
        </p>
      </div>

      <div className="grid grid-cols-2 gap-1 rounded-lg bg-surface p-1">
        {(["up", "in"] as const).map((m) => (
          <button
            key={m}
            type="button"
            onClick={() => setMode(m)}
            aria-pressed={mode === m}
            className={`h-10 rounded-md text-[13.5px] font-bold transition-colors ${
              mode === m ? "bg-white text-ink shadow-sm" : "text-subtle hover:text-ink"
            }`}
          >
            {m === "up" ? "Create account" : "Sign in"}
          </button>
        ))}
      </div>
      <GoogleButton enabled={googleEnabled} />

      <div className="flex items-center gap-3" aria-hidden="true">
        <span className="h-px flex-1 bg-line" />
        <span className="text-[12px] font-semibold uppercase tracking-wide text-subtle">
          or
        </span>
        <span className="h-px flex-1 bg-line" />
      </div>

      <PhoneSignIn enabled={smsEnabled} />

      {/*
        Email and password, kept because it is the only method that
        actually works today -- it runs against Postgres and has done
        all along. It was dropped from this page when Google and SMS
        arrived, which left the site with no way to create an account
        at all, and therefore no way to have a paying customer.

        Open by default while the other two are unconfigured, folded
        away once either is live, so the page leads with the method
        people will actually use without ever hiding the working one.
      */}
      <details open={!googleEnabled && !smsEnabled} className="group border-t border-line pt-4">
        <summary className="flex min-h-11 cursor-pointer list-none items-center justify-center gap-2 text-[13px] font-bold text-primary [&::-webkit-details-marker]:hidden">
          Or use an email and password
        </summary>
        <div className="pt-3">
          <EmailPassword mode={mode} />
        </div>
      </details>
    </div>
  );
}

/** The one working method: email and password against Postgres. */
function EmailPassword({ mode }: { mode: "in" | "up" }) {
  return mode === "in" ? <SignInForm /> : <SignUpForm />;
}

function SignInForm() {
  const [state, action, pending] = useActionState(signInUser, null);
  return (
    <form onSubmit={submitWith(action)} className="space-y-3" noValidate>
      <TextField id="email" label="Email" type="email" autoComplete="email" error={state?.errors?.email} />
      <TextField id="password" label="Password" type="password" autoComplete="current-password" error={state?.errors?.password} />
      <Feedback state={state} />
      <SubmitButton pending={pending}>Sign in</SubmitButton>
    </form>
  );
}

function SignUpForm() {
  const [state, action, pending] = useActionState(signUpUser, null);
  const [isAgent, setIsAgent] = useState(false);

  return (
    <form onSubmit={submitWith(action)} className="space-y-3" noValidate>
      {/*
        Asked once, at signup, because it decides what the account can
        do. A normal account that later wants to list would otherwise
        need an upgrade path, and there isn't one yet.

        Submitted as a hidden field rather than read from React state on
        the server: the action takes FormData, and the server treats
        anything that is not exactly "agent" as a normal user.
      */}
      <input type="hidden" name="accountType" value={isAgent ? "agent" : "user"} />
      <fieldset className="space-y-2">
        <legend className="mb-1.5 text-[13px] font-bold text-ink">I am</legend>
        <div className="grid grid-cols-2 gap-2">
          {[
            { agent: false, label: "Looking for a place", hint: "Save homes and enquire" },
            { agent: true, label: "An agent or owner", hint: "List property for others" },
          ].map((o) => (
            <button
              key={o.label}
              type="button"
              onClick={() => setIsAgent(o.agent)}
              aria-pressed={isAgent === o.agent}
              className={`rounded-lg border-2 px-3 py-2.5 text-left transition-colors ${
                isAgent === o.agent
                  ? "border-primary bg-primary/10"
                  : "border-line bg-white hover:border-ink/30"
              }`}
            >
              <span className="block text-[13px] font-bold text-ink">{o.label}</span>
              <span className="block text-[11.5px] text-subtle">{o.hint}</span>
            </button>
          ))}
        </div>
      </fieldset>

      <TextField id="fullName" label="Your name" autoComplete="name" error={state?.errors?.fullName} />
      {isAgent && (
        <TextField
          id="agencyName"
          label="Name buyers will see"
          hint="Your agency, or your own name if you work alone."
          error={state?.errors?.agencyName}
        />
      )}
      <TextField id="email" label="Email" type="email" autoComplete="email" error={state?.errors?.email} />
      <TextField id="phone" label="Phone (optional)" type="tel" autoComplete="tel" hint="e.g. 0772 123 456" error={state?.errors?.phone} />
      <TextField id="password" label="Password" type="password" autoComplete="new-password" hint="At least 10 characters." error={state?.errors?.password} />
      <Feedback state={state} />
      <SubmitButton pending={pending}>Create account</SubmitButton>
    </form>
  );
}

function TextField({
  id,
  label,
  error,
  hint,
  ...props
}: React.ComponentProps<"input"> & { id: string; label: string; error?: string; hint?: string }) {
  return (
    <div className="space-y-1.5">
      <label htmlFor={id} className="text-[13px] font-bold text-ink">{label}</label>
      <input
        id={id}
        name={id}
        aria-invalid={!!error}
        className="h-14 w-full rounded-lg border-2 border-line bg-white px-4 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
        {...props}
      />
      {error ? (
        <p className="text-[13px] text-destructive">{error}</p>
      ) : (
        hint && <p className="text-[12px] text-subtle">{hint}</p>
      )}
    </div>
  );
}

function SubmitButton({ pending, children }: { pending: boolean; children: React.ReactNode }) {
  return (
    <button
      type="submit"
      disabled={pending}
      className="flex h-14 w-full items-center justify-center gap-2 rounded-lg bg-action text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:opacity-60"
    >
      {pending && <Loader2 className="size-5 animate-spin" />}
      {children}
    </button>
  );
}

/** Submit without React clearing the form, so mistakes are easy to fix. */
function submitWith(action: (data: FormData) => void) {
  return (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const data = new FormData(e.currentTarget);
    startTransition(() => action(data));
  };
}

function GoogleButton({ enabled }: { enabled: boolean }) {
  return (
    <button
      type="button"
      disabled={!enabled}
      // The href is filled in once the OAuth routes exist; until then
      // there is nowhere to send anyone, so the control is inert.
      onClick={enabled ? () => { window.location.href = "/api/auth/google"; } : undefined}
      className="flex h-14 w-full items-center justify-center gap-3 rounded-lg border-2 border-line bg-white text-[15px] font-bold text-ink transition-colors hover:bg-surface disabled:cursor-not-allowed disabled:opacity-55 disabled:hover:bg-white"
    >
      {/* Google's mark, in its own four colours - it is not ours to recolour. */}
      <svg viewBox="0 0 48 48" className="size-5" aria-hidden="true">
        <path fill="#FFC107" d="M43.6 20.1H42V20H24v8h11.3C33.7 32.7 29.3 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.0 6.1 29.3 4 24 4 13 4 4 13 4 24s9 20 20 20 20-9 20-20c0-1.3-.1-2.6-.4-3.9z" />
        <path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.0 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z" />
        <path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.3 0-9.7-3.3-11.3-8l-6.5 5C9.5 39.6 16.2 44 24 44z" />
        <path fill="#1976D2" d="M43.6 20.1H42V20H24v8h11.3c-.8 2.2-2.2 4.1-4.1 5.6l6.2 5.2C37.0 40.2 44 35 44 24c0-1.3-.1-2.6-.4-3.9z" />
      </svg>
      Continue with Google
    </button>
  );
}

function PhoneSignIn({ enabled }: { enabled: boolean }) {
  // The number we sent to. Null means we are still on step one.
  const [sentTo, setSentTo] = useState<string | null>(null);

  return sentTo ? (
    <CodeStep phone={sentTo} onChangeNumber={() => setSentTo(null)} />
  ) : (
    <PhoneStep enabled={enabled} onSent={setSentTo} />
  );
}

function PhoneStep({
  enabled,
  onSent,
}: {
  enabled: boolean;
  onSent: (phone: string) => void;
}) {
  const [state, action, pending] = useActionState(startPhoneSignIn, null);
  const [value, setValue] = useState("");

  /*
    useActionState's dispatch returns void, not the result, so the
    step cannot advance from the submit handler. The number that was
    sent is parked here instead, and the effect below moves on once
    the action reports success.
  */
  const submitted = useRef<string | null>(null);
  useEffect(() => {
    if (state?.ok && submitted.current) onSent(submitted.current);
  }, [state, onSent]);

  // Checked in the browser so the error lands before a round trip; the
  // action checks again, because this copy can be skipped.
  const normalised = normalizeUgPhone(value);
  const looksRight = normalised !== null;

  return (
    <form
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        const data = new FormData(e.currentTarget);
        submitted.current = normalised;
        startTransition(() => action(data));
      }}
      className="space-y-3"
    >
      <div className="space-y-1.5">
        <label htmlFor="phone" className="text-[13px] font-bold text-ink">
          Phone number
        </label>
        <div className="flex items-stretch overflow-hidden rounded-lg border-2 border-line focus-within:border-primary">
          {/*
            +256 is fixed rather than a country picker. Zubia lists
            property in Uganda; a dropdown of 200 countries would be
            200 wrong answers and one right one.
          */}
          <span className="flex items-center bg-surface px-3 text-[15px] font-bold text-ink">
            +256
          </span>
          <input
            id="phone"
            name="phone"
            type="tel"
            inputMode="numeric"
            autoComplete="tel-national"
            placeholder="772 123 456"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            disabled={!enabled}
            aria-invalid={value.length > 0 && !looksRight}
            className="h-14 min-w-0 flex-1 bg-white px-4 text-[15px] text-ink placeholder:text-subtle focus:outline-none disabled:bg-surface/60"
          />
        </div>
        {value.length > 0 && !looksRight && (
          <p className="text-[13px] text-destructive">
            Use a Ugandan number, e.g. 0772 123 456.
          </p>
        )}
      </div>

      <Feedback state={state} />

      <button
        type="submit"
        disabled={!enabled || pending || !looksRight}
        className="flex h-14 w-full items-center justify-center gap-2 rounded-lg bg-action text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:cursor-not-allowed disabled:opacity-55 disabled:hover:bg-action disabled:hover:text-ink"
      >
        {pending ? <Loader2 className="size-5 animate-spin" /> : <Phone className="size-4" />}
        Send me a code
      </button>
    </form>
  );
}

function CodeStep({
  phone,
  onChangeNumber,
}: {
  phone: string;
  onChangeNumber: () => void;
}) {
  const [state, action, pending] = useActionState(verifyPhoneCode, null);

  return (
    <form
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        const data = new FormData(e.currentTarget);
        startTransition(() => action(data));
      }}
      className="space-y-3"
    >
      <p className="text-[13px] leading-relaxed text-ink">
        We sent a 6-digit code to{" "}
        <span className="font-bold">{formatPhone(phone)}</span>.
      </p>

      <div className="space-y-1.5">
        <label htmlFor="code" className="text-[13px] font-bold text-ink">
          Code
        </label>
        <input
          id="code"
          name="code"
          inputMode="numeric"
          autoComplete="one-time-code"
          maxLength={6}
          placeholder="______"
          className="h-14 w-full rounded-lg border-2 border-line bg-white px-4 text-center text-[20px] font-bold tracking-[0.5em] text-ink placeholder:tracking-[0.3em] placeholder:text-subtle focus:border-primary focus:outline-none"
        />
      </div>

      <Feedback state={state} />

      <button
        type="submit"
        disabled={pending}
        className="flex h-14 w-full items-center justify-center gap-2 rounded-lg bg-action text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:opacity-55"
      >
        {pending && <Loader2 className="size-5 animate-spin" />}
        Verify and sign in
      </button>

      <button
        type="button"
        onClick={onChangeNumber}
        className="h-11 w-full text-[13px] font-semibold text-primary hover:underline"
      >
        Use a different number
      </button>
    </form>
  );
}

function Feedback({ state }: { state: AuthResult | null }) {
  if (!state || state.ok) return null;
  return (
    <p role="alert" className="rounded-lg bg-destructive/10 px-3 py-2 text-[13px] text-destructive">
      {state.message}
    </p>
  );
}
