-- Variants, shared editing with history, owner suggestions, and listing views.
--
--   product  "Kirkland Organic Peanut Butter"     (name, brand, description, photo)
--    └─ variant  {size: 1 kg, flavor: Creamy}      (barcode; stock is reported per variant)
--
-- Anyone signed in can edit product details and add variants. Every change is logged in
-- product_edits (written by triggers, never by the app). Products of a claimed store can
-- only be edited by that store's team; everyone else sends a suggestion instead.
-- All tables are still empty, so columns are moved without migrating data.

-- ---------------------------------------------------------------------------
-- Stores added from the app don't have a map pin yet; Stage 1 adds a pin picker and the
-- OpenStreetMap import, which always sets one. stores_near() skips stores without one.
-- ---------------------------------------------------------------------------
alter table public.stores alter column location drop not null;

-- ---------------------------------------------------------------------------
-- Variant options: {"size": "1 kg", "flavor": "Creamy"} — lowercase keys, short text values
-- ---------------------------------------------------------------------------
create or replace function public.valid_variant_options(p_options jsonb)
returns boolean language sql immutable set search_path = '' as $$
  select jsonb_typeof(p_options) = 'object'
    and (select count(*) from jsonb_object_keys(p_options)) <= 8
    and not exists (
      select 1 from jsonb_each(p_options) e
      where e.key !~ '^[a-z][a-z_]{0,19}$'
         or jsonb_typeof(e.value) <> 'string'
         or char_length(e.value #>> '{}') not between 1 and 60
    );
$$;

-- ---------------------------------------------------------------------------
-- products: barcode and size/color/flavor move to variants
-- ---------------------------------------------------------------------------
alter table public.products drop constraint products_barcode_or_store;
drop index public.products_barcode_unique;
alter table public.products
  drop column barcode,
  drop column size,
  drop column color,
  drop column flavor;

-- ---------------------------------------------------------------------------
-- product_variants
-- ---------------------------------------------------------------------------
create table public.product_variants (
  id              uuid primary key default gen_random_uuid(),
  product_id      uuid not null references public.products (id) on delete cascade,
  options         jsonb not null default '{}'::jsonb check (public.valid_variant_options(options)),
  barcode         text check (barcode ~ '^[0-9]{8,14}$'),
  image_path      text,
  discontinued_at timestamptz,
  created_by      uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- no two variants of a product with exactly the same options
create unique index product_variants_options_unique on public.product_variants (product_id, options);
create unique index product_variants_barcode_unique on public.product_variants (barcode)
  where barcode is not null;
create index product_variants_product_idx on public.product_variants (product_id);

create trigger product_variants_updated_at before update on public.product_variants
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- stock_reports and requests point at a variant. product_id stays (for fast lookups) but
-- is always copied from the variant by trigger, so the two can't disagree.
-- ---------------------------------------------------------------------------
alter table public.stock_reports
  add column variant_id uuid not null references public.product_variants (id) on delete cascade;
create index stock_reports_variant_store_idx on public.stock_reports (variant_id, store_id, created_at desc);

create or replace function public.stock_report_before_insert()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  select v.product_id into new.product_id
  from public.product_variants v where v.id = new.variant_id;
  new.is_official := exists (
    select 1 from public.store_members
    where store_id = new.store_id and user_id = new.reporter_id
  );
  new.created_at := now();
  return new;
end;
$$;

-- variant_id null = "any size/flavor"
alter table public.requests
  add column variant_id uuid references public.product_variants (id) on delete cascade;

drop index public.requests_one_open_per_user;
create unique index requests_one_open_per_user
  on public.requests (requester_id, product_id, store_id, variant_id) nulls not distinct
  where status = 'open';

create or replace function public.request_before_insert()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.variant_id is not null then
    select v.product_id into new.product_id
    from public.product_variants v where v.id = new.variant_id;
  end if;
  return new;
end;
$$;

create trigger requests_before_insert before insert on public.requests
  for each row execute function public.request_before_insert();

-- a report answers open requests for that exact variant and "any variant" requests
create or replace function public.answer_open_requests()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.requests
  set status = 'answered', answered_report_id = new.id, answered_at = now()
  where product_id = new.product_id
    and store_id = new.store_id
    and status = 'open'
    and (variant_id is null or variant_id = new.variant_id);
  return null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Who may edit a product directly: anyone, unless it belongs to a claimed store —
-- then only that store's owner/staff.
-- ---------------------------------------------------------------------------
create or replace function public.can_edit_product(p_product_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.products p
    left join public.stores s on s.id = p.store_id
    where p.id = p_product_id
      and p.deleted_at is null
      and (s.id is null or not s.is_claimed or public.is_store_member(s.id))
  );
$$;

-- ---------------------------------------------------------------------------
-- product_edits — append-only history, written by triggers
-- ---------------------------------------------------------------------------
create table public.product_edits (
  id         bigint generated always as identity primary key,
  product_id uuid not null references public.products (id) on delete cascade,
  variant_id uuid references public.product_variants (id) on delete cascade,
  editor_id  uuid references public.profiles (id) on delete set null,
  action     text not null check (action in ('insert', 'update')),
  old_values jsonb,
  new_values jsonb not null,
  created_at timestamptz not null default now()
);

create index product_edits_product_idx on public.product_edits (product_id, created_at desc);

-- Trigger args: the columns to track. Logs only the columns that changed.
create or replace function public.log_product_edit()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_new_row jsonb := to_jsonb(new);
  v_old_row jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else null end;
  v_old jsonb := '{}'::jsonb;
  v_new jsonb := '{}'::jsonb;
  v_key text;
begin
  foreach v_key in array tg_argv loop
    if tg_op = 'INSERT' then
      if v_new_row -> v_key <> 'null'::jsonb then
        v_new := v_new || jsonb_build_object(v_key, v_new_row -> v_key);
      end if;
    elsif (v_old_row -> v_key) is distinct from (v_new_row -> v_key) then
      v_old := v_old || jsonb_build_object(v_key, v_old_row -> v_key);
      v_new := v_new || jsonb_build_object(v_key, v_new_row -> v_key);
    end if;
  end loop;

  if tg_op = 'UPDATE' and v_new = '{}'::jsonb then
    return null;
  end if;

  insert into public.product_edits (product_id, variant_id, editor_id, action, old_values, new_values)
  values (
    case when tg_table_name = 'products' then (v_new_row ->> 'id')::uuid
         else (v_new_row ->> 'product_id')::uuid end,
    case when tg_table_name = 'product_variants' then (v_new_row ->> 'id')::uuid end,
    auth.uid(),
    lower(tg_op),
    case when tg_op = 'UPDATE' then v_old end,
    v_new
  );
  return null;
end;
$$;

create trigger products_log_edit after insert or update on public.products
  for each row execute function public.log_product_edit('name', 'brand', 'description', 'category', 'image_path');

create trigger product_variants_log_edit after insert or update on public.product_variants
  for each row execute function public.log_product_edit('options', 'barcode', 'image_path', 'discontinued_at');

-- ---------------------------------------------------------------------------
-- product_suggestions — edits proposed for a claimed store's products
-- ---------------------------------------------------------------------------
create type public.suggestion_status as enum ('pending', 'approved', 'rejected');

create table public.product_suggestions (
  id          uuid primary key default gen_random_uuid(),
  product_id  uuid not null references public.products (id) on delete cascade,
  variant_id  uuid references public.product_variants (id) on delete cascade,
  author_id   uuid not null references public.profiles (id) on delete cascade default auth.uid(),
  changes     jsonb not null check (jsonb_typeof(changes) = 'object' and changes <> '{}'::jsonb),
  note        text check (char_length(note) <= 500),
  status      public.suggestion_status not null default 'pending',
  created_at  timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles (id) on delete set null
);

create index product_suggestions_product_idx on public.product_suggestions (product_id)
  where status = 'pending';

-- ---------------------------------------------------------------------------
-- add_product: product + its first variant in one call
-- ---------------------------------------------------------------------------
create or replace function public.add_product(
  p_name        text,
  p_store_id    uuid,
  p_brand       text default null,
  p_description text default null,
  p_category    text default null,
  p_image_path  text default null,
  p_options     jsonb default '{}'::jsonb,
  p_barcode     text default null
)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  v_product uuid;
  v_variant uuid;
begin
  insert into public.products (name, brand, description, category, image_path, store_id)
  values (p_name, p_brand, p_description, p_category, p_image_path, p_store_id)
  returning id into v_product;

  insert into public.product_variants (product_id, options, barcode)
  values (v_product, coalesce(p_options, '{}'::jsonb), p_barcode)
  returning id into v_variant;

  return jsonb_build_object('product_id', v_product, 'variant_id', v_variant);
end;
$$;

-- ---------------------------------------------------------------------------
-- Views
-- ---------------------------------------------------------------------------

-- One row per variant × store, with its latest stock report.
create view public.listings
with (security_invoker = true) as
with pairs as (
  select v.id as variant_id, p.store_id
  from public.product_variants v
  join public.products p on p.id = v.product_id
  where p.store_id is not null
  union
  select r.variant_id, r.store_id
  from public.stock_reports r
)
select
  p.id              as product_id,
  p.name,
  p.brand,
  p.description,
  p.category,
  p.image_path,
  p.created_by,
  v.id              as variant_id,
  v.options,
  v.barcode,
  v.image_path      as variant_image_path,
  v.discontinued_at,
  v.created_at      as variant_created_at,
  s.id              as store_id,
  s.name            as store_name,
  s.city            as store_city,
  s.address         as store_address,
  s.is_claimed      as store_is_claimed,
  lr.id             as report_id,
  lr.stock_level,
  lr.quantity,
  lr.price,
  lr.photo_path,
  lr.is_official,
  lr.created_at     as reported_at,
  coalesce(lr.created_at, v.created_at) as last_updated,
  (
    select count(*) from public.requests q
    where q.product_id = p.id and q.store_id = s.id and q.status = 'open'
      and (q.variant_id is null or q.variant_id = v.id)
  ) as open_requests
from pairs x
join public.product_variants v on v.id = x.variant_id
join public.products p on p.id = v.product_id and p.deleted_at is null
join public.stores s on s.id = x.store_id and s.deleted_at is null
left join lateral (
  select r.* from public.stock_reports r
  where r.variant_id = v.id and r.store_id = s.id
  order by r.created_at desc
  limit 1
) lr on true;

-- One row per product × store, for search results and lists.
create view public.product_listings
with (security_invoker = true) as
select
  l.product_id,
  l.name,
  l.brand,
  l.description,
  l.category,
  l.image_path,
  l.created_by,
  l.store_id,
  l.store_name,
  l.store_city,
  l.store_address,
  l.store_is_claimed,
  count(*) filter (where l.discontinued_at is null)                     as variant_count,
  count(*) filter (where l.discontinued_at is null
                     and l.stock_level in ('few', 'some', 'lots'))      as in_stock_count,
  max(l.last_updated)                                                   as last_updated,
  max(l.reported_at)                                                    as reported_at,
  (array_agg(l.photo_path order by l.reported_at desc nulls last)
     filter (where l.photo_path is not null))[1]                        as latest_photo_path,
  (
    select count(*) from public.requests q
    where q.product_id = l.product_id and q.store_id = l.store_id and q.status = 'open'
  ) as open_requests
from public.listings l
group by l.product_id, l.name, l.brand, l.description, l.category, l.image_path,
         l.created_by, l.store_id, l.store_name, l.store_city, l.store_address,
         l.store_is_claimed;

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.product_variants    enable row level security;
alter table public.product_edits       enable row level security;
alter table public.product_suggestions enable row level security;

-- products: anyone signed in edits, except a claimed store's products (team only)
drop policy products_update on public.products;
create policy products_update on public.products for update to authenticated
  using (public.can_edit_product(id))
  with check (public.can_edit_product(id));

create policy product_variants_read on public.product_variants for select using (true);
create policy product_variants_insert on public.product_variants for insert to authenticated
  with check (created_by = auth.uid() and public.can_edit_product(product_id));
create policy product_variants_update on public.product_variants for update to authenticated
  using (public.can_edit_product(product_id))
  with check (public.can_edit_product(product_id));

create policy product_edits_read on public.product_edits for select using (true);

create policy product_suggestions_insert on public.product_suggestions for insert to authenticated
  with check (author_id = auth.uid() and status = 'pending' and reviewed_at is null);
create policy product_suggestions_read on public.product_suggestions for select to authenticated
  using (
    author_id = auth.uid()
    or exists (
      select 1 from public.products p
      where p.id = product_id and p.store_id is not null and public.is_store_member(p.store_id)
    )
  );
create policy product_suggestions_review on public.product_suggestions for update to authenticated
  using (
    exists (
      select 1 from public.products p
      where p.id = product_id and p.store_id is not null and public.is_store_member(p.store_id)
    )
  )
  with check (reviewed_by = auth.uid());

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------
revoke update on public.products from authenticated;
grant update (name, brand, description, category, image_path) on public.products to authenticated;

grant select on public.product_variants, public.product_edits, public.listings,
  public.product_listings to anon, authenticated;
grant insert (product_id, options, barcode, image_path) on public.product_variants to authenticated;
grant update (options, barcode, image_path, discontinued_at) on public.product_variants to authenticated;

grant select, insert on public.product_suggestions to authenticated;
grant update (status, reviewed_at, reviewed_by) on public.product_suggestions to authenticated;

grant execute on function public.can_edit_product(uuid) to authenticated;
grant execute on function public.add_product(text, uuid, text, text, text, text, jsonb, text) to authenticated;
