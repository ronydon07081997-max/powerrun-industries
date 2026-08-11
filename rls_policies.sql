-- Run after schema.sql. RLS is the authorization boundary; browser clients never receive a service-role key.
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.subcategories enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.product_specs enable row level security;
alter table public.orders enable row level security;
alter table public.dealer_enquiries enable row level security;
alter table public.warranty_registrations enable row level security;
alter table public.service_requests enable row level security;

-- Profiles are private; only an authenticated owner may read their own row. Role changes require SQL/dashboard.
create policy "profile owner may read" on public.profiles for select to authenticated using (id = auth.uid());

-- Public storefront data is limited to active/published rows. Admins can manage every row.
create policy "public reads active categories" on public.categories for select using (is_active or public.is_admin());
create policy "admin manages categories" on public.categories for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public reads active subcategories" on public.subcategories for select using (is_active or public.is_admin());
create policy "admin manages subcategories" on public.subcategories for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public reads published products" on public.products for select using (status = 'published' or public.is_admin());
create policy "admin manages products" on public.products for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public reads images for published products" on public.product_images for select using (exists (select 1 from public.products p where p.id = product_id and (p.status = 'published' or public.is_admin())));
create policy "admin manages product images" on public.product_images for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public reads specs for published products" on public.product_specs for select using (exists (select 1 from public.products p where p.id = product_id and (p.status = 'published' or public.is_admin())));
create policy "admin manages product specs" on public.product_specs for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Visitors may submit forms but never read submissions. Add rate limiting/CAPTCHA at the UI or Edge Function layer before high-volume public use.
create policy "public submits orders" on public.orders for insert to anon, authenticated with check (true);
create policy "admin manages orders" on public.orders for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public submits dealer enquiries" on public.dealer_enquiries for insert to anon, authenticated with check (true);
create policy "admin manages dealer enquiries" on public.dealer_enquiries for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public submits warranty registrations" on public.warranty_registrations for insert to anon, authenticated with check (true);
create policy "admin manages warranty registrations" on public.warranty_registrations for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "public submits service requests" on public.service_requests for insert to anon, authenticated with check (true);
create policy "admin manages service requests" on public.service_requests for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Product images: create the bucket in Dashboard (private) and use signed URLs from Phase 2, or change it to public deliberately.
insert into storage.buckets (id, name, public) values ('product-images', 'product-images', false) on conflict (id) do nothing;
create policy "admin uploads product images" on storage.objects for insert to authenticated with check (bucket_id = 'product-images' and public.is_admin());
create policy "admin updates product images" on storage.objects for update to authenticated using (bucket_id = 'product-images' and public.is_admin()) with check (bucket_id = 'product-images' and public.is_admin());
create policy "admin deletes product images" on storage.objects for delete to authenticated using (bucket_id = 'product-images' and public.is_admin());
