-- Location: the app finds what's near a place, and draws stores on a map.
--
-- listings and product_listings gain store_lat / store_lng (the store's map pin,
-- null for stores added without one), added at the end so existing readers are
-- unaffected. store_summaries is one row per store with its pin and a few counts,
-- for map pins and the list of cities to choose from.

create or replace view public.listings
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
  ) as open_requests,
  extensions.st_y(s.location::extensions.geometry) as store_lat,
  extensions.st_x(s.location::extensions.geometry) as store_lng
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

create or replace view public.product_listings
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
  ) as open_requests,
  max(l.stock_level) filter (where l.discontinued_at is null)           as top_stock_level,
  min(l.price) filter (where l.discontinued_at is null)                 as min_price,
  max(l.price) filter (where l.discontinued_at is null)                 as max_price,
  l.store_lat,
  l.store_lng
from public.listings l
group by l.product_id, l.name, l.brand, l.description, l.category, l.image_path,
         l.created_by, l.store_id, l.store_name, l.store_city, l.store_address,
         l.store_is_claimed, l.store_lat, l.store_lng;

create view public.store_summaries
with (security_invoker = true) as
select
  s.id,
  s.name,
  s.category,
  s.address,
  s.city,
  s.is_claimed,
  extensions.st_y(s.location::extensions.geometry) as lat,
  extensions.st_x(s.location::extensions.geometry) as lng,
  (select count(*) from public.product_listings pl where pl.store_id = s.id) as listing_count,
  (
    select count(*) from public.requests q
    where q.store_id = s.id and q.status = 'open'
  ) as open_requests,
  (select max(r.created_at) from public.stock_reports r where r.store_id = s.id) as last_reported_at
from public.stores s
where s.deleted_at is null;

grant select on public.store_summaries to anon, authenticated;
