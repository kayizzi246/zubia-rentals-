"use client";

import { ArrowRight, Loader2 } from "lucide-react";
import { startTransition, useActionState, useState } from "react";
import { createOwnListing } from "@/app/(site)/account/listings/actions";
import { Dropdown } from "@/components/Dropdown";
import { ListingPreview } from "@/components/account/ListingPreview";
import { SplitShell, StepBar } from "@/components/shell/SplitShell";
import { DISTRICTS } from "@/lib/search";

/*
  Adding a listing, one question at a time.

  It was a single column of eight fields. Agents abandon those: the
  form shows everything it wants before you have answered anything,
  and the first impression is work rather than progress.

  Four steps, each a question with one or two answers, and the card
  on the right filling in as you go. The server action is unchanged —
  the wizard accumulates answers and submits the same FormData at the
  end, so validation, the quota check and the ownership rules all stay
  exactly where they were.

  Nothing is validated per step beyond "is this answered". Guessing at
  rules the server already owns is how the two drift apart; the server
  is the one that refuses, and its errors come back onto the step
  that owns the field.
*/

const TYPES = [
  { value: "rent", label: "To rent" },
  { value: "buy", label: "For sale" },
  { value: "land", label: "Land for sale" },
];

const TENURES = [
  { value: "mailo", label: "Mailo" },
  { value: "freehold", label: "Freehold" },
  { value: "leasehold", label: "Leasehold" },
  { value: "kibanja", label: "Kibanja" },
  { value: "condominium", label: "Condominium" },
];

const TOTAL = 4;

export function NewListingWizard() {
  const [state, action, pending] = useActionState(createOwnListing, null);
  const [step, setStep] = useState(1);

  const [type, setType] = useState("rent");
  const [district, setDistrict] = useState(DISTRICTS[0]);
  const [area, setArea] = useState("");
  const [title, setTitle] = useState("");
  const [price, setPrice] = useState("");
  const [size, setSize] = useState("");
  const [tenure, setTenure] = useState("mailo");
  const [description, setDescription] = useState("");

  const err = state?.errors ?? {};

  /** Enough to move on. The server still decides what is acceptable. */
  const canContinue =
    step === 1
      ? Boolean(type)
      : step === 2
        ? district !== "" && area.trim().length >= 2
        : step === 3
          ? title.trim().length >= 6 && Number(price) > 0 && Number(size) > 0
          : description.trim().length >= 20;

  function submit() {
    const data = new FormData();
    data.set("type", type);
    data.set("district", district);
    data.set("area", area);
    data.set("title", title);
    data.set("priceUGX", price);
    data.set("sizeDecimals", size);
    data.set("tenure", tenure);
    data.set("description", description);
    startTransition(() => action(data));
  }

  return (
    <SplitShell
      aside={
        <ListingPreview
          title={title}
          area={area}
          district={district}
          priceUGX={Number(price) || 0}
          type={type}
        />
      }
    >
      <StepBar
        step={step}
        total={TOTAL}
        onBack={step > 1 ? () => setStep((s) => s - 1) : undefined}
      />

      <form
        noValidate
        onSubmit={(e) => {
          e.preventDefault();
          if (step < TOTAL) {
            setStep((s) => s + 1);
            return;
          }
          submit();
        }}
        className="mt-7"
      >
        {step === 1 && (
          <Question
            title="What are you listing?"
            hint="This decides what buyers see and how it is filtered."
          >
            <Dropdown
              ariaLabel="What are you listing"
              value={type}
              onValueChange={setType}
              options={TYPES}
              triggerClassName="min-h-14 text-[15px]"
            />
            <FieldError message={err.type} />
          </Question>
        )}

        {step === 2 && (
          <Question
            title="Where is it?"
            hint="The area is what people search. Write it the way locals say it."
          >
            <Labelled label="District">
              <Dropdown
                ariaLabel="District"
                value={district}
                onValueChange={setDistrict}
                options={DISTRICTS.map((d) => ({ value: d, label: d }))}
                triggerClassName="min-h-14 text-[15px]"
              />
            </Labelled>
            <FieldError message={err.district} />
            <Labelled label="Area">
              <Input
                value={area}
                onChange={setArea}
                placeholder="e.g. Ntinda"
                invalid={!!err.area}
              />
            </Labelled>
            <FieldError message={err.area} />
          </Question>
        )}

        {step === 3 && (
          <Question
            title="What is it, and how much?"
            hint="Be exact about the price. It is the first thing anyone checks."
          >
            <Labelled label="Title">
              <Input
                value={title}
                onChange={setTitle}
                placeholder="e.g. Two bedroom in Ntinda"
                invalid={!!err.title}
              />
            </Labelled>
            <FieldError message={err.title} />
            <div className="grid gap-4 sm:grid-cols-2">
              <Labelled
                label={type === "rent" ? "Rent per month (UGX)" : "Price (UGX)"}
              >
                <Input
                  value={price}
                  onChange={(v) => setPrice(v.replace(/[^0-9]/g, ""))}
                  placeholder="800000"
                  inputMode="numeric"
                  invalid={!!err.priceUGX}
                />
              </Labelled>
              <Labelled label="Plot size (decimals)">
                <Input
                  value={size}
                  onChange={(v) => setSize(v.replace(/[^0-9.]/g, ""))}
                  placeholder="25"
                  inputMode="decimal"
                  invalid={!!err.sizeDecimals}
                />
              </Labelled>
            </div>
            <FieldError message={err.priceUGX ?? err.sizeDecimals} />
            <p className="text-[12px] text-subtle">
              100 decimals is one acre. For a room or flat, give the plot it
              sits on.
            </p>
          </Question>
        )}

        {step === 4 && (
          <Question
            title="Tell buyers about it"
            hint="What is it like, what is nearby, what is included?"
          >
            <Labelled label="Land tenure">
              <Dropdown
                ariaLabel="Land tenure"
                value={tenure}
                onValueChange={setTenure}
                options={TENURES}
                triggerClassName="min-h-14 text-[15px]"
              />
              <p className="mt-1 text-[12px] text-subtle">
                Buyers check this first. Getting it wrong wastes the trip.
              </p>
            </Labelled>
            <FieldError message={err.tenure} />
            <Labelled label="Description">
              <textarea
                rows={5}
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                aria-invalid={!!err.description}
                placeholder="Quiet compound, piped water, five minutes from the stage…"
                className="w-full rounded-lg border-2 border-line bg-white px-4 py-3 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
              />
            </Labelled>
            <FieldError message={err.description} />
          </Question>
        )}

        {/* Refusals about the account rather than a field — over
            quota, not an agent — land here, not on an input. */}
        {state && !state.ok && !state.errors && (
          <p
            role="alert"
            className="mt-4 rounded-lg bg-destructive/10 px-3 py-2 text-[13px] leading-relaxed text-destructive"
          >
            {state.message}
          </p>
        )}

        <button
          type="submit"
          disabled={!canContinue || pending}
          className="mt-7 flex h-13 w-full items-center justify-center gap-2 rounded-lg bg-action py-3.5 text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:cursor-not-allowed disabled:opacity-55 disabled:hover:bg-action disabled:hover:text-ink"
        >
          {pending && <Loader2 className="size-5 animate-spin" />}
          {step < TOTAL ? "Continue" : "Send for review"}
          {!pending && <ArrowRight className="size-4" aria-hidden="true" />}
        </button>

        {step === TOTAL && (
          <p className="mt-3 text-center text-[12px] text-subtle">
            Zubia checks every listing before it goes live. You can add photos
            once it is created.
          </p>
        )}
      </form>
    </SplitShell>
  );
}

function Question({
  title,
  hint,
  children,
}: {
  title: string;
  hint: string;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-4">
      <div>
        <h1 className="font-display text-[30px] font-black leading-[1.1] tracking-[-0.03em] text-ink">
          {title}
        </h1>
        <p className="mt-2 text-[14px] leading-relaxed text-subtle">{hint}</p>
      </div>
      {children}
    </div>
  );
}

function Labelled({
  label,
  children,
}: {
  label: string;
  children: React.ReactNode;
}) {
  return (
    <label className="block space-y-1.5">
      <span className="block text-[13px] font-bold text-ink">{label}</span>
      {children}
    </label>
  );
}

function Input({
  value,
  onChange,
  placeholder,
  inputMode,
  invalid,
}: {
  value: string;
  onChange: (v: string) => void;
  placeholder: string;
  inputMode?: "numeric" | "decimal";
  invalid?: boolean;
}) {
  return (
    <input
      value={value}
      onChange={(e) => onChange(e.target.value)}
      placeholder={placeholder}
      inputMode={inputMode}
      aria-invalid={invalid}
      className="h-14 w-full rounded-lg border-2 border-line bg-white px-4 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
    />
  );
}

function FieldError({ message }: { message?: string }) {
  if (!message) return null;
  return <p className="text-[13px] text-destructive">{message}</p>;
}
