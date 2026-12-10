-- Product cards show how much is left and the price, so product_listings gets:
--   top_stock_level  the best level among the product's variants at that store
--                    (null when no report gives one)
--   min/max_price    the price range across those variants' latest reports
-- Columns are only added (at the end), so nothing that reads the view breaks.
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
  max(l.price) filter (where l.discontinued_at is null)                 as max_price
from public.listings l
group by l.product_id, l.name, l.brand, l.description, l.category, l.image_path,
         l.created_by, l.store_id, l.store_name, l.store_city, l.store_address,
         l.store_is_claimed;
