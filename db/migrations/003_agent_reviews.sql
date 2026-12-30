-- Reviews and star ratings for agents.
--
-- Written by signed-in people, one each per agent, and shown only after
-- somebody at Zubia has approved them. An agent's living depends on
-- these, so an unread insult or a rival's one star must not go straight
-- onto their page.
--
-- The agent is identified by agent_key, the seller name in lower case.
-- That is what the directory groups by (web/lib/data/agents.ts), because
-- most listings belong to no agent account to point a foreign key at.

begin;

create type public.review_status as enum ('pending', 'approved', 'rejected');

create table public.agent_reviews (
  id uuid primary key default gen_random_uuid(),
  agent_key text not null check (agent_key = lower(btrim(agent_key)) and agent_key <> ''),
  user_id uuid not null references public.users (id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  body text not null default '' check (char_length(body) <= 1000),
  status public.review_status not null default 'pending',
  reviewed_at timestamptz,
  reviewed_by uuid references public.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- One voice per person. Writing again replaces what they said before.
  unique (agent_key, user_id)
);

create index agent_reviews_public_idx
  on public.agent_reviews (agent_key, created_at desc)
  where status = 'approved';

create index agent_reviews_pending_idx
  on public.agent_reviews (created_at)
  where status = 'pending';

commit;
