"use client";

import { Loader2 } from "lucide-react";
import { startTransition, useActionState, useState } from "react";
import { createOwnListing } from "@/app/(site)/account/listings/actions";
import { Dropdown } from "@/components/Dropdown";
import { DISTRICTS } from "@/lib/search";

/*
  The agent's submission form.

  Deliberately short. It asks for the six things a listing cannot be
  published without, and nothing else: photos, rental terms and
  coordinates come later, on the edit screen, once the listing exists.
  A twenty-field form on the first screen is how people abandon before
  they have given you anything at all.

  There is no status field, and there is no hidden one either. The
  action always writes 'pending' — an agent cannot publish straight to
  the site, and that is enforced on the server, not here.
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

export function NewListingForm() {
  const [state, action, pending] = useActionState(createOwnListing, null);
  const [type, setType] = useState("rent");
  const [district, setDistrict] = useState(DISTRICTS[0]);
  const [tenure, setTenure] = useState("mailo");

  return (
    <form
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        const data = new FormData(e.currentTarget);
        startTransition(() => action(data));
      }}
      className="space-y-4"
    >
      <Field id="title" label="Title" placeholder="e.g. Two bedroom in Ntinda" error={state?.errors?.title} />

      <Choice label="What is it?" error={state?.errors?.type}>
        <Dropdown name="type" ariaLabel="What is it?" value={type} onValueChange={setType} options={TYPES} />
      </Choice>

      <div className="grid gap-4 sm:grid-cols-2">
        <Choice label="District" error={state?.errors?.district}>
          <Dropdown
            name="district"
            ariaLabel="District"
            value={district}
            onValueChange={setDistrict}
            options={DISTRICTS.map((d) => ({ value: d, label: d }))}
          />
        </Choice>
        <Field id="area" label="Area" placeholder="e.g. Ntinda" error={state?.errors?.area} />
      </div>

      <Field
        id="priceUGX"
        label={type === "rent" ? "Rent per month (UGX)" : "Price (UGX)"}
        inputMode="numeric"
        placeholder="e.g. 800000"
        error={state?.errors?.priceUGX}
      />

      <Field
        id="sizeDecimals"
        label="Plot size (decimals)"
        inputMode="decimal"
        placeholder="e.g. 25"
        error={state?.errors?.sizeDecimals}
      />
      <p className="-mt-2 text-[12px] text-subtle">
        100 decimals is one acre. For a room or flat, give the size of the
        plot it sits on.
      </p>

      <Choice label="Land tenure" error={state?.errors?.tenure}>
        <Dropdown name="tenure" ariaLabel="Land tenure" value={tenure} onValueChange={setTenure} options={TENURES} />
        <p className="mt-1 text-[12px] text-subtle">
          Buyers check this first. Getting it wrong wastes everyone&apos;s trip.
        </p>
      </Choice>

      <div className="space-y-1.5">
        <label htmlFor="description" className="text-[13px] font-bold text-ink">
          Description
        </label>
        <textarea
          id="description"
          name="description"
          rows={5}
          aria-invalid={!!state?.errors?.description}
          placeholder="What is it like, what is nearby, what is included?"
          className="w-full rounded-lg border-2 border-line bg-white px-3 py-2.5 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
        />
        {state?.errors?.description && (
          <p className="text-[13px] text-destructive">{state.errors.description}</p>
        )}
      </div>

      {/* Quota refusals arrive here, not as a field error — they are
          about the account, not about anything that was typed. */}
      {state && !state.ok && !state.errors && (
        <p role="alert" className="rounded-lg bg-destructive/10 px-3 py-2 text-[13px] leading-relaxed text-destructive">
          {state.message}
        </p>
      )}

      <button
        type="submit"
        disabled={pending}
        className="flex h-12 w-full items-center justify-center gap-2 rounded-lg bg-action text-[15px] font-bold text-ink transition-colors hover:bg-action-dark hover:text-white disabled:opacity-60"
      >
        {pending && <Loader2 className="size-5 animate-spin" />}
        Send for review
      </button>
      <p className="text-center text-[12px] text-subtle">
        You can add photos once it is created.
      </p>
    </form>
  );
}

function Field({
  id,
  label,
  error,
  ...props
}: React.ComponentProps<"input"> & { id: string; label: string; error?: string }) {
  return (
    <div className="space-y-1.5">
      <label htmlFor={id} className="text-[13px] font-bold text-ink">{label}</label>
      <input
        id={id}
        name={id}
        aria-invalid={!!error}
        className="h-12 w-full rounded-lg border-2 border-line bg-white px-3 text-[15px] text-ink placeholder:text-subtle focus:border-primary focus:outline-none aria-[invalid=true]:border-destructive"
        {...props}
      />
      {error && <p className="text-[13px] text-destructive">{error}</p>}
    </div>
  );
}

function Choice({
  label,
  error,
  children,
}: {
  label: string;
  error?: string;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-1.5">
      <span className="block text-[13px] font-bold text-ink">{label}</span>
      {children}
      {error && <p className="text-[13px] text-destructive">{error}</p>}
    </div>
  );
}
