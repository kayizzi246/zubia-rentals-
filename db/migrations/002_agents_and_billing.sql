-- Agent accounts, plans, subscriptions and payments.
--
-- WHAT THIS IS FOR
--
-- Until now the database could describe a property and an admin, and
-- nothing else. There was no way to say who an agent is, what they have
-- paid for, or which enquiries belong to them. Every price on /pricing
-- was therefore a promise with no record behind it.
--
-- This migration adds the records. It does not add a payment provider,
-- and it deliberately does not grant anybody anything: entitlement is a
-- question the application asks (web/lib/permissions.ts), and the answer
-- now has somewhere to come from.
--
-- A NOTE ON MONEY COLUMNS
--
-- Amounts are bigint minor units -- Uganda shillings have no subunit in
-- practice, so these are whole shillings. Never floats: a float cannot
-- hold 120000.00 exactly in every operation, and a billing system that
-- is out by a shilling is a billing system nobody trusts.
--
-- A NOTE ON TIME
--
-- Every period is a half-open range [starts_at, ends_at). A subscription
-- is active when now() falls inside it and status says so. Storing the
-- end rather than computing it from the start means a plan price or
-- length can change tomorrow without rewriting history.

begin;

-------------------------------------------------------------------------------
-- Enums
-------------------------------------------------------------------------------

-- Who an agent account represents. Mirrors seller_type, but that one
-- describes a listing and this one describes an account; they answer
-- different questions and will drift apart.
create type public.agent_kind as enum ('individual', 'agency', 'developer');

-- Verification is a claim Zubia makes about a real person, so it is a
-- state with an audit trail, not a boolean somebody flips.
create type public.verification_status as enum (
  'unverified',
  'pending',
  'verified',
  'rejected'
);

-- How a plan is billed. 'one_off' covers a single paid listing or a
-- boost; the others recur.
create type public.plan_interval as enum ('one_off', 'monthly', 'yearly');

-- 'trialing' and 'active' both mean "entitled". 'past_due' means a
-- renewal failed but access has not been cut yet -- mobile money fails
-- often enough (no float, no network) that cutting instantly would lose
-- paying customers to a bad afternoon.
create type public.subscription_status as enum (
  'trialing',
  'active',
  'past_due',
  'canceled',
  'expired'
);

-- Mobile money is asynchronous: the customer approves on their handset
-- long after the request. 'pending' is the normal state for a minute or
-- two, and only the provider's callback moves it on.
create type public.payment_status as enum (
  'pending',
  'succeeded',
  'failed',
  'refunded'
);

-- What a payment bought. Kept separate from plans so a one-off boost or
-- a title check can be paid for without inventing a plan row for each.
create type public.purchase_kind as enum (
  'subscription',
  'listing_fee',
  'boost',
  'title_check'
);

-------------------------------------------------------------------------------
-- Agent profiles
-------------------------------------------------------------------------------

-- One row per agent account. Separate from users rather than more
-- columns on it: most users are not agents, and a wide table of mostly
-- nulls hides which fields are actually required of whom.
create table public.agent_profiles (
  id uuid primary key default gen_random_uuid(),
  -- One profile per account. Cascade: deleting the account deletes the
  -- profile, because a profile with no owner cannot be administered.
  user_id uuid not null unique references public.users (id) on delete cascade,
  kind public.agent_kind not null default 'individual',
  -- What appears on listings and in the directory. Falls back to the
  -- user's full_name in the application when null.
  display_name text not null check (char_length(display_name) between 2 and 120),
  -- Public contact. Separate from users.phone, which is the login
  -- contact: an agency publishes an office line, not a personal one.
  public_phone text check (public_phone is null or char_length(public_phone) <= 30),
  public_email text check (public_email is null or char_length(public_email) <= 200),
  whatsapp text check (whatsapp is null or char_length(whatsapp) <= 30),
  bio text check (bio is null or char_length(bio) <= 2000),
  logo_url text,
  -- Districts they work in, for the directory. Plain text[] to match
  -- listings.photos; districts are a short closed list held in the app.
  service_areas text[] not null default '{}',
  -- Licence or company registration. Nullable: an individual broker in
  -- Kampala often has neither, and refusing them an account would empty
  -- the marketplace.
  licence_number text check (licence_number is null or char_length(licence_number) <= 60),
  verification public.verification_status not null default 'unverified',
  verified_at timestamptz,
  -- Who at Zubia verified them, for the audit trail.
  verified_by uuid references public.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- A verified profile must record when and by whom. Without this the
  -- badge is just a boolean again, with no way to answer "who said so".
  constraint agent_profiles_verified_has_trail check (
    verification <> 'verified' or (verified_at is not null and verified_by is not null)
  )
);

create index agent_profiles_verification_idx on public.agent_profiles (verification);
-- The directory lists verified agents first, then by name.
create index agent_profiles_display_name_idx on public.agent_profiles (lower(display_name));

create trigger agent_profiles_touch
  before update on public.agent_profiles
  for each row execute function public.touch_updated_at();

-------------------------------------------------------------------------------
-- Plans
-------------------------------------------------------------------------------

-- What /pricing sells, as data rather than a const array in a page
-- component. The server could not previously answer "what does Agent
-- Pro cost" because only the browser knew.
create table public.plans (
  -- A stable slug, not a uuid: it appears in URLs and in support
  -- conversations, and 'agent_pro' survives a reseed where a uuid does not.
  id text primary key check (id ~ '^[a-z0-9_]{2,40}$'),
  name text not null check (char_length(name) between 2 and 80),
  description text,
  price_ugx bigint not null check (price_ugx >= 0),
  billing public.plan_interval not null,
  -- Null means unlimited. Zero would mean "no listings allowed", which
  -- is a different thing and worth being able to say.
  listing_quota integer check (listing_quota is null or listing_quota >= 0),
  photo_quota integer check (photo_quota is null or photo_quota >= 0),
  trial_days integer not null default 0 check (trial_days >= 0),
  -- What the plan grants, checked by the application.
  grants_verified_badge boolean not null default false,
  grants_agent_profile boolean not null default false,
  grants_lead_reports boolean not null default false,
  grants_priority_placement boolean not null default false,
  -- Retired plans stay for the subscriptions that reference them.
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index plans_active_idx on public.plans (active, sort_order);

create trigger plans_touch
  before update on public.plans
  for each row execute function public.touch_updated_at();

-------------------------------------------------------------------------------
-- Subscriptions
-------------------------------------------------------------------------------

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  -- Restrict, not cascade: deleting a plan someone is paying for would
  -- erase the record of what they bought.
  plan_id text not null references public.plans (id) on delete restrict,
  status public.subscription_status not null default 'trialing',
  -- The current paid period. Half-open: active while now() < ends_at.
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  trial_ends_at timestamptz,
  -- Set when someone cancels; they keep access until ends_at.
  canceled_at timestamptz,
  -- The provider's own id for the recurring arrangement, when it has
  -- one. Mobile money often has no such concept and this stays null.
  provider text check (provider is null or char_length(provider) <= 40),
  provider_ref text check (provider_ref is null or char_length(provider_ref) <= 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint subscriptions_period_ordered check (ends_at > starts_at)
);

-- The query every entitlement check makes: this user's live subscription.
create index subscriptions_user_live_idx
  on public.subscriptions (user_id, ends_at desc)
  where status in ('trialing', 'active', 'past_due');

-- At most one live subscription per user. Two would make "which plan am
-- I on" unanswerable, and the answer decides what somebody is allowed
-- to do.
create unique index subscriptions_one_live_per_user
  on public.subscriptions (user_id)
  where status in ('trialing', 'active', 'past_due');

create trigger subscriptions_touch
  before update on public.subscriptions
  for each row execute function public.touch_updated_at();

-------------------------------------------------------------------------------
-- Payments
-------------------------------------------------------------------------------

-- Every attempt to take money, successful or not. Failures are kept on
-- purpose: "it said it failed but the money left my account" is the
-- commonest mobile money support call, and it cannot be answered from a
-- table that only stores successes.
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.users (id) on delete set null,
  subscription_id uuid references public.subscriptions (id) on delete set null,
  -- What was bought, for one-off purchases that have no subscription.
  purchase public.purchase_kind not null,
  -- The listing a boost or listing fee applies to.
  listing_id text references public.listings (id) on delete set null,
  amount_ugx bigint not null check (amount_ugx > 0),
  currency text not null default 'UGX' check (char_length(currency) = 3),
  status public.payment_status not null default 'pending',
  provider text not null check (char_length(provider) between 2 and 40),
  -- The provider's transaction id. Unique per provider so a callback
  -- delivered twice cannot be applied twice -- mobile money gateways
  -- retry, and an idempotency key is the only defence.
  provider_ref text,
  -- What the customer paid with, as the provider reported it, e.g.
  -- 'mtn_momo', 'airtel_money', 'card'. Free text: gateways add methods.
  method text check (method is null or char_length(method) <= 40),
  -- The raw callback, kept verbatim. When a reconciliation disagrees
  -- with the provider, this is the evidence.
  provider_payload jsonb,
  failure_reason text,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint payments_succeeded_has_time check (
    status <> 'succeeded' or paid_at is not null
  )
);

create unique index payments_provider_ref_idx
  on public.payments (provider, provider_ref)
  where provider_ref is not null;
create index payments_user_idx on public.payments (user_id, created_at desc);
create index payments_status_idx on public.payments (status, created_at desc);

create trigger payments_touch
  before update on public.payments
  for each row execute function public.touch_updated_at();

-------------------------------------------------------------------------------
-- Listings: ownership, review trail, and paid placement
-------------------------------------------------------------------------------

-- owner_id already exists but was written once and never read. These
-- columns are what make it mean something.

-- When the agent sent it for review, as opposed to when the row was
-- created. A draft can sit for days before it is submitted.
alter table public.listings add column submitted_at timestamptz;
alter table public.listings add column reviewed_at timestamptz;
alter table public.listings add column reviewed_by uuid
  references public.users (id) on delete set null;
-- Shown to the agent. A rejection with no reason is a support ticket.
alter table public.listings add column rejection_reason text
  check (rejection_reason is null or char_length(rejection_reason) <= 500);

-- Paid placement, with an end. The existing `featured` boolean has no
-- expiry, so a boost somebody paid for a week of would run forever.
alter table public.listings add column boosted_until timestamptz;

-- When the listing stops being public. Null means it does not expire,
-- which is what every listing created before this migration was.
alter table public.listings add column expires_at timestamptz;

-- 001 indexed owner_id alone, back when nothing read the column. Every
-- agent-facing query is "my listings, by status", so the single-column
-- index is replaced rather than joined by a near-duplicate: two
-- overlapping indexes cost writes and buy nothing.
drop index if exists public.listings_owner_idx;
create index listings_owner_idx on public.listings (owner_id, status)
  where owner_id is not null;
create index listings_boosted_idx on public.listings (boosted_until)
  where boosted_until is not null;
create index listings_expires_idx on public.listings (expires_at)
  where expires_at is not null;

-------------------------------------------------------------------------------
-- Leads: route an enquiry to whoever owns the listing
-------------------------------------------------------------------------------

-- contact_messages had no owner, so every enquiry was visible only to a
-- global admin. An agent paying for leads could not see their own.
--
-- Denormalised on purpose: this is who the lead was FOR at the moment it
-- arrived. Reading it through listings.owner_id would silently re-route
-- old leads if a listing changed hands.
alter table public.contact_messages add column agent_id uuid
  references public.users (id) on delete set null;

-- Lets an agent mark their own leads done without touching the admin's
-- `handled` flag, which means "Zubia has dealt with this".
alter table public.contact_messages add column agent_read_at timestamptz;

create index contact_messages_agent_idx
  on public.contact_messages (agent_id, created_at desc)
  where agent_id is not null;

-------------------------------------------------------------------------------
-- Seed the plans that /pricing already advertises
-------------------------------------------------------------------------------

-- These match web/app/(site)/pricing/page.tsx as it stands. They are
-- seeded here so the server and the page cannot disagree; the page
-- should read from this table next.
insert into public.plans
  (id, name, description, price_ugx, billing, listing_quota, photo_quota,
   trial_days, grants_verified_badge, grants_agent_profile,
   grants_lead_reports, grants_priority_placement, sort_order)
values
  ('owner_free', 'Owner', 'One free listing for 30 days.',
   0, 'one_off', 1, 8, 0, false, false, false, false, 10),
  ('owner_extra', 'Extra listing', 'Each additional listing, live for 60 days.',
   20000, 'one_off', 1, 8, 0, false, false, false, false, 20),
  ('agent_pro_monthly', 'Agent Pro', 'Unlimited listings, verified badge, your own profile page.',
   120000, 'monthly', null, 20, 14, true, true, true, false, 30),
  ('agent_pro_yearly', 'Agent Pro (yearly)', 'Agent Pro, paid for a year.',
   1200000, 'yearly', null, 20, 14, true, true, true, false, 40),
  ('agency_monthly', 'Agency & Developer', 'Everything in Agent Pro, plus priority placement.',
   400000, 'monthly', null, 40, 0, true, true, true, true, 50),
  ('agency_yearly', 'Agency & Developer (yearly)', 'Agency, paid for a year.',
   4000000, 'yearly', null, 40, 0, true, true, true, true, 60);

commit;
