create table if not exists public.phone_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  phone_number text not null check (phone_number ~ '^\+[1-9][0-9]{6,14}$'),
  code text not null check (code ~ '^MM-[0-9]{6}$'),
  verified boolean not null default false,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint phone_verifications_user_code_unique unique (user_id, code)
);

create index if not exists phone_verifications_lookup_idx
  on public.phone_verifications (phone_number, code, expires_at)
  where verified = false;

alter table public.phone_verifications enable row level security;

drop policy if exists "users read their own phone verifications"
  on public.phone_verifications;
create policy "users read their own phone verifications"
  on public.phone_verifications for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists "users create their own phone verifications"
  on public.phone_verifications;
create policy "users create their own phone verifications"
  on public.phone_verifications for insert to authenticated
  with check (
    auth.uid() = user_id
    and expires_at > now()
    and expires_at <= now() + interval '5 minutes'
  );

revoke all on public.phone_verifications from anon, public;
grant select, insert on public.phone_verifications to authenticated;
grant all on public.phone_verifications to service_role;

alter table public.user_profiles
  add column if not exists phone_number text,
  add column if not exists phone_verified boolean not null default false;

do $$
begin
  alter publication supabase_realtime add table public.phone_verifications;
exception
  when duplicate_object then null;
end;
$$;
