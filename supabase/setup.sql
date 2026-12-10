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
  insert into public.users (id, email, "firstName", "lastName", username, "phoneNumber")
  values (
    new.id,
    coalesce(new.email, ''),
    left(coalesce(new.raw_user_meta_data ->> 'firstName', ''), 100),
    left(coalesce(new.raw_user_meta_data ->> 'lastName', ''), 100),
    left(coalesce(new.raw_user_meta_data ->> 'username', ''), 100),
    left(coalesce(new.raw_user_meta_data ->> 'phoneNumber', ''), 30)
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
grant insert (name, "phoneNumber", street, "postalCode", city, state, country, "isSelected")
  on public.addresses to authenticated;
grant update (name, "phoneNumber", street, "postalCode", city, state, country, "isSelected")
  on public.addresses to authenticated;

-- Orders: read-only for the app. They are created by place_order()
-- and cancelled by cancel_order(); status changes are made in the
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

-- Turn the signed-in user's cart into an order (cash on delivery).
-- Prices come from the products table, stock is checked and reduced,
-- and the cart is emptied, all in one step. Returns the new order's id.
create or replace function public.place_order(p_address_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user     uuid := auth.uid();
  v_address  public.addresses%rowtype;
  v_order_id uuid;
  v_subtotal numeric(10,2) := 0;
  v_shipping numeric(10,2);
  v_tax      numeric(10,2) := 0;
  v_count    integer := 0;
  r          record;
begin
  if v_user is null then
    raise exception 'Please log in again.';
  end if;

  select * into v_address from public.addresses
    where id = p_address_id and "userId" = v_user;
  if not found then
    raise exception 'Please choose a delivery address.';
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

  v_shipping := case when v_subtotal >= 100 then 0 else 6 end;

  insert into public.orders ("userId", subtotal, "shippingFee", "taxAmount", total, "shippingAddress")
  values (v_user, v_subtotal, v_shipping, v_tax, v_subtotal + v_shipping + v_tax,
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

-- Cancel one of your own orders while it is still pending, and put
-- its items back in stock.
create or replace function public.cancel_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.orders set status = 'cancelled'
    where id = p_order_id and "userId" = auth.uid() and status = 'pending';
  if not found then
    raise exception 'This order can no longer be cancelled.';
  end if;

  update public.product_variants v set stock = v.stock + i.quantity
    from public.order_items i
    where i."orderId" = p_order_id and i."variantId" = v.id;
  update public.products p set stock = p.stock + t.qty
    from (select "productId", sum(quantity) as qty from public.order_items
          where "orderId" = p_order_id and "productId" is not null
          group by "productId") t
    where t."productId" = p.id;
end;
$$;

revoke all on function public.select_address(uuid) from public, anon;
revoke all on function public.place_order(uuid) from public, anon;
revoke all on function public.cancel_order(uuid) from public, anon;
grant execute on function public.select_address(uuid) to authenticated;
grant execute on function public.place_order(uuid) to authenticated;
grant execute on function public.cancel_order(uuid) to authenticated;
