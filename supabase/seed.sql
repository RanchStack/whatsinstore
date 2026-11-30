-- Test data for the whatsinstore-dev project: Edmonton shops, products with variants,
-- stock reports of varied freshness, requests, and a claimed bakery with posts.
--
--   supabase db query --remote --file supabase/seed.sql
--
-- Re-runnable: it first deletes everything it created before (fixed ids starting 5eed…,
-- users seed.*@example.com). Shop names are made up; none is a real retailer. Seed users have
-- no password, so nobody can sign in as them. Requests marked "you" go to the oldest real
-- account in the project, so its home page has something in it.

begin;

-- ---------------------------------------------------------------------------
-- Clear the previous seed
-- ---------------------------------------------------------------------------
delete from public.stores where id::text like '5eed0000-0000-4000-b000-%';
delete from public.products where id::text like '5eed0000-0000-4000-c000-%';
delete from auth.users where email like 'seed.%@example.com';

-- ---------------------------------------------------------------------------
-- Test shoppers (no password: they can't sign in)
-- ---------------------------------------------------------------------------
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
select id::uuid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
       email, '', now(), '{"provider":"email","providers":["email"]}'::jsonb,
       jsonb_build_object('display_name', display_name, 'wants_owner', wants_owner),
       now() - interval '30 days', now(), '', '', '', ''
from (values
  ('5eed0000-0000-4000-a000-000000000001', 'seed.priya@example.com',  'Priya',  false),
  ('5eed0000-0000-4000-a000-000000000002', 'seed.marcus@example.com', 'Marcus', false),
  ('5eed0000-0000-4000-a000-000000000003', 'seed.lena@example.com',   'Lena',   false),
  ('5eed0000-0000-4000-a000-000000000004', 'seed.tom@example.com',    'Tom (Bluebird Bakery)', true)
) as u(id, email, display_name, wants_owner);

update public.profiles p set username = u.username
from (values
  ('5eed0000-0000-4000-a000-000000000001'::uuid, 'priya.finds'),
  ('5eed0000-0000-4000-a000-000000000002'::uuid, 'marcus_yeg'),
  ('5eed0000-0000-4000-a000-000000000003'::uuid, 'lena.shops'),
  ('5eed0000-0000-4000-a000-000000000004'::uuid, 'bluebird_tom')
) as u(id, username)
where p.id = u.id;

-- ---------------------------------------------------------------------------
-- Stores (Edmonton; made-up names)
-- ---------------------------------------------------------------------------
insert into public.stores (id, name, category, address, city, province, location, phone, created_by)
select id::uuid, name, category, address, 'Edmonton', 'AB',
       extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography,
       phone, '5eed0000-0000-4000-a000-000000000001'::uuid
from (values
  ('5eed0000-0000-4000-b000-000000000001', 'Bluebird Bakery',        'Bakery',          '10345 82 Ave NW',     53.5185, -113.4960, '780-555-0141'),
  ('5eed0000-0000-4000-b000-000000000002', 'Northgate Warehouse Club','Warehouse club',  '9450 137 Ave NW',     53.5985, -113.4920, '780-555-0102'),
  ('5eed0000-0000-4000-b000-000000000003', 'Whyte Ave Pantry',       'Grocery',         '10520 82 Ave NW',     53.5182, -113.5010, '780-555-0163'),
  ('5eed0000-0000-4000-b000-000000000004', 'Second Chapter Thrift',  'Thrift store',    '11812 Jasper Ave NW', 53.5410, -113.5250, '780-555-0177'),
  ('5eed0000-0000-4000-b000-000000000005', 'Little Sprout Toys',     'Toy store',       '12420 102 Ave NW',    53.5440, -113.5360, '780-555-0118'),
  ('5eed0000-0000-4000-b000-000000000006', 'Southside Home & Hardware','Hardware',      '5015 111 St NW',      53.4870, -113.5150, '780-555-0190')
) as s(id, name, category, address, lat, lng, phone);

-- Tom runs Bluebird Bakery: the store is claimed and his reports are official.
insert into public.store_members (store_id, user_id, role) values
  ('5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004', 'owner');

-- ---------------------------------------------------------------------------
-- Products (store_id = where it's sold; null = a branded product sold in many places)
-- ---------------------------------------------------------------------------
insert into public.products (id, name, brand, category, description, store_id, created_by)
select id::uuid, name, brand, category, description, store_id::uuid, created_by::uuid
from (values
  ('5eed0000-0000-4000-c000-000000000001', 'Sourdough loaf', null, 'Bakery',
   'Naturally leavened, baked fresh every morning.', '5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004'),
  ('5eed0000-0000-4000-c000-000000000002', 'Saskatoon berry pie', null, 'Bakery',
   'Whole 9-inch pie. Weekends only.', '5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004'),
  ('5eed0000-0000-4000-c000-000000000003', 'Organic peanut butter', 'Prairie Pantry', 'Grocery',
   'Just peanuts and salt.', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002'),
  ('5eed0000-0000-4000-c000-000000000004', 'Rotisserie chicken', null, 'Deli',
   'Hot from the deli counter.', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002'),
  ('5eed0000-0000-4000-c000-000000000005', 'Oat milk', 'Field Day', 'Dairy alternatives',
   'Barista blend.', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000001'),
  ('5eed0000-0000-4000-c000-000000000006', 'Local honey', 'Sturgeon Valley Apiary', 'Grocery',
   'Raw, unpasteurized.', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000003'),
  ('5eed0000-0000-4000-c000-000000000007', 'Mid-century armchair', null, 'Furniture',
   'Teak frame, mustard upholstery. One of a kind.', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000003'),
  ('5eed0000-0000-4000-c000-000000000008', 'Vintage denim jacket', null, 'Clothing',
   'Assorted sizes on the rack by the door.', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000001'),
  ('5eed0000-0000-4000-c000-000000000009', 'Wooden train set', 'Maple & Co.', 'Toys',
   '52-piece starter set.', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000002'),
  ('5eed0000-0000-4000-c000-000000000010', 'Magnetic building tiles', 'BrightBlocks', 'Toys',
   'Sold out everywhere before the holidays.', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000001'),
  ('5eed0000-0000-4000-c000-000000000011', 'Ice melt', 'NorthGuard', 'Seasonal',
   'Pet-safe.', '5eed0000-0000-4000-b000-000000000006', '5eed0000-0000-4000-a000-000000000002'),
  ('5eed0000-0000-4000-c000-000000000012', 'Furnace filter', 'AirPro', 'Home',
   'MERV 11.', '5eed0000-0000-4000-b000-000000000006', '5eed0000-0000-4000-a000-000000000003')
) as p(id, name, brand, category, description, store_id, created_by);

insert into public.product_variants (id, product_id, options, barcode, created_by)
select id::uuid, product_id::uuid, options::jsonb, barcode, '5eed0000-0000-4000-a000-000000000001'::uuid
from (values
  ('5eed0000-0000-4000-d000-000000000101', '5eed0000-0000-4000-c000-000000000001', '{}', null),
  ('5eed0000-0000-4000-d000-000000000201', '5eed0000-0000-4000-c000-000000000002', '{}', null),
  ('5eed0000-0000-4000-d000-000000000301', '5eed0000-0000-4000-c000-000000000003', '{"size": "1 kg", "flavor": "Creamy"}',  '062000000017'),
  ('5eed0000-0000-4000-d000-000000000302', '5eed0000-0000-4000-c000-000000000003', '{"size": "1 kg", "flavor": "Crunchy"}', '062000000024'),
  ('5eed0000-0000-4000-d000-000000000303', '5eed0000-0000-4000-c000-000000000003', '{"size": "2 kg", "flavor": "Creamy"}',  '062000000031'),
  ('5eed0000-0000-4000-d000-000000000401', '5eed0000-0000-4000-c000-000000000004', '{}', null),
  ('5eed0000-0000-4000-d000-000000000501', '5eed0000-0000-4000-c000-000000000005', '{"size": "946 mL"}',   '068000000014'),
  ('5eed0000-0000-4000-d000-000000000502', '5eed0000-0000-4000-c000-000000000005', '{"size": "1.89 L"}',   '068000000021'),
  ('5eed0000-0000-4000-d000-000000000601', '5eed0000-0000-4000-c000-000000000006', '{"size": "500 g"}',    null),
  ('5eed0000-0000-4000-d000-000000000602', '5eed0000-0000-4000-c000-000000000006', '{"size": "1 kg"}',     null),
  ('5eed0000-0000-4000-d000-000000000701', '5eed0000-0000-4000-c000-000000000007', '{}', null),
  ('5eed0000-0000-4000-d000-000000000801', '5eed0000-0000-4000-c000-000000000008', '{"size": "S"}', null),
  ('5eed0000-0000-4000-d000-000000000802', '5eed0000-0000-4000-c000-000000000008', '{"size": "M"}', null),
  ('5eed0000-0000-4000-d000-000000000803', '5eed0000-0000-4000-c000-000000000008', '{"size": "L"}', null),
  ('5eed0000-0000-4000-d000-000000000901', '5eed0000-0000-4000-c000-000000000009', '{}', '077000000019'),
  ('5eed0000-0000-4000-d000-000000001001', '5eed0000-0000-4000-c000-000000000010', '{"count": "60 pieces"}',  '077000000026'),
  ('5eed0000-0000-4000-d000-000000001002', '5eed0000-0000-4000-c000-000000000010', '{"count": "100 pieces"}', '077000000033'),
  ('5eed0000-0000-4000-d000-000000001101', '5eed0000-0000-4000-c000-000000000011', '{"size": "10 kg"}', '057000000018'),
  ('5eed0000-0000-4000-d000-000000001201', '5eed0000-0000-4000-c000-000000000012', '{"size": "16x25x1"}', '057000000025'),
  ('5eed0000-0000-4000-d000-000000001202', '5eed0000-0000-4000-c000-000000000012', '{"size": "20x25x1"}', '057000000032')
) as v(id, product_id, options, barcode);

-- Product history (written by trigger) has no signed-in editor here; credit the creator.
update public.product_edits e set editor_id = p.created_by
from public.products p
where e.product_id = p.id and e.editor_id is null and p.id::text like '5eed0000-0000-4000-c000-%';

-- Peanut butter and oat milk are also sold at a second store (reports create the listing).

-- ---------------------------------------------------------------------------
-- Requests made before a report arrives get answered by it (trigger), like real life:
-- "you" asked about the sourdough; Tom's report below answers it.
-- ---------------------------------------------------------------------------
insert into public.requests (product_id, variant_id, store_id, requester_id, created_at)
select '5eed0000-0000-4000-c000-000000000001', '5eed0000-0000-4000-d000-000000000101',
       '5eed0000-0000-4000-b000-000000000001', id, now() - interval '5 hours'
from public.profiles
where id::text not like '5eed%'
order by created_at
limit 1;

-- ---------------------------------------------------------------------------
-- Stock reports. The insert trigger stamps created_at = now(), so ages are set after.
-- ---------------------------------------------------------------------------
create temp table seed_reports (
  id uuid default gen_random_uuid(), variant_id uuid, store_id uuid, reporter_id uuid,
  level public.stock_level, quantity int, price numeric(10, 2), note text, ago interval
) on commit drop;

insert into seed_reports (variant_id, store_id, reporter_id, level, quantity, price, note, ago)
select v::uuid, s::uuid, r::uuid, l::public.stock_level, q, p, n, a::interval
from (values
  -- Bluebird Bakery (Tom's reports are official)
  ('5eed0000-0000-4000-d000-000000000101', '5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004', 'lots', 24,   9.50, 'Fresh out of the oven.', '1 hour'),
  ('5eed0000-0000-4000-d000-000000000201', '5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004', 'few',  3,   28.00, 'Last three for today.', '3 hours'),
  ('5eed0000-0000-4000-d000-000000000201', '5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000002', 'some', null, 28.00, null, '2 days'),
  -- Northgate Warehouse Club
  ('5eed0000-0000-4000-d000-000000000301', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002', 'lots', null, 11.99, 'Pallet in aisle 14.', '2 hours'),
  ('5eed0000-0000-4000-d000-000000000302', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002', 'few',  null, 11.99, null, '2 hours'),
  ('5eed0000-0000-4000-d000-000000000303', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000001', 'none', 0,    null, 'Empty shelf, staff said Thursday.', '1 day'),
  ('5eed0000-0000-4000-d000-000000000401', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000003', 'some', null,  7.99, null, '40 minutes'),
  ('5eed0000-0000-4000-d000-000000000501', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002', 'lots', null,  4.49, null, '6 hours'),
  -- Whyte Ave Pantry
  ('5eed0000-0000-4000-d000-000000000501', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000001', 'few',  null,  5.29, 'Only a couple left in the cooler.', '4 hours'),
  ('5eed0000-0000-4000-d000-000000000502', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000001', 'some', null,  8.99, null, '4 hours'),
  ('5eed0000-0000-4000-d000-000000000601', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000003', 'some', null, 12.50, null, '3 days'),
  ('5eed0000-0000-4000-d000-000000000602', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000003', 'none', 0,    null, null, '3 days'),
  ('5eed0000-0000-4000-d000-000000000301', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000003', 'some', null, 13.49, null, '5 days'),
  -- Second Chapter Thrift
  ('5eed0000-0000-4000-d000-000000000701', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000003', 'few',  1,   145.00, 'Near the back wall. Grab it fast!', '20 hours'),
  ('5eed0000-0000-4000-d000-000000000801', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000001', 'some', null, 24.00, null, '2 days'),
  ('5eed0000-0000-4000-d000-000000000802', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000001', 'few',  null, 24.00, null, '2 days'),
  ('5eed0000-0000-4000-d000-000000000803', '5eed0000-0000-4000-b000-000000000004', '5eed0000-0000-4000-a000-000000000001', 'none', 0,    null, null, '2 days'),
  -- Little Sprout Toys
  ('5eed0000-0000-4000-d000-000000000901', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000002', 'some', null, 64.99, null, '1 day'),
  ('5eed0000-0000-4000-d000-000000001001', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000001', 'few',  4,   59.99, 'Behind the counter, ask for it.', '90 minutes'),
  ('5eed0000-0000-4000-d000-000000001002', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000001', 'none', 0,    null, 'Gone. Restock expected next week.', '90 minutes'),
  -- Southside Home & Hardware
  ('5eed0000-0000-4000-d000-000000001101', '5eed0000-0000-4000-b000-000000000006', '5eed0000-0000-4000-a000-000000000002', 'lots', null, 16.97, null, '6 days'),
  ('5eed0000-0000-4000-d000-000000001201', '5eed0000-0000-4000-b000-000000000006', '5eed0000-0000-4000-a000-000000000003', 'some', null, 21.49, null, '1 day'),
  ('5eed0000-0000-4000-d000-000000001202', '5eed0000-0000-4000-b000-000000000006', '5eed0000-0000-4000-a000-000000000003', 'few',  2,   21.49, null, '1 day')
) as x(v, s, r, l, q, p, n, a);

insert into public.stock_reports (id, variant_id, store_id, reporter_id, stock_level, quantity, price, note)
select id, variant_id, store_id, reporter_id, level, quantity, price, note
from seed_reports
order by ago desc;  -- oldest first, so the newest report per item is also inserted last

update public.stock_reports r set created_at = now() - s.ago
from seed_reports s where r.id = s.id;

-- The answered request's timestamps follow the report that answered it.
update public.requests q set answered_at = r.created_at
from public.stock_reports r
where q.answered_report_id = r.id and q.store_id::text like '5eed0000-0000-4000-b000-%';

-- ---------------------------------------------------------------------------
-- Open requests ("can someone check?")
-- ---------------------------------------------------------------------------
insert into public.requests (product_id, variant_id, store_id, requester_id, created_at)
values
  ('5eed0000-0000-4000-c000-000000000010', '5eed0000-0000-4000-d000-000000001002', '5eed0000-0000-4000-b000-000000000005', '5eed0000-0000-4000-a000-000000000003', now() - interval '50 minutes'),
  ('5eed0000-0000-4000-c000-000000000003', '5eed0000-0000-4000-d000-000000000303', '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000002', now() - interval '3 hours'),
  ('5eed0000-0000-4000-c000-000000000003', null,                                   '5eed0000-0000-4000-b000-000000000002', '5eed0000-0000-4000-a000-000000000003', now() - interval '2 hours'),
  ('5eed0000-0000-4000-c000-000000000006', '5eed0000-0000-4000-d000-000000000602', '5eed0000-0000-4000-b000-000000000003', '5eed0000-0000-4000-a000-000000000001', now() - interval '1 day');

-- Two open requests from "you".
insert into public.requests (product_id, variant_id, store_id, requester_id, created_at)
select x.product_id::uuid, x.variant_id::uuid, x.store_id::uuid, me.id, now() - x.ago::interval
from (
  select id from public.profiles where id::text not like '5eed%' order by created_at limit 1
) me
cross join (values
  ('5eed0000-0000-4000-c000-000000000010', '5eed0000-0000-4000-d000-000000001002', '5eed0000-0000-4000-b000-000000000005', '30 minutes'),
  ('5eed0000-0000-4000-c000-000000000008', '5eed0000-0000-4000-d000-000000000803', '5eed0000-0000-4000-b000-000000000004', '1 day')
) as x(product_id, variant_id, store_id, ago);

-- ---------------------------------------------------------------------------
-- Bluebird Bakery posts to its followers; Priya and Lena follow it.
-- ---------------------------------------------------------------------------
insert into public.store_posts (store_id, author_id, kind, title, body, expires_at, created_at)
values
  ('5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004', 'special',
   'Saskatoon pie weekend', 'Pies are back Saturday and Sunday while they last. Pre-orders by phone.',
   now() + interval '3 days', now() - interval '1 day'),
  ('5eed0000-0000-4000-b000-000000000001', '5eed0000-0000-4000-a000-000000000004', 'new_arrival',
   'Cardamom buns are here', 'New on the counter every morning from 8.',
   null, now() - interval '4 hours');

insert into public.follows (user_id, store_id) values
  ('5eed0000-0000-4000-a000-000000000001', '5eed0000-0000-4000-b000-000000000001'),
  ('5eed0000-0000-4000-a000-000000000003', '5eed0000-0000-4000-b000-000000000001');

commit;
