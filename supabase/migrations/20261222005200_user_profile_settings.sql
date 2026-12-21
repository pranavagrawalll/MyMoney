alter table if exists public.user_profiles
  add column if not exists profile_settings jsonb not null default '{}'::jsonb;