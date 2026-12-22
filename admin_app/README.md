# MyMoney Admin Portal

This is a separate Flutter Web app; it is not part of the public app routes or
the GitHub Pages build. It uses the Supabase publishable key for Auth and sends
all administration requests to the server-validated `admin-api` Edge Function.
Never place a Supabase service-role key in this app or in a Flutter build.

## First Super Admin

After applying the migration, replace the email below with the email on your
existing Supabase Auth account and run this once in the Supabase SQL Editor
(as the database owner/superuser). It grants all normal portal permissions and
sets the database-locked Super Admin flag:

```sql
insert into public.admin_roles (
  user_id, email, display_name, is_super_admin, permissions, is_active
)
select
  id,
  email,
  'MyMoney Super Admin',
  true,
  array['feedback', 'users', 'features', 'website', 'database']::text[],
  true
from auth.users
where lower(email) = lower('YOUR_AUTH_EMAIL@example.com')
on conflict (user_id) do update set
  email = excluded.email,
  display_name = excluded.display_name,
  is_super_admin = true,
  permissions = excluded.permissions,
  is_active = true,
  updated_at = now();
```

The trigger rejects Super Admin row changes from app/API roles; run this
bootstrap SQL only as the database owner. The admin portal cannot promote a
second Super Admin or modify/remove the protected row.

## Apply and deploy

From the repository root, link the Supabase project if needed, apply migrations,
and deploy the API:

```sh
supabase link --project-ref sqfmybmrgkjygxnvwwyo
supabase db push --linked
supabase functions deploy admin-api
supabase functions deploy market-proxy
supabase functions deploy news-proxy
supabase functions deploy notify-feedback
```

Set the exact allowed browser origins for the private hosting domain (comma
separated if needed). The invite redirect must point to the private admin host:

```sh
supabase secrets set \
  ADMIN_ALLOWED_ORIGINS='https://admin.example.com' \
  ADMIN_INVITE_REDIRECT_URL='https://admin.example.com'
```

Build the portal from this directory. The defaults point at the configured
MyMoney Supabase project; use compile-time values for other environments:

```sh
cd admin_app
flutter pub get
flutter build web --release \
  --dart-define=SUPABASE_URL='https://your-project.supabase.co' \
  --dart-define=SUPABASE_ANON_KEY='your-publishable-key'
```

Enable TOTP MFA in Supabase Auth. Admin sign-in requires an active `admin_roles`
entry and forces TOTP enrollment/verification; the Edge Function independently
checks the caller JWT, admin status, permission, and AAL2 for privileged data
and actions.

## Private hosting

Keep `admin_app/` in a private repository or deploy its `build/web` output to a
separate private host protected by an identity-aware access proxy, VPN, or
equivalent access policy. Do not copy its files into the public app's `web/`
directory, publish it through the public GitHub Pages workflow, or merge its
routes into MyMoney. The browser bundle contains only the Supabase project URL
and publishable key; all privileged access remains behind `admin-api`.