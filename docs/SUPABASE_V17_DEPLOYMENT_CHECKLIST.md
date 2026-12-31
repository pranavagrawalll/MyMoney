# Supabase v17 Deployment Checklist

Runbook for deploying:
1. Migration [`supabase/migrations/20261231000000_feature_flags_and_group_splitting_v17.sql`](../supabase/migrations/20261231000000_feature_flags_and_group_splitting_v17.sql)
2. Edge Function [`supabase/functions/admin-api/index.ts`](../supabase/functions/admin-api/index.ts)

Target project ID (from [`supabase/config.toml`](../supabase/config.toml)): `sqfmybmrgkjygxnvwwyo`.

> [!WARNING]
> Do **not** run destructive SQL or `db reset` against production. Verify prerequisites and dry-run against the linked project before pushing.

---

## 1. Prerequisites

- [ ] Supabase CLI installed and authenticated (`supabase --version`, `supabase projects list`).
- [ ] Repo linked to the target project (`supabase link --project-ref sqfmybmrgkjygxnvwwyo`).
- [ ] Confirm earlier migrations and base sync tables already exist in `public`:
  - `public.app_config` (created in earlier admin/feature-flag migrations)
  - `public.accounts`
  - `public.finance_transactions`
  - `public.household_groups` (`20261224000000_household_groups.sql`)
  - `public.household_expenses` (`20261224000000_household_groups.sql`)
- [ ] Confirm Edge Function secrets are already set for `admin-api`:
  - `SUPABASE_URL`
  - `SUPABASE_ANON_KEY`
  - `SUPABASE_SERVICE_ROLE_KEY`
  - `ADMIN_ALLOWED_ORIGINS` (must include your admin portal origin, e.g. `https://mymoney-admin.vercel.app`)

---

## 2. Database Migration (`20261231000000_feature_flags_and_group_splitting_v17.sql`)

### What this migration applies
- Seeds 10 v17 feature-flag keys into `public.app_config` using `ON CONFLICT (key) DO NOTHING`:
  - `custom_categories_enabled` (`true`)
  - `hide_amounts_enabled` (`true`)
  - `transaction_templates_enabled` (`true`)
  - `group_splitting_enabled` (`true`)
  - `qr_invites_enabled` (`true`)
  - `contacts_discovery_enabled` (`true`)
  - `lending_balance_sync_enabled` (`true`)
  - `overlay_popups_enabled` (`true`)
  - `mandatory_app_lock_enabled` (`false`)
  - `sync_interval_minutes` (`5`)
- Adds optional columns:
  - `public.accounts.account_nickname` (`TEXT`)
  - `public.finance_transactions.transaction_time` (`TEXT`)
  - `public.finance_transactions.timezone_offset` (`TEXT`)
  - `public.household_groups.member_nicknames` (`JSONB NOT NULL DEFAULT '{}'::jsonb`)
- Creates `public.group_invite_requests` with:
  - Status check constraint (`'pending'`, `'accepted'`, `'declined'`)
  - Indexes `idx_group_invite_requests_target` and `idx_group_invite_requests_from`
  - RLS enabled with `SELECT` / `INSERT` / `UPDATE` / `DELETE` policies bound to `auth.uid()`
- Adds `group_invite_requests`, `household_groups`, and `household_expenses` to the `supabase_realtime` publication (idempotent `EXCEPTION WHEN duplicate_object`).

### Steps
- [ ] Preview pending migrations:
  ```bash
  supabase db push --dry-run
  ```
- [ ] Apply the migration:
  ```bash
  supabase db push
  ```
- [ ] (Alternative if applying manually in the SQL Editor) Paste the contents of `20261231000000_feature_flags_and_group_splitting_v17.sql`, run it once, and record the version in `supabase_migrations.schema_migrations`.

---

## 3. Deploy `admin-api` Edge Function

The updated `admin-api` allows authorized admins (`features` permission) to update the 10 new `app_config` keys and validates `sync_interval_minutes` as a finite number in `[1, 60]` (while all other new flags must be booleans).

- [ ] Deploy the function:
  ```bash
  supabase functions deploy admin-api --project-ref sqfmybmrgkjygxnvwwyo
  ```
- [ ] Confirm function status & recent logs:
  ```bash
  supabase functions list --project-ref sqfmybmrgkjygxnvwwyo
  ```

---

## 4. Post-Deployment Verification

Run these read-only checks in Supabase SQL Editor:

```sql
-- 1. Confirm all 10 v17 app_config keys exist with expected defaults.
SELECT key, value
FROM public.app_config
WHERE key IN (
  'custom_categories_enabled',
  'hide_amounts_enabled',
  'transaction_templates_enabled',
  'group_splitting_enabled',
  'qr_invites_enabled',
  'contacts_discovery_enabled',
  'lending_balance_sync_enabled',
  'overlay_popups_enabled',
  'mandatory_app_lock_enabled',
  'sync_interval_minutes'
)
ORDER BY key;

-- 2. Confirm new columns exist.
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
    (table_name = 'accounts' AND column_name = 'account_nickname') OR
    (table_name = 'finance_transactions' AND column_name IN ('transaction_time', 'timezone_offset')) OR
    (table_name = 'household_groups' AND column_name = 'member_nicknames')
  )
ORDER BY table_name, column_name;

-- 3. Confirm RLS is enabled and all 4 policies exist on group_invite_requests.
SELECT tablename, rowsecurity
FROM pg_tables
WHERE schemaname = 'public' AND tablename = 'group_invite_requests';

SELECT policyname, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'group_invite_requests'
ORDER BY policyname;

-- 4. Confirm Realtime publication includes the 3 group tables.
SELECT tablename
FROM pg_publication_tables
WHERE pubname = 'supabase_realtime'
  AND tablename IN ('group_invite_requests', 'household_groups', 'household_expenses')
ORDER BY tablename;
```

- [ ] Smoke-test `admin-api` config validation:
  - Setting `sync_interval_minutes` to `0` or `61` returns an error (`sync_interval_minutes must be between 1 and 60`).
  - Setting `sync_interval_minutes` to `5` succeeds and creates an audit log entry.
  - Toggling `hide_amounts_enabled` or `group_splitting_enabled` succeeds for a `features`-permitted admin and rejects non-boolean values.
- [ ] Verify client app behavior:
  - `AppRemoteConfig.instance.load()` fetches the new keys without falling back to parse errors.
  - Cross-user isolation: a third authenticated user cannot `SELECT`, `INSERT`, `UPDATE`, or `DELETE` another pair's rows in `public.group_invite_requests`.
  - Keep `mandatory_app_lock_enabled` set to `false` until you are ready to require PIN/Passkey setup for all users.

---

## 5. Rollback / Safety Notes

- All feature flags can be turned off immediately via `admin-api` (or SQL `UPDATE public.app_config SET value = 'false'::jsonb WHERE key = '...'`) without rolling back schema changes.
- Before releasing the matching app version, note that `CloudSyncService` keeps `account_nickname`, `transaction_time`, and `timezone_offset` in `_localOnlyColumnsByTable` until you decide to enable cloud-syncing those columns directly.
- If a schema rollback is strictly required, drop `public.group_invite_requests` only after confirming no live invite rows exist, remove the 3 added columns if unused, and redeploy the previous `admin-api` revision.
