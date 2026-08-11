# PowerRun Industries — Phase 1

This is a Vite + React foundation for the PowerRun Industries admin and backend. It provides a real Supabase database model, row-level access controls, Supabase Auth login, and reusable CRUD functions for Phase 2. It does **not** claim to provide the Phase 2 product editor, upload UI, storefront, payment, or spam protection.

## Included

- Categories, subcategories, products, images, dynamic product specifications, orders, dealer enquiries, warranty registrations, and service requests.
- A `profiles` table with the elevated `admin` role only.
- Supabase Auth login; no password or credential is stored in the source.
- RLS: visitors can read published data and submit forms; only admins can manage data or read submissions.
- Private `product-images` storage bucket with admin-only object-write rules. Phase 2 should use signed URLs.
- Reusable direct Supabase CRUD layer in `src/api.js`.
- Netlify Vite build configuration and SPA fallback.

## Supabase setup

1. Create an empty Supabase project.
2. In **SQL Editor**, run `supabase/schema.sql` completely.
3. Then run `supabase/rls_policies.sql` completely.
4. In **Authentication → Providers → Email**, enable email/password sign-in. For first testing, either disable email confirmation or complete the confirmation email before sign-in.

### Create the first admin

1. In **Authentication → Users**, create the account and choose its email and password yourself.
2. In **SQL Editor**, replace the email literal and run:

```sql
insert into public.profiles (id, role)
select id, 'admin'
from auth.users
where email = 'admin@example.com'
on conflict (id) do update set role = excluded.role;
```

No account details have been invented or included in this repository. Never put the Supabase `service_role` key in the browser or Netlify environment variables for this frontend.

## Environment variables

Copy `.env.example` to `.env.local`, then obtain both values from **Supabase → Project Settings → API**:

```text
VITE_SUPABASE_URL=https://<project-ref>.supabase.co
VITE_SUPABASE_ANON_KEY=<anon-or-publishable-key>
```

These browser-visible values are safe only because RLS protects the database. Do not use a secret or service-role key.

## Build and test locally

Requires Node.js 18+.

```bash
npm install
npm run build
npm run dev
```

No Supabase project or credentials were supplied with this package, so real database/auth tests cannot be claimed. Before production, verify that:

1. Visitors read a published product but cannot read a draft or submissions.
2. A normal signed-in user cannot modify the catalogue or access submissions.
3. An administrator can manage products/categories/specifications/images using `src/api.js`.
4. Each public form saves a submission and only an administrator can read it.
5. An administrator can upload to the private `product-images` bucket.

## Deploy with Netlify

Use Git-based deployment for this source project.

| Setting | Value |
| --- | --- |
| Build command | `npm run build` |
| Publish directory | `dist` |
| Node version | 18 or newer |

In **Site configuration → Environment variables**, add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` for Production, then deploy. `netlify.toml` also provides the SPA fallback needed for paths such as `/admin/login`.

Do not upload the source ZIP to Netlify Drop. For Drop, first run a successful build and upload the generated `dist` contents only. Git deployment is recommended.

## Phase 2 handoff

Use `product_images.storage_path` rather than hard-coded external URLs. Enforce the requested 3–5 image limit in the Phase 2 editor before saving; the database correctly allows a draft product to have zero images. `product_specs` is a flexible key/value table with sort order, so category-specific templates can be created in the UI without changing the database.
