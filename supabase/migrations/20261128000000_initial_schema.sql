-- What's In Store — initial schema
-- Shoppers report stock at stores; store owners/staff (via store_members) post official updates.
-- Every table has RLS enabled and explicit grants (auto-grant to the Data API is off).

create extension if not exists postgis with schema extensions;
create extension if not exists pg_trgm with schema extensions;

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.stock_level as enum ('none', 'few', 'some', 'lots');
create type public.member_role as enum ('owner', 'staff');
create type public.claim_status as enum ('pending', 'approved', 'rejected');
create type public.claim_method as enum ('store_phone', 'store_email', 'in_store_code', 'other');
create type public.request_status as enum ('open', 'answered', 'cancelled');
create type public.store_post_kind as enum ('new_arrival', 'restock', 'sold_out', 'special', 'announcement');

-- ---------------------------------------------------------------------------
-- Shared helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles — one per auth user, created automatically on sign-up
-- ---------------------------------------------------------------------------
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  username     text unique check (username ~ '^[A-Za-z0-9_.]{3,30}$'),
  display_name text check (char_length(display_name) <= 60),
  avatar_path  text,
  wants_owner  boolean not null default false,  -- answered "I'm a store owner" at sign-up
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name, wants_owner)
  values (
    new.id,
    new.raw_user_meta_data ->> 'display_name',
    coalesce((new.raw_user_meta_data ->> 'wants_owner')::boolean, false)
  );
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- stores — imported from OpenStreetMap or added by users
-- ---------------------------------------------------------------------------
create table public.stores (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 1 and 120),
  category    text,
  address     text,
  city        text not null,
  province    text,
  location    extensions.geography(Point, 4326) not null,
  osm_id      text unique,              -- e.g. 'node/123456' when imported from OSM
  phone       text,
  website     text,
  hours       jsonb,
  is_claimed  boolean not null default false,  -- maintained by trigger on store_members
  created_by  uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

create index stores_location_idx on public.stores using gist (location);
create index stores_name_trgm_idx on public.stores using gin (name extensions.gin_trgm_ops);
create index stores_city_idx on public.stores (lower(city));

create trigger stores_updated_at before update on public.stores
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- store_members — owners and staff. Owner rows are created only when a claim is
-- approved (service role); owners can add/remove staff.
-- ---------------------------------------------------------------------------
create table public.store_members (
  store_id   uuid not null references public.stores (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  role       public.member_role not null,
  created_at timestamptz not null default now(),
  primary key (store_id, user_id)
);

create index store_members_user_idx on public.store_members (user_id);

-- security definer so RLS policies can call it without recursing into store_members' own policies
create or replace function public.is_store_member(p_store_id uuid, p_roles public.member_role[] default array['owner','staff']::public.member_role[])
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.store_members
    where store_id = p_store_id and user_id = auth.uid() and role = any (p_roles)
  );
$$;

create or replace function public.refresh_store_claimed()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_store uuid := coalesce(new.store_id, old.store_id);
begin
  update public.stores
  set is_claimed = exists (
    select 1 from public.store_members where store_id = v_store and role = 'owner'
  )
  where id = v_store;
  return null;
end;
$$;

create trigger store_members_claimed after insert or update or delete on public.store_members
  for each row execute function public.refresh_store_claimed();

-- ---------------------------------------------------------------------------
-- store_claims — "this is my store" requests, reviewed by an admin
-- ---------------------------------------------------------------------------
create table public.store_claims (
  id          uuid primary key default gen_random_uuid(),
  store_id    uuid not null references public.stores (id) on delete cascade,
  user_id     uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  method      public.claim_method not null,
  contact     text,          -- phone/email the owner gave for verification
  notes       text check (char_length(notes) <= 1000),
  status      public.claim_status not null default 'pending',
  created_at  timestamptz not null default now(),
  reviewed_at timestamptz
);

create unique index store_claims_one_pending on public.store_claims (store_id, user_id)
  where status = 'pending';

-- ---------------------------------------------------------------------------
-- products — barcode for cross-store items, otherwise scoped to one store
-- ---------------------------------------------------------------------------
create table public.products (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 1 and 160),
  brand       text,
  barcode     text check (barcode ~ '^[0-9]{8,14}$'),
  store_id    uuid references public.stores (id) on delete cascade,
  category    text,
  description text check (char_length(description) <= 2000),
  size        text,
  color       text,
  flavor      text,
  image_path  text,
  created_by  uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  constraint products_barcode_or_store check (barcode is not null or store_id is not null)
);

create unique index products_barcode_unique on public.products (barcode)
  where barcode is not null and deleted_at is null;
create index products_store_idx on public.products (store_id);
create index products_name_trgm_idx on public.products using gin (name extensions.gin_trgm_ops);

create trigger products_updated_at before update on public.products
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- stock_reports — "seen at store X at time T"; official when posted by a member
-- ---------------------------------------------------------------------------
create table public.stock_reports (
  id          uuid primary key default gen_random_uuid(),
  product_id  uuid not null references public.products (id) on delete cascade,
  store_id    uuid not null references public.stores (id) on delete cascade,
  reporter_id uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  stock_level public.stock_level,
  quantity    integer check (quantity >= 0),
  price       numeric(10, 2) check (price >= 0),
  photo_path  text,
  note        text check (char_length(note) <= 500),
  is_official boolean not null default false,  -- set by trigger, never by the client
  created_at  timestamptz not null default now()
);

create index stock_reports_product_store_idx on public.stock_reports (product_id, store_id, created_at desc);
create index stock_reports_store_idx on public.stock_reports (store_id, created_at desc);

create or replace function public.stock_report_before_insert()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.is_official := exists (
    select 1 from public.store_members
    where store_id = new.store_id and user_id = new.reporter_id
  );
  new.created_at := now();
  return new;
end;
$$;

create trigger stock_reports_before_insert before insert on public.stock_reports
  for each row execute function public.stock_report_before_insert();

-- ---------------------------------------------------------------------------
-- report_confirmations — "still there" / "gone"
-- ---------------------------------------------------------------------------
create table public.report_confirmations (
  report_id   uuid not null references public.stock_reports (id) on delete cascade,
  user_id     uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  still_there boolean not null,
  created_at  timestamptz not null default now(),
  primary key (report_id, user_id)
);

-- ---------------------------------------------------------------------------
-- requests — "can someone check X at store Y?" (visible to everyone)
-- ---------------------------------------------------------------------------
create table public.requests (
  id                 uuid primary key default gen_random_uuid(),
  product_id         uuid not null references public.products (id) on delete cascade,
  store_id           uuid not null references public.stores (id) on delete cascade,
  requester_id       uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  status             public.request_status not null default 'open',
  answered_report_id uuid references public.stock_reports (id) on delete set null,
  created_at         timestamptz not null default now(),
  answered_at        timestamptz
);

create unique index requests_one_open_per_user on public.requests (requester_id, product_id, store_id)
  where status = 'open';
create index requests_open_by_store on public.requests (store_id, created_at desc)
  where status = 'open';

-- a new stock report answers every open request for that product at that store
create or replace function public.answer_open_requests()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.requests
  set status = 'answered', answered_report_id = new.id, answered_at = now()
  where product_id = new.product_id and store_id = new.store_id and status = 'open';
  return null;
end;
$$;

create trigger stock_reports_answer_requests after insert on public.stock_reports
  for each row execute function public.answer_open_requests();

-- ---------------------------------------------------------------------------
-- follows / watches — drive notifications
-- ---------------------------------------------------------------------------
create table public.follows (
  user_id    uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  store_id   uuid not null references public.stores (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, store_id)
);

create index follows_store_idx on public.follows (store_id);

create table public.watches (
  user_id    uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  product_id uuid not null references public.products (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create index watches_product_idx on public.watches (product_id);

-- follower count without exposing who follows
create or replace function public.store_follower_count(p_store_id uuid)
returns bigint language sql stable security definer set search_path = '' as $$
  select count(*) from public.follows where store_id = p_store_id;
$$;

-- ---------------------------------------------------------------------------
-- store_posts — owner/staff announcements to followers
-- ---------------------------------------------------------------------------
create table public.store_posts (
  id         uuid primary key default gen_random_uuid(),
  store_id   uuid not null references public.stores (id) on delete cascade,
  author_id  uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  kind       public.store_post_kind not null,
  title      text not null check (char_length(title) between 1 and 120),
  body       text check (char_length(body) <= 2000),
  photo_path text,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index store_posts_store_idx on public.store_posts (store_id, created_at desc);

create trigger store_posts_updated_at before update on public.store_posts
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Nearby stores
-- ---------------------------------------------------------------------------
create or replace function public.stores_near(p_lat double precision, p_lng double precision, p_radius_m double precision default 10000)
returns table (id uuid, name text, category text, address text, city text, is_claimed boolean, distance_m double precision)
language sql stable set search_path = '' as $$
  select s.id, s.name, s.category, s.address, s.city, s.is_claimed,
         extensions.st_distance(s.location, extensions.st_point(p_lng, p_lat)::extensions.geography) as distance_m
  from public.stores s
  where s.deleted_at is null
    and extensions.st_dwithin(s.location, extensions.st_point(p_lng, p_lat)::extensions.geography, p_radius_m)
  order by distance_m
  limit 200;
$$;

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.profiles             enable row level security;
alter table public.stores               enable row level security;
alter table public.store_members        enable row level security;
alter table public.store_claims         enable row level security;
alter table public.products             enable row level security;
alter table public.stock_reports        enable row level security;
alter table public.report_confirmations enable row level security;
alter table public.requests             enable row level security;
alter table public.follows              enable row level security;
alter table public.watches              enable row level security;
alter table public.store_posts          enable row level security;

-- profiles: public usernames; edit only your own
create policy profiles_read on public.profiles for select using (true);
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- stores: anyone reads; signed-in users add; owners edit details
create policy stores_read on public.stores for select using (deleted_at is null);
create policy stores_insert on public.stores for insert to authenticated
  with check (created_by = auth.uid() and is_claimed = false);
create policy stores_update_owner on public.stores for update to authenticated
  using (public.is_store_member(id, array['owner']::public.member_role[]))
  with check (public.is_store_member(id, array['owner']::public.member_role[]));

-- store_members: public (powers "verified" badges / staff lists); owners manage staff
create policy store_members_read on public.store_members for select using (true);
create policy store_members_owner_adds_staff on public.store_members for insert to authenticated
  with check (role = 'staff' and public.is_store_member(store_id, array['owner']::public.member_role[]));
create policy store_members_remove on public.store_members for delete to authenticated
  using (
    (role = 'staff' and public.is_store_member(store_id, array['owner']::public.member_role[]))
    or (role = 'staff' and user_id = auth.uid())
  );

-- store_claims: private to the claimant; approval happens with the service role
create policy store_claims_insert_own on public.store_claims for insert to authenticated
  with check (user_id = auth.uid() and status = 'pending' and reviewed_at is null);
create policy store_claims_read_own on public.store_claims for select to authenticated
  using (user_id = auth.uid());

-- products: anyone reads; signed-in users add; creator or store members edit
create policy products_read on public.products for select using (deleted_at is null);
create policy products_insert on public.products for insert to authenticated
  with check (created_by = auth.uid());
create policy products_update on public.products for update to authenticated
  using (created_by = auth.uid() or (store_id is not null and public.is_store_member(store_id)))
  with check (created_by = auth.uid() or (store_id is not null and public.is_store_member(store_id)));

-- stock_reports: anyone reads; signed-in users post as themselves; delete own
create policy stock_reports_read on public.stock_reports for select using (true);
create policy stock_reports_insert on public.stock_reports for insert to authenticated
  with check (reporter_id = auth.uid());
create policy stock_reports_delete_own on public.stock_reports for delete to authenticated
  using (reporter_id = auth.uid());

-- report_confirmations: anyone reads; manage your own
create policy confirmations_read on public.report_confirmations for select using (true);
create policy confirmations_insert on public.report_confirmations for insert to authenticated
  with check (user_id = auth.uid());
create policy confirmations_update on public.report_confirmations for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy confirmations_delete on public.report_confirmations for delete to authenticated
  using (user_id = auth.uid());

-- requests: anyone reads (open requests feed); create/cancel your own
create policy requests_read on public.requests for select using (true);
create policy requests_insert on public.requests for insert to authenticated
  with check (requester_id = auth.uid() and status = 'open');
create policy requests_cancel_own on public.requests for update to authenticated
  using (requester_id = auth.uid() and status = 'open')
  with check (requester_id = auth.uid() and status = 'cancelled');

-- follows / watches: private to the user
create policy follows_own on public.follows for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy watches_own on public.watches for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- store_posts: anyone reads; members of that store write
create policy store_posts_read on public.store_posts for select using (deleted_at is null);
create policy store_posts_insert on public.store_posts for insert to authenticated
  with check (author_id = auth.uid() and public.is_store_member(store_id));
create policy store_posts_update on public.store_posts for update to authenticated
  using (public.is_store_member(store_id)) with check (public.is_store_member(store_id));
create policy store_posts_delete on public.store_posts for delete to authenticated
  using (public.is_store_member(store_id));

-- ---------------------------------------------------------------------------
-- Grants (Data API auto-grant is off — grant exactly what the policies need)
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;

grant select on public.profiles, public.stores, public.store_members, public.products,
  public.stock_reports, public.report_confirmations, public.requests, public.store_posts
  to anon, authenticated;

grant update (username, display_name, avatar_path) on public.profiles to authenticated;
grant insert on public.stores to authenticated;
grant update (name, category, address, phone, website, hours) on public.stores to authenticated;
grant insert, delete on public.store_members to authenticated;
grant select, insert on public.store_claims to authenticated;
grant insert, update on public.products to authenticated;
grant insert, delete on public.stock_reports to authenticated;
grant insert, update, delete on public.report_confirmations to authenticated;
grant insert on public.requests to authenticated;
grant update (status) on public.requests to authenticated;
grant select, insert, delete on public.follows, public.watches to authenticated;
grant insert, update, delete on public.store_posts to authenticated;

grant execute on function public.stores_near(double precision, double precision, double precision) to anon, authenticated;
grant execute on function public.store_follower_count(uuid) to anon, authenticated;
grant execute on function public.is_store_member(uuid, public.member_role[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Storage: public photo bucket; users upload only under their own folder
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 1048576, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy photos_upload_own on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy photos_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
