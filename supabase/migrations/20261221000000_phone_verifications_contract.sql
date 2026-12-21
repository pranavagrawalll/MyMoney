-- Upgrade installations that already applied the initial reverse-OTP schema.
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

drop index if exists public.phone_verifications_lookup_idx;

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'phone_verifications'
      and column_name = 'phone_e164'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'phone_verifications'
      and column_name = 'phone_number'
  ) then
    alter table public.phone_verifications rename column phone_e164 to phone_number;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'phone_verifications'
      and column_name = 'phone_number'
  ) then
    alter table public.phone_verifications add column phone_number text;
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'phone_verifications'
      and column_name = 'verified'
  ) then
    alter table public.phone_verifications
      add column verified boolean not null default false;
  end if;

  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'phone_verifications'
      and column_name = 'verified_at'
  ) then
    update public.phone_verifications
      set verified = (verified_at is not null)
      where verified is distinct from (verified_at is not null);
    alter table public.phone_verifications drop column verified_at;
  end if;
end;
$$;

alter table public.phone_verifications
  alter column verified set default false,
  alter column verified set not null;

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