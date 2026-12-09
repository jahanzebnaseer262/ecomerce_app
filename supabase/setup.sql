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
