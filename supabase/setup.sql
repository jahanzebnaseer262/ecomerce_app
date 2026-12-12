-- =====================================================================
-- E-commerce app: Supabase backend setup
-- Run this once in your Supabase project: Dashboard -> SQL Editor ->
-- New query -> paste this whole file -> Run.
-- It is safe to run again: it skips anything that already exists.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. USERS (one profile row per signed-up account)
-- Column names are camelCase in quotes because the app's UserModel
-- reads them that way.
-- ---------------------------------------------------------------------
create table if not exists public.users (
  id               uuid primary key references auth.users (id) on delete cascade,
  "firstName"      text not null default '',
  "lastName"       text not null default '',
  username         text not null default '',
  email            text not null default '',
  "phoneNumber"    text not null default '',
  "profilePicture" text not null default '',
  created_at       timestamptz not null default now()
);

-- Row Level Security: nobody can touch a row unless a policy allows it.
alter table public.users enable row level security;

-- A signed-in user can read only their own profile.
drop policy if exists "Users can read their own profile" on public.users;
create policy "Users can read their own profile"
  on public.users for select
  to authenticated
  using ((select auth.uid()) = id);

-- A signed-in user can update only their own profile.
drop policy if exists "Users can update their own profile" on public.users;
create policy "Users can update their own profile"
  on public.users for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Only these columns may be changed from the app (not id or email).
revoke all on public.users from anon, authenticated;
grant select on public.users to authenticated;
grant update ("firstName", "lastName", username, "phoneNumber", "profilePicture")
  on public.users to authenticated;

-- No insert or delete policies on purpose:
--  * rows are created by the trigger below when someone signs up;
--  * rows are deleted automatically when the auth account is deleted.

-- Create the profile row automatically when a new account signs up,
-- using the details the app sends with the sign-up request.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Email sign-ups send firstName, lastName, username and phoneNumber.
  -- Google sign-ups send full_name / given_name / family_name and a photo.
  insert into public.users (id, email, "firstName", "lastName", username, "phoneNumber", "profilePicture")
  values (
    new.id,
    coalesce(new.email, ''),
    left(coalesce(new.raw_user_meta_data ->> 'firstName',
                  new.raw_user_meta_data ->> 'given_name',
                  split_part(coalesce(new.raw_user_meta_data ->> 'full_name', ''), ' ', 1), ''), 100),
    left(coalesce(new.raw_user_meta_data ->> 'lastName',
                  new.raw_user_meta_data ->> 'family_name',
                  nullif(trim(substr(coalesce(new.raw_user_meta_data ->> 'full_name', ''),
                         length(split_part(coalesce(new.raw_user_meta_data ->> 'full_name', ''), ' ', 1)) + 1)), ''),
                  ''), 100),
    left(coalesce(new.raw_user_meta_data ->> 'username',
                  split_part(coalesce(new.email, ''), '@', 1)), 100),
    left(coalesce(new.raw_user_meta_data ->> 'phoneNumber', ''), 30),
    -- only a Google photo address (https), nothing else
    case when coalesce(new.raw_user_meta_data ->> 'avatar_url', '') ~ '^https://[a-z0-9.-]+\.googleusercontent\.com/'
         then left(new.raw_user_meta_data ->> 'avatar_url', 500) else '' end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- Only the database itself should run this function.
revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();


-- ---------------------------------------------------------------------
-- 2. CATEGORIES (shown on the Home screen)
-- Anyone can read them; they are managed from the Supabase dashboard.
-- ---------------------------------------------------------------------
create table if not exists public.categories (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  image        text not null default '',
  "isFeatured" boolean not null default false,
  "parentId"   uuid references public.categories (id) on delete set null,
  created_at   timestamptz not null default now()
);

alter table public.categories enable row level security;

drop policy if exists "Anyone can read categories" on public.categories;
create policy "Anyone can read categories"
  on public.categories for select
  to anon, authenticated
  using (true);

revoke all on public.categories from anon, authenticated;
grant select on public.categories to anon, authenticated;

-- Starter categories. "image" is a picture that already ships inside the app.
insert into public.categories (name, image, "isFeatured")
select v.name, v.image, true
from (values
  ('Sports',      'assets/icons/categories/icons8-bowling-64.png'),
  ('Clothes',     'assets/icons/categories/icons8-tailors-dummy-64.png'),
  ('Shoes',       'assets/icons/categories/icons8-shoes-64.png'),
  ('Cosmetics',   'assets/icons/categories/icons8-cosmetics-64.png'),
  ('Animals',     'assets/icons/categories/icons8-dog-heart-64.png'),
  ('Toys',        'assets/icons/categories/icons8-wooden-toy-car-50.png'),
  ('Furniture',   'assets/icons/categories/icons8-dining-chair-64.png'),
  ('Jewelery',    'assets/icons/categories/icons8-sparkling-diamond-64.png'),
  ('Electronics', 'assets/icons/categories/icons8-smartphone-64.png')
) as v(name, image)
where not exists (select 1 from public.categories c where c.name = v.name);


-- ---------------------------------------------------------------------
-- 3. FILE STORAGE
--  * banners: promo images on the Home screen. Anyone can view; you
--    upload them yourself in the dashboard.
--  * uploads: profile pictures. Anyone with the link can view, but each
--    user can only add or change files in their own folder (<user id>/...).
-- Images only, 5 MB max per file.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('banners', 'banners', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('uploads', 'uploads', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- The app lists the banners folder, which needs read permission on it.
drop policy if exists "Anyone can list banners" on storage.objects;
create policy "Anyone can list banners"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'banners');

-- Profile pictures: a user can see, add and replace files only in their own folder.
drop policy if exists "Users can read their own uploads" on storage.objects;
create policy "Users can read their own uploads"
  on storage.objects for select
  to authenticated
  using (bucket_id = 'uploads' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "Users can upload to their own folder" on storage.objects;
create policy "Users can upload to their own folder"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'uploads' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "Users can replace their own uploads" on storage.objects;
create policy "Users can replace their own uploads"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'uploads' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'uploads' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Needed so "Delete account" can remove the user's own profile pictures.
drop policy if exists "Users can delete their own uploads" on storage.objects;
create policy "Users can delete their own uploads"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'uploads' and (storage.foldername(name))[1] = (select auth.uid())::text);


-- ---------------------------------------------------------------------
-- 4. DELETE ACCOUNT
-- Deleting an account needs admin rights, which must never be in the app.
-- This function runs with those rights on the server, but only ever
-- deletes the account of the user who calls it. Their row in
-- public.users is removed automatically (on delete cascade).
-- ---------------------------------------------------------------------
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'Not logged in';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;


-- ---------------------------------------------------------------------
-- 5. PRODUCT CATALOGUE
-- brands, products, product_images, product_variants, product_reviews.
-- Everyone (logged in or not) can read the catalogue; nobody can change
-- it from the app. Manage products in the dashboard (Table Editor) or
-- with supabase/seed_products.sql.
-- Image columns hold a path inside the 'product-images' storage bucket
-- (e.g. 'SMA-APP-IPH-123/1.webp'); the app turns it into a web address.
-- ---------------------------------------------------------------------
create table if not exists public.brands (
  id           uuid primary key default gen_random_uuid(),
  name         text not null unique,
  logo         text not null default '',
  "isFeatured" boolean not null default false,
  created_at   timestamptz not null default now()
);

create table if not exists public.products (
  id             uuid primary key default gen_random_uuid(),
  sku            text not null unique,
  title          text not null,
  description    text not null default '',
  price          numeric(10, 2) not null check (price >= 0),
  "salePrice"    numeric(10, 2) check ("salePrice" >= 0),
  stock          integer not null default 0 check (stock >= 0),
  thumbnail      text not null default '',
  "brandId"      uuid references public.brands (id) on delete set null,
  "categoryId"   uuid references public.categories (id) on delete set null,
  "isFeatured"   boolean not null default false,
  rating         numeric(2, 1) not null default 0 check (rating between 0 and 5),
  "productType"  text not null default 'single' check ("productType" in ('single', 'variable')),
  warranty       text not null default '',
  shipping       text not null default '',
  "returnPolicy" text not null default '',
  tags           text[] not null default '{}',
  created_at     timestamptz not null default now(),
  constraint sale_below_price check ("salePrice" is null or "salePrice" < price)
);

create table if not exists public.product_images (
  id          uuid primary key default gen_random_uuid(),
  "productId" uuid not null references public.products (id) on delete cascade,
  url         text not null,
  "sortOrder" integer not null default 0,
  unique ("productId", "sortOrder")
);

-- Options such as {"Size": "42"} with their own price and stock.
create table if not exists public.product_variants (
  id           uuid primary key default gen_random_uuid(),
  "productId"  uuid not null references public.products (id) on delete cascade,
  sku          text not null unique,
  attributes   jsonb not null default '{}',
  price        numeric(10, 2) not null check (price >= 0),
  "salePrice"  numeric(10, 2) check ("salePrice" >= 0),
  stock        integer not null default 0 check (stock >= 0)
);

create table if not exists public.product_reviews (
  id             uuid primary key default gen_random_uuid(),
  "productId"    uuid not null references public.products (id) on delete cascade,
  "reviewerName" text not null default '',
  rating         integer not null check (rating between 1 and 5),
  comment        text not null default '',
  created_at     timestamptz not null default now()
);

create index if not exists products_category_idx on public.products ("categoryId");
create index if not exists products_brand_idx on public.products ("brandId");
create index if not exists product_images_product_idx on public.product_images ("productId");
create index if not exists product_variants_product_idx on public.product_variants ("productId");
create index if not exists product_reviews_product_idx on public.product_reviews ("productId");

-- Read-only for the app.
do $$
declare t text;
begin
  foreach t in array array['brands', 'products', 'product_images', 'product_variants', 'product_reviews']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "Anyone can read %s" on public.%I', t, t);
    execute format('create policy "Anyone can read %s" on public.%I for select to anon, authenticated using (true)', t, t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to anon, authenticated', t);
  end loop;
end $$;

-- Product pictures and brand logos. Public to view; files are uploaded
-- in the dashboard (Storage), never from the app.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images', 'product-images', true, 2097152,
        array['image/webp', 'image/png', 'image/jpeg'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;


-- ---------------------------------------------------------------------
-- 6. SHOPPING: WISHLIST, CART, ADDRESSES AND ORDERS (Phase 4)
-- Every row belongs to one user, and each user can only see and change
-- their own rows. Orders are created only by the place_order() function
-- below, which works out prices on the server from the products table,
-- so the app can never choose its own prices.
-- Demo pricing rules: $6 shipping, free from $100, no tax.
-- ---------------------------------------------------------------------

-- Wishlist: products a user has saved with the heart button.
create table if not exists public.wishlist (
  "userId"    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  "productId" uuid not null references public.products (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key ("userId", "productId")
);

-- Cart: one row per product (and size) in a user's cart.
create table if not exists public.cart_items (
  id          uuid primary key default gen_random_uuid(),
  "userId"    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  "productId" uuid not null references public.products (id) on delete cascade,
  "variantId" uuid references public.product_variants (id) on delete cascade,
  quantity    integer not null default 1 check (quantity between 1 and 10),
  created_at  timestamptz not null default now(),
  unique nulls not distinct ("userId", "productId", "variantId")
);

-- Delivery addresses. One of them can be the selected (default) one.
create table if not exists public.addresses (
  id            uuid primary key default gen_random_uuid(),
  "userId"      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name          text not null check (char_length(name) between 1 and 100),
  "phoneNumber" text not null check ("phoneNumber" ~ '^\+?[0-9]{10,15}$'),
  street        text not null check (char_length(street) between 1 and 200),
  "postalCode"  text not null default '' check (char_length("postalCode") <= 20),
  city          text not null check (char_length(city) between 1 and 100),
  state         text not null default '' check (char_length(state) <= 100),
  country       text not null check (char_length(country) between 1 and 100),
  "isSelected"  boolean not null default false,
  created_at    timestamptz not null default now()
);
create unique index if not exists addresses_one_selected_idx
  on public.addresses ("userId") where "isSelected";

-- Orders. Prices and the address are copied in when the order is
-- placed, so later price changes never alter an old order.
create table if not exists public.orders (
  id                uuid primary key default gen_random_uuid(),
  "orderNumber"     bigint generated always as identity (start with 1001) unique,
  "userId"          uuid not null references auth.users (id) on delete cascade,
  status            text not null default 'pending'
                    check (status in ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
  "paymentMethod"   text not null default 'cod' check ("paymentMethod" in ('cod')),
  "paymentStatus"   text not null default 'unpaid' check ("paymentStatus" in ('unpaid', 'paid', 'refunded')),
  subtotal          numeric(10,2) not null,
  "shippingFee"     numeric(10,2) not null,
  "taxAmount"       numeric(10,2) not null default 0,
  total             numeric(10,2) not null,
  "shippingAddress" jsonb not null,
  created_at        timestamptz not null default now(),
  "updatedAt"       timestamptz not null default now()
);

create table if not exists public.order_items (
  id          uuid primary key default gen_random_uuid(),
  "orderId"   uuid not null references public.orders (id) on delete cascade,
  "productId" uuid references public.products (id) on delete set null,
  "variantId" uuid references public.product_variants (id) on delete set null,
  title       text not null,
  image       text not null default '',
  attributes  jsonb not null default '{}'::jsonb,
  "unitPrice" numeric(10,2) not null,
  quantity    integer not null check (quantity > 0)
);

create index if not exists cart_items_user_idx on public.cart_items ("userId");
create index if not exists addresses_user_idx on public.addresses ("userId");
create index if not exists orders_user_idx on public.orders ("userId", created_at desc);
create index if not exists order_items_order_idx on public.order_items ("orderId");

-- Keep "updatedAt" current when an order's status is changed.
create or replace function public.touch_order()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new."updatedAt" := now();
  return new;
end;
$$;
drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_order();

-- Security rules -------------------------------------------------------
alter table public.wishlist    enable row level security;
alter table public.cart_items  enable row level security;
alter table public.addresses   enable row level security;
alter table public.orders      enable row level security;
alter table public.order_items enable row level security;

revoke all on public.wishlist, public.cart_items, public.addresses,
              public.orders, public.order_items from anon, authenticated;

-- Wishlist: read, add and remove your own saved products.
drop policy if exists "Own wishlist" on public.wishlist;
create policy "Own wishlist" on public.wishlist for all to authenticated
  using ((select auth.uid()) = "userId")
  with check ((select auth.uid()) = "userId");
grant select, delete on public.wishlist to authenticated;
grant insert ("productId") on public.wishlist to authenticated;

-- Cart: your own rows only; a size must belong to its product.
drop policy if exists "Own cart" on public.cart_items;
create policy "Own cart" on public.cart_items for all to authenticated
  using ((select auth.uid()) = "userId")
  with check (
    (select auth.uid()) = "userId"
    and ("variantId" is null or exists (
      select 1 from public.product_variants v
      where v.id = "variantId" and v."productId" = cart_items."productId"))
  );
grant select, delete on public.cart_items to authenticated;
grant insert ("productId", "variantId", quantity) on public.cart_items to authenticated;
grant update (quantity) on public.cart_items to authenticated;

-- Addresses: your own rows only.
drop policy if exists "Own addresses" on public.addresses;
create policy "Own addresses" on public.addresses for all to authenticated
  using ((select auth.uid()) = "userId")
  with check ((select auth.uid()) = "userId");
grant select, delete on public.addresses to authenticated;
-- New addresses are created only by the server function
-- supabase/functions/addresses, after the place was checked with the map
-- service (section 7). The app may only change which one is selected.
grant update ("isSelected") on public.addresses to authenticated;

-- Orders: read-only for the app. They are created by place_order()
-- and cancelled by cancel_order() (both in section 7); status changes are made in the
-- dashboard (Table Editor) for now.
drop policy if exists "Read own orders" on public.orders;
create policy "Read own orders" on public.orders for select to authenticated
  using ((select auth.uid()) = "userId");
grant select on public.orders to authenticated;

drop policy if exists "Read own order items" on public.order_items;
create policy "Read own order items" on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o
                 where o.id = "orderId" and o."userId" = (select auth.uid())));
grant select on public.order_items to authenticated;

-- Make one address the selected one (and unselect the others).
create or replace function public.select_address(p_address_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not exists (select 1 from public.addresses
                 where id = p_address_id and "userId" = auth.uid()) then
    raise exception 'Address not found';
  end if;
  update public.addresses set "isSelected" = false
    where "userId" = auth.uid() and "isSelected" and id <> p_address_id;
  update public.addresses set "isSelected" = true
    where id = p_address_id and "userId" = auth.uid();
end;
$$;

revoke all on function public.select_address(uuid) from public, anon;
grant execute on function public.select_address(uuid) to authenticated;


-- ---------------------------------------------------------------------
-- 7. ORDERS AND CARD PAYMENTS WITH SAFEPAY (Phase 5)
-- Customers pay by Cash on Delivery or by card. Card details are typed
-- only on Safepay's own secure page, never in the app.
--  * A card order reserves its items for 30 minutes. If it is not paid
--    by then, it is cancelled automatically and the items go back on sale.
--  * An order becomes "paid" only through the server (the Supabase Edge
--    Functions in supabase/functions), after Safepay confirms the payment.
--    The app itself can never mark an order as paid.
--  * A payment that arrives for an order that was already cancelled or
--    already paid is refunded automatically by the server.
-- Amounts sent to Safepay are in cents (e.g. $80.18 -> 8018).
-- ---------------------------------------------------------------------

-- Orders: allow card payments and keep the payment's details.
do $$
declare c record;
begin
  for c in select conname from pg_constraint
           where conrelid = 'public.orders'::regclass and contype = 'c'
             and pg_get_constraintdef(oid) like '%"paymentMethod"%'
  loop
    execute format('alter table public.orders drop constraint %I', c.conname);
  end loop;
end $$;
alter table public.orders add constraint orders_payment_method_check
  check ("paymentMethod" in ('cod', 'card'));

alter table public.orders
  add column if not exists "paymentExpiresAt" timestamptz,  -- card orders: pay before this time
  add column if not exists "paidAt"           timestamptz,
  add column if not exists "paymentReference" text;         -- Safepay's id for the payment
create index if not exists orders_unpaid_card_idx on public.orders ("paymentExpiresAt")
  where "paymentMethod" = 'card' and "paymentStatus" = 'unpaid' and status = 'pending';

-- Every time a customer opens Safepay's payment page for an order, the
-- server records it here (Safepay calls it a "tracker").
create table if not exists public.payment_attempts (
  tracker     text primary key,
  "orderId"   uuid not null references public.orders (id) on delete cascade,
  amount      bigint not null check (amount > 0),   -- in cents
  currency    text not null,
  status      text not null default 'created'
              check (status in ('created', 'paid', 'refunding', 'refunded', 'refund_failed')),
  created_at  timestamptz not null default now(),
  "updatedAt" timestamptz not null default now()
);
-- When the server last asked Safepay about this payment (to ask at most
-- once every few seconds, see supabase/functions/payments).
alter table public.payment_attempts add column if not exists "checkedAt" timestamptz;
create index if not exists payment_attempts_order_idx
  on public.payment_attempts ("orderId", created_at desc);

-- A log of the messages (webhooks) Safepay sends to the server.
create table if not exists public.payment_events (
  id          bigint generated always as identity primary key,
  token       text unique,
  type        text not null,
  tracker     text,
  payload     jsonb not null,
  received_at timestamptz not null default now()
);

-- Only the server (service role) may read or change these two tables.
alter table public.payment_attempts enable row level security;
alter table public.payment_events   enable row level security;
revoke all on public.payment_attempts, public.payment_events from anon, authenticated;

-- The server functions use the service role. Newer Supabase projects do
-- not give it access to new tables automatically, so grant it here.
grant select, insert, update on public.payment_attempts, public.payment_events to service_role;
grant select on public.orders, public.order_items to service_role;

-- Put an order's items back in stock (used when an order is cancelled).
create or replace function public.restock_order(p_order_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.product_variants v set stock = v.stock + i.quantity
    from public.order_items i
    where i."orderId" = p_order_id and i."variantId" = v.id;
  update public.products p set stock = p.stock + t.qty
    from (select "productId", sum(quantity) as qty from public.order_items
          where "orderId" = p_order_id and "productId" is not null
          group by "productId") t
    where t."productId" = p.id;
$$;

-- When a card order's hold really ends: 30 minutes after it was placed,
-- plus 5 extra minutes if the customer opened Safepay's payment page, so
-- someone finishing their payment at the last moment still gets the order.
-- (The app always shows the 30 minutes.)
create or replace function public.card_hold_ends(p_order_id uuid, p_expires timestamptz)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select p_expires + case
    when exists (select 1 from public.payment_attempts a where a."orderId" = p_order_id)
    then interval '5 minutes' else interval '0 minutes' end;
$$;
revoke all on function public.card_hold_ends(uuid, timestamptz) from public, anon, authenticated;

-- Cancel card orders whose time ran out without payment, and put their
-- items back on sale. Runs every minute (see the end of this section).
create or replace function public.expire_unpaid_orders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  n integer := 0;
begin
  for r in
    select id from public.orders
    where "paymentMethod" = 'card' and "paymentStatus" = 'unpaid'
      and status = 'pending'
      and public.card_hold_ends(id, "paymentExpiresAt") <= now()
    for update skip locked
  loop
    update public.orders set status = 'cancelled' where id = r.id;
    perform public.restock_order(r.id);
    n := n + 1;
  end loop;
  return n;
end;
$$;

-- Items held by other shoppers' unpaid card orders, and when the first
-- of them becomes free again. Only counts and times: never who is buying.
create or replace function public.get_reservations()
returns table ("productId" uuid, "variantId" uuid, quantity bigint, "availableAt" timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select i."productId", i."variantId", sum(i.quantity),
         min(public.card_hold_ends(o.id, o."paymentExpiresAt"))
  from public.orders o
  join public.order_items i on i."orderId" = o.id
  where o."paymentMethod" = 'card' and o."paymentStatus" = 'unpaid'
    and o.status = 'pending' and public.card_hold_ends(o.id, o."paymentExpiresAt") > now()
    and o."userId" is distinct from auth.uid()
    and i."productId" is not null
  group by i."productId", i."variantId";
$$;

-- Turn the signed-in user's cart into an order, paid by Cash on Delivery
-- ('cod') or by card ('card'). Prices come from the products table,
-- stock is checked and reduced, and the cart is emptied, all in one step.
-- Returns the new order's id.
drop function if exists public.place_order(uuid);
create or replace function public.place_order(p_address_id uuid, p_payment_method text default 'cod')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user      uuid := auth.uid();
  v_address   public.addresses%rowtype;
  v_order_id  uuid;
  v_subtotal  numeric(10,2) := 0;
  v_shipping  numeric(10,2);
  v_tax       numeric(10,2) := 0;
  v_count     integer := 0;
  v_available timestamptz;
  r           record;
begin
  if v_user is null then
    raise exception 'Please log in again.';
  end if;
  if p_payment_method is null or p_payment_method not in ('cod', 'card') then
    raise exception 'Please choose a payment method.';
  end if;

  select * into v_address from public.addresses
    where id = p_address_id and "userId" = v_user and verified;
  if not found then
    if exists (select 1 from public.addresses where id = p_address_id and "userId" = v_user) then
      raise exception 'This address could not be verified. Please add it again by searching for it, then choose it.';
    end if;
    raise exception 'Please choose a delivery address.';
  end if;

  -- One order at a time per customer, so the limits below cannot be
  -- passed by sending several orders at the same moment.
  perform pg_advisory_xact_lock(hashtext('orders:' || v_user::text));

  -- Free the items of card orders whose payment time has run out.
  perform public.expire_unpaid_orders();

  -- Couriers can collect cash only in Pakistan.
  if p_payment_method = 'cod' and coalesce(v_address.country_code, '') <> 'PK' then
    raise exception 'Cash on Delivery is only available for addresses in Pakistan. Please pay by card.';
  end if;

  -- Cash on Delivery orders hold their items until they are delivered or
  -- cancelled, so at most 3 can be open at a time per customer.
  if p_payment_method = 'cod' and (
       select count(*) from public.orders
       where "userId" = v_user and "paymentMethod" = 'cod' and status = 'pending') >= 3 then
    raise exception 'You already have 3 orders waiting for delivery. Please wait until one is delivered, or cancel one first (Profile > My Orders).';
  end if;

  -- Unpaid card orders hold items for 30 minutes; at most 2 at a time per
  -- customer, so nobody can block the shop's stock with unpaid orders.
  if p_payment_method = 'card' and (
       select count(*) from public.orders
       where "userId" = v_user and "paymentMethod" = 'card'
         and "paymentStatus" = 'unpaid' and status = 'pending'
         and "paymentExpiresAt" > now()) >= 2 then
    raise exception 'You already have 2 card orders waiting for payment. Please pay or cancel one of them first (Profile > My Orders).';
  end if;

  -- Lock the products and sizes in the cart so two orders cannot sell
  -- the same last item, then check stock.
  for r in
    select c.quantity, p.id as product_id, p.title, p.thumbnail,
           p.price, p."salePrice", p.stock, p."productType" as product_type,
           v.id as variant_id, v.attributes, v.price as v_price,
           v."salePrice" as v_sale, v.stock as v_stock
    from public.cart_items c
    join public.products p on p.id = c."productId"
    left join public.product_variants v on v.id = c."variantId"
    where c."userId" = v_user
    order by p.id
    for update of p
  loop
    v_count := v_count + 1;
    if r.product_type = 'variable' and r.variant_id is null then
      raise exception 'Please choose a size for "%".', r.title;
    end if;
    if coalesce(r.v_stock, r.stock) < r.quantity then
      -- None left because another shopper is paying for the last ones?
      if coalesce(r.v_stock, r.stock) = 0 then
        select min(public.card_hold_ends(o.id, o."paymentExpiresAt")) into v_available
          from public.orders o
          join public.order_items i on i."orderId" = o.id
          where o."paymentMethod" = 'card' and o."paymentStatus" = 'unpaid'
            and o.status = 'pending' and public.card_hold_ends(o.id, o."paymentExpiresAt") > now()
            and o."userId" <> v_user
            and i."productId" = r.product_id
            and (r.variant_id is null or i."variantId" = r.variant_id);
        if v_available is not null then
          raise exception 'Just reserved by another shopper: "%" is being purchased by someone else right now. It may be available again in about % min. Please remove it or try again later.',
            r.title, greatest(1, ceil(extract(epoch from (v_available - now())) / 60))::int;
        end if;
      end if;
      raise exception 'Only % left of "%". Please change the quantity.',
        coalesce(r.v_stock, r.stock), r.title;
    end if;
  end loop;

  if v_count = 0 then
    raise exception 'Your cart is empty.';
  end if;

  select coalesce(sum(c.quantity * (case
           when v.id is not null then
             case when v."salePrice" is not null and v."salePrice" < v.price
                  then v."salePrice" else v.price end
           else
             case when p."salePrice" is not null and p."salePrice" < p.price
                  then p."salePrice" else p.price end
         end)), 0)
    into v_subtotal
    from public.cart_items c
    join public.products p on p.id = c."productId"
    left join public.product_variants v on v.id = c."variantId"
    where c."userId" = v_user;

  -- Shipping: Pakistan $6 (free from $100), other countries $25.
  v_shipping := case
    when v_address.country_code = 'PK' then case when v_subtotal >= 100 then 0 else 6 end
    else 25 end;

  insert into public.orders ("userId", "paymentMethod", "paymentExpiresAt",
                             subtotal, "shippingFee", "taxAmount", total, "shippingAddress")
  values (v_user, p_payment_method,
          case when p_payment_method = 'card' then now() + interval '30 minutes' end,
          v_subtotal, v_shipping, v_tax, v_subtotal + v_shipping + v_tax,
          jsonb_build_object(
            'name', v_address.name, 'phoneNumber', v_address."phoneNumber",
            'street', v_address.street, 'postalCode', v_address."postalCode",
            'city', v_address.city, 'state', v_address.state,
            'country', v_address.country))
  returning id into v_order_id;

  insert into public.order_items ("orderId", "productId", "variantId", title, image,
                                  attributes, "unitPrice", quantity)
  select v_order_id, p.id, v.id, p.title, p.thumbnail,
         coalesce(v.attributes, '{}'::jsonb),
         case
           when v.id is not null then
             case when v."salePrice" is not null and v."salePrice" < v.price
                  then v."salePrice" else v.price end
           else
             case when p."salePrice" is not null and p."salePrice" < p.price
                  then p."salePrice" else p.price end
         end,
         c.quantity
  from public.cart_items c
  join public.products p on p.id = c."productId"
  left join public.product_variants v on v.id = c."variantId"
  where c."userId" = v_user;

  -- Reduce stock: the size's own stock, and the product's total.
  update public.product_variants v set stock = v.stock - c.quantity
    from public.cart_items c
    where c."userId" = v_user and c."variantId" = v.id;
  update public.products p set stock = greatest(p.stock - t.qty, 0)
    from (select "productId", sum(quantity) as qty from public.cart_items
          where "userId" = v_user group by "productId") t
    where t."productId" = p.id;

  delete from public.cart_items where "userId" = v_user;

  return v_order_id;
end;
$$;

-- Cancel one of your own orders while it is still pending (and, for
-- card orders, not paid yet), and put its items back in stock.
create or replace function public.cancel_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.orders set status = 'cancelled'
    where id = p_order_id and "userId" = auth.uid()
      and status = 'pending' and "paymentStatus" = 'unpaid';
  if not found then
    raise exception 'This order can no longer be cancelled.';
  end if;
  perform public.restock_order(p_order_id);
end;
$$;

-- Server only: Safepay says this payment (tracker) is complete.
-- Returns what the server must do next:
--  'paid'          the order is now paid
--  'already_paid'  nothing to do (this payment was handled before)
--  'refund_needed' the order was cancelled, already paid by another
--                  payment, or the amount is wrong: refund this payment
--  'refund_in_progress' / 'refunded' / 'unknown_tracker'
create or replace function public.confirm_card_payment(p_tracker text, p_amount_ok boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.payment_attempts%rowtype;
  o public.orders%rowtype;
begin
  select * into a from public.payment_attempts where tracker = p_tracker for update;
  if not found then
    return 'unknown_tracker';
  end if;
  if a.status = 'paid' then
    return 'already_paid';
  end if;
  if a.status = 'refunded' then
    return 'refunded';
  end if;
  if a.status = 'refunding' and a."updatedAt" > now() - interval '2 minutes' then
    return 'refund_in_progress';
  end if;

  select * into o from public.orders where id = a."orderId" for update;

  if a.status = 'created' and p_amount_ok
     and o."paymentStatus" = 'unpaid' and o.status = 'pending' then
    update public.orders
      set "paymentStatus" = 'paid', "paidAt" = now(),
          "paymentReference" = p_tracker, status = 'processing'
      where id = o.id;
    update public.payment_attempts set status = 'paid', "updatedAt" = now()
      where tracker = p_tracker;
    return 'paid';
  end if;

  update public.payment_attempts set status = 'refunding', "updatedAt" = now()
    where tracker = p_tracker;
  return 'refund_needed';
end;
$$;

-- Server only: record the result of a refund the server asked Safepay for.
create or replace function public.finish_refund(p_tracker text, p_ok boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.payment_attempts
    set status = case when p_ok then 'refunded' else 'refund_failed' end,
        "updatedAt" = now()
    where tracker = p_tracker and status = 'refunding';
  if p_ok then
    -- A cancelled order that was paid late now shows "Refunded".
    -- (An order paid twice stays "Paid": only the extra payment went back.)
    update public.orders o
      set "paymentStatus" = 'refunded', "paymentReference" = p_tracker
      from public.payment_attempts a
      where a.tracker = p_tracker and o.id = a."orderId" and o."paymentStatus" = 'unpaid';
  end if;
end;
$$;

-- Server only: Safepay says a payment was fully refunded (for example
-- from the Safepay dashboard).
create or replace function public.record_gateway_refund(p_tracker text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.payment_attempts set status = 'refunded', "updatedAt" = now()
    where tracker = p_tracker;
  update public.orders o set "paymentStatus" = 'refunded'
    from public.payment_attempts a
    where a.tracker = p_tracker and o.id = a."orderId" and o."paymentReference" = p_tracker;
end;
$$;

-- At most 5 saved addresses per customer.
create or replace function public.limit_addresses()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtext('addresses:' || new."userId"::text));
  if (select count(*) from public.addresses where "userId" = new."userId") >= 5 then
    raise exception 'You can save up to 5 addresses. Please delete one first.';
  end if;
  return new;
end;
$$;
drop trigger if exists addresses_limit on public.addresses;
create trigger addresses_limit before insert on public.addresses
  for each row execute function public.limit_addresses();

-- Countries, states/provinces and cities (about 172,000 worldwide), so an
-- address can only use a real city. Filled by supabase/data/address_data.sql
-- (countries, states, Pakistani postal codes) and supabase/data/geo_cities.csv
-- (cities). Data: countries-states-cities-database (ODbL), postal-code formats
-- from Google's libaddressinput, Pakistani postal codes from GeoNames.
create table if not exists public.geo_countries (
  id             integer primary key,
  name           text not null,
  iso2           char(2) not null unique,
  phone_code     text,
  postal_regex   text,     -- null: the country has no postal codes
  postal_example text
);
create table if not exists public.geo_states (
  id            integer primary key,
  country_id    integer not null references public.geo_countries (id) on delete cascade,
  name          text not null,
  code          text,
  postal_prefix text       -- e.g. US California: '9[0-5]|96[01]'
);
create index if not exists geo_states_country_idx on public.geo_states (country_id, name);
create table if not exists public.geo_cities (
  id              integer primary key,
  state_id        integer not null references public.geo_states (id) on delete cascade,
  name            text not null,
  search_name     text not null,   -- lower case without accents, for searching
  postal_prefixes text             -- Pakistan: 2-digit postal ranges, e.g. Lahore '53|54|55'
);
create index if not exists geo_cities_search_idx
  on public.geo_cities (state_id, search_name text_pattern_ops);
create table if not exists public.geo_pk_postcodes (
  code     text not null,
  state_id integer not null references public.geo_states (id) on delete cascade,
  locality text
);
create index if not exists geo_pk_postcodes_state_idx on public.geo_pk_postcodes (state_id);

-- Everyone may read these lists; nobody can change them from the app.
alter table public.geo_countries    enable row level security;
alter table public.geo_states       enable row level security;
alter table public.geo_cities       enable row level security;
alter table public.geo_pk_postcodes enable row level security;
drop policy if exists "Read countries" on public.geo_countries;
create policy "Read countries" on public.geo_countries for select to anon, authenticated using (true);
drop policy if exists "Read states" on public.geo_states;
create policy "Read states" on public.geo_states for select to anon, authenticated using (true);
drop policy if exists "Read cities" on public.geo_cities;
create policy "Read cities" on public.geo_cities for select to anon, authenticated using (true);
drop policy if exists "Read Pakistani postcodes" on public.geo_pk_postcodes;
create policy "Read Pakistani postcodes" on public.geo_pk_postcodes for select to anon, authenticated using (true);
revoke all on public.geo_countries, public.geo_states, public.geo_cities, public.geo_pk_postcodes
  from anon, authenticated;
grant select on public.geo_countries, public.geo_states, public.geo_cities, public.geo_pk_postcodes
  to anon, authenticated;
grant select, insert, update, delete on public.geo_countries, public.geo_states, public.geo_cities,
  public.geo_pk_postcodes to service_role;

-- Addresses point to a real city (and through it a real state and country).
-- New addresses are saved only by the server function supabase/functions/addresses,
-- which checks the street, postal code, name and mobile number first.
alter table public.addresses drop constraint if exists addresses_format_check;
alter table public.addresses
  add column if not exists country_code char(2),
  add column if not exists state_id     integer references public.geo_states (id) on delete set null,
  add column if not exists city_id      integer references public.geo_cities (id) on delete set null,
  add column if not exists verified     boolean not null default false;
revoke insert, update on public.addresses from authenticated;
grant update ("isSelected") on public.addresses to authenticated;
grant select, insert, update, delete on public.addresses to service_role;

-- Simple per-user rate limits for the server functions (e.g. address
-- searches), so nobody can use up the map service's free allowance.
create table if not exists public.rate_limits (
  "userId"        uuid not null references auth.users (id) on delete cascade,
  bucket          text not null,
  "windowStart"   timestamptz not null default now(),
  hits            integer not null default 0,
  primary key ("userId", bucket)
);
alter table public.rate_limits enable row level security;
revoke all on public.rate_limits from anon, authenticated;
grant select, insert, update on public.rate_limits to service_role;

-- Count one more request; returns true when the limit is exceeded.
create or replace function public.hit_rate_limit(p_user uuid, p_bucket text, p_max integer, p_seconds integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hits integer;
begin
  insert into public.rate_limits ("userId", bucket, "windowStart", hits)
  values (p_user, p_bucket, now(), 1)
  on conflict ("userId", bucket) do update
    set hits = case when public.rate_limits."windowStart" < now() - make_interval(secs => p_seconds)
                    then 1 else public.rate_limits.hits + 1 end,
        "windowStart" = case when public.rate_limits."windowStart" < now() - make_interval(secs => p_seconds)
                    then now() else public.rate_limits."windowStart" end
  returning hits into v_hits;
  return v_hits > p_max;
end;
$$;
revoke all on function public.hit_rate_limit(uuid, text, integer, integer) from public, anon, authenticated;
grant execute on function public.hit_rate_limit(uuid, text, integer, integer) to service_role;

-- Who may run what.
revoke all on function public.limit_addresses() from public, anon, authenticated;
revoke all on function public.restock_order(uuid) from public, anon, authenticated;
revoke all on function public.expire_unpaid_orders() from public, anon, authenticated;
revoke all on function public.get_reservations() from public, anon;
revoke all on function public.place_order(uuid, text) from public, anon;
revoke all on function public.cancel_order(uuid) from public, anon;
revoke all on function public.confirm_card_payment(text, boolean) from public, anon, authenticated;
revoke all on function public.finish_refund(text, boolean) from public, anon, authenticated;
revoke all on function public.record_gateway_refund(text) from public, anon, authenticated;

grant execute on function public.get_reservations() to authenticated;
grant execute on function public.place_order(uuid, text) to authenticated;
grant execute on function public.cancel_order(uuid) to authenticated;
grant execute on function public.expire_unpaid_orders() to service_role;
grant execute on function public.confirm_card_payment(text, boolean) to service_role;
grant execute on function public.finish_refund(text, boolean) to service_role;
grant execute on function public.record_gateway_refund(text) to service_role;

-- Run expire_unpaid_orders() every minute with the pg_cron extension.
-- (If pg_cron is not available, expired orders are still freed whenever
-- someone places an order or the server checks a payment.)
do $$
begin
  create extension if not exists pg_cron with schema pg_catalog;
  perform cron.unschedule(jobid) from cron.job where jobname = 'expire-unpaid-card-orders';
  perform cron.schedule('expire-unpaid-card-orders', '* * * * *',
                        'select public.expire_unpaid_orders()');
exception when others then
  raise notice 'pg_cron is not available (%); skipping the every-minute job.', sqlerrm;
end $$;
