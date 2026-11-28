-- Listings: one row per product × store, with the latest stock report and open request count.
-- This is what search results, the product page and "my requests" read from.

-- Stores added from the app don't have a map pin yet; Stage 1 adds a pin picker and the
-- OpenStreetMap import, which always sets a location. stores_near() skips stores without one.
alter table public.stores alter column location drop not null;

create view public.listings
with (security_invoker = true) as
with pairs as (
  select p.id as product_id, p.store_id
  from public.products p
  where p.store_id is not null
  union
  select r.product_id, r.store_id
  from public.stock_reports r
)
select
  p.id           as product_id,
  p.name,
  p.brand,
  p.barcode,
  p.description,
  p.size,
  p.color,
  p.flavor,
  p.image_path,
  p.created_by,
  s.id           as store_id,
  s.name         as store_name,
  s.city         as store_city,
  s.address      as store_address,
  s.is_claimed   as store_is_claimed,
  lr.id          as report_id,
  lr.stock_level,
  lr.quantity,
  lr.price,
  lr.photo_path,
  lr.is_official,
  lr.created_at  as reported_at,
  coalesce(lr.created_at, p.created_at) as last_updated,
  (
    select count(*) from public.requests q
    where q.product_id = p.id and q.store_id = s.id and q.status = 'open'
  ) as open_requests
from pairs x
join public.products p on p.id = x.product_id and p.deleted_at is null
join public.stores s on s.id = x.store_id and s.deleted_at is null
left join lateral (
  select r.* from public.stock_reports r
  where r.product_id = p.id and r.store_id = s.id
  order by r.created_at desc
  limit 1
) lr on true;

grant select on public.listings to anon, authenticated;
