-- What agents need to run their listings from the phone.

begin;

-- A landlord letting one room does not know the plot size or the land
-- tenure, and neither is ever shown on a rental. Asking lost people;
-- making something up would be worse. Sales and land still need both.
alter table public.listings alter column tenure drop not null;
alter table public.listings drop constraint listings_size_decimals_check;
alter table public.listings
  add constraint listings_size_decimals_check
    check (size_decimals > 0 or (type = 'rent' and size_decimals = 0)),
  add constraint listings_tenure_check
    check (tenure is not null or type = 'rent');

-- How often each listing was opened, and how often somebody went on to
-- WhatsApp or call. One row per listing per day (Kampala time): enough
-- for a graph, and nothing in it about who looked.
create table public.listing_stats (
  listing_id text not null references public.listings (id) on delete cascade,
  day date not null,
  views integer not null default 0 check (views >= 0),
  whatsapp integer not null default 0 check (whatsapp >= 0),
  calls integer not null default 0 check (calls >= 0),
  primary key (listing_id, day)
);

-- Free listings carry five photos.
update public.plans set photo_quota = 5 where id in ('owner_free', 'owner_extra');

commit;
