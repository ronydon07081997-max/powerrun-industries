-- PowerRun Industries Phase 1 database schema. Run this file once in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'staff' check (role in ('staff', 'admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.set_updated_at() returns trigger language plpgsql set search_path = public as $$
begin new.updated_at = now(); return new; end; $$;

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin insert into public.profiles (id) values (new.id) on conflict (id) do nothing; return new; end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique check (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'),
  description text,
  image_url text,
  sort_order integer not null default 0 check (sort_order >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.subcategories (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories(id) on delete cascade,
  name text not null,
  slug text not null,
  description text,
  sort_order integer not null default 0 check (sort_order >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (category_id, slug)
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories(id) on delete restrict,
  subcategory_id uuid references public.subcategories(id) on delete set null,
  name text not null,
  slug text not null unique check (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'),
  sku text not null unique,
  brand text,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  is_featured boolean not null default false,
  is_best_seller boolean not null default false,
  is_new_arrival boolean not null default false,
  price numeric(12,2) check (price >= 0),
  mrp numeric(12,2) check (mrp >= 0),
  stock_quantity integer not null default 0 check (stock_quantity >= 0),
  stock_status text not null default 'in_stock' check (stock_status in ('in_stock', 'out_of_stock', 'preorder')),
  short_description text,
  description text,
  warranty_text text,
  applications text,
  highlights jsonb not null default '[]'::jsonb,
  features jsonb not null default '[]'::jsonb,
  seo_title text,
  meta_description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint product_mrp_not_lower_than_price check (mrp is null or price is null or mrp >= price)
);

create table if not exists public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  storage_path text not null,
  alt_text text,
  sort_order integer not null default 0 check (sort_order >= 0),
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  unique (product_id, storage_path)
);
create unique index if not exists one_primary_image_per_product on public.product_images(product_id) where is_primary;

create table if not exists public.product_specs (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  spec_name text not null,
  spec_value text not null,
  sort_order integer not null default 0 check (sort_order >= 0),
  created_at timestamptz not null default now(),
  unique (product_id, spec_name)
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique default ('PR-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10))),
  customer_name text not null,
  email text,
  phone text not null,
  items jsonb not null default '[]'::jsonb,
  subtotal numeric(12,2) check (subtotal >= 0),
  total numeric(12,2) check (total >= 0),
  currency text not null default 'INR',
  status text not null default 'new' check (status in ('new', 'contacted', 'confirmed', 'cancelled', 'completed')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.dealer_enquiries (
  id uuid primary key default gen_random_uuid(), name text not null, company text, phone text not null, email text,
  city text, state text, business_type text, product_interest text, required_quantity integer check (required_quantity > 0),
  message text, status text not null default 'new' check (status in ('new', 'contacted', 'closed')), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.warranty_registrations (
  id uuid primary key default gen_random_uuid(), product_id uuid references public.products(id) on delete set null,
  customer_name text not null, phone text not null, email text, invoice_number text not null, serial_number text, purchase_date date,
  status text not null default 'new' check (status in ('new', 'verified', 'rejected')), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(), product_id uuid references public.products(id) on delete set null,
  customer_name text not null, phone text not null, email text, serial_number text, issue_description text not null,
  status text not null default 'new' check (status in ('new', 'in_progress', 'resolved', 'closed')), created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

do $$ declare t text; begin
  foreach t in array array['profiles','categories','subcategories','products','product_images','product_specs','orders','dealer_enquiries','warranty_registrations','service_requests'] loop
    execute format('drop trigger if exists set_%1$s_updated_at on public.%1$I', t);
    if t not in ('product_images','product_specs') then execute format('create trigger set_%1$s_updated_at before update on public.%1$I for each row execute procedure public.set_updated_at()', t); end if;
  end loop;
end $$;
