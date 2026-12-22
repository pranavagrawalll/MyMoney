create table if not exists public.admin_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  display_name text,
  is_super_admin boolean not null default false,
  permissions text[] not null default '{}',
  is_active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint admin_roles_permissions_allowed check (
    permissions <@ array['feedback', 'users', 'features', 'website', 'database']::text[]
  )
);

create table if not exists public.app_config (
  key text primary key,
  value jsonb not null,
  description text,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

create table if not exists public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users(id),
  actor_email text,
  action text not null,
  target_type text,
  target_id text,
  old_value jsonb,
  new_value jsonb,
  created_at timestamptz not null default now()
);

create index if not exists admin_audit_logs_created_at_idx
  on public.admin_audit_logs (created_at desc);

create table if not exists public.system_health_logs (
  id uuid primary key default gen_random_uuid(),
  service_name text not null,
  status text not null check (status in ('ok', 'warning', 'error')),
  latency_ms int,
  message text,
  meta jsonb,
  created_at timestamptz not null default now()
);

create index if not exists system_health_logs_service_created_at_idx
  on public.system_health_logs (service_name, created_at desc);

alter table public.app_feedback
  add column if not exists status text not null default 'new';

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'app_feedback_status_allowed'
      and conrelid = 'public.app_feedback'::regclass
  ) then
    alter table public.app_feedback
      add constraint app_feedback_status_allowed
      check (status in ('new', 'reviewed', 'resolved'));
  end if;
end;
$$;

create or replace function public.is_active_super_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.admin_roles as ar
    where ar.user_id = (select auth.uid())
      and ar.is_active and ar.is_super_admin
  );
$$;

revoke all on function public.is_active_super_admin() from public, anon;
grant execute on function public.is_active_super_admin() to authenticated, service_role;

create or replace function public.guard_admin_roles()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  executing_superuser boolean;
  actor_is_active_super_admin boolean;
begin
  select coalesce(roles.rolsuper, false) into executing_superuser
  from pg_catalog.pg_roles as roles where roles.rolname = current_user;

  if executing_superuser then
    if tg_op = 'DELETE' then return old; end if;
    return new;
  end if;

  select exists (
    select 1 from public.admin_roles as ar
    where ar.user_id = (select auth.uid())
      and ar.is_active and ar.is_super_admin
  ) into actor_is_active_super_admin;

  if not actor_is_active_super_admin then
    raise exception 'Only an active Super Admin can manage administrator roles'
      using errcode = '42501';
  end if;

  if tg_op in ('UPDATE', 'DELETE') and old.is_super_admin then
    raise exception 'The Super Admin role is locked' using errcode = '42501';
  end if;

  if tg_op <> 'DELETE' and new.is_super_admin then
    raise exception 'The Super Admin role cannot be assigned through the admin portal'
      using errcode = '42501';
  end if;

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

revoke all on function public.guard_admin_roles() from public, anon, authenticated;
drop trigger if exists guard_admin_roles on public.admin_roles;
create trigger guard_admin_roles
  before insert or update or delete on public.admin_roles
  for each row execute function public.guard_admin_roles();

create or replace function public.set_admin_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke all on function public.set_admin_updated_at() from public, anon, authenticated;
drop trigger if exists set_admin_roles_updated_at on public.admin_roles;
create trigger set_admin_roles_updated_at
  before update on public.admin_roles
  for each row execute function public.set_admin_updated_at();
drop trigger if exists set_app_config_updated_at on public.app_config;
create trigger set_app_config_updated_at
  before update on public.app_config
  for each row execute function public.set_admin_updated_at();

alter table public.admin_roles enable row level security;
alter table public.app_config enable row level security;
alter table public.admin_audit_logs enable row level security;
alter table public.system_health_logs enable row level security;

revoke all on public.admin_roles from public, anon, authenticated;
grant select, insert, update, delete on public.admin_roles to authenticated;
revoke insert, update, delete, truncate on public.admin_roles from service_role;
grant select on public.admin_roles to service_role;
drop policy if exists active_super_admin_reads_admin_roles on public.admin_roles;
create policy active_super_admin_reads_admin_roles on public.admin_roles
  for select to authenticated using (public.is_active_super_admin());
drop policy if exists active_super_admin_inserts_sub_admins on public.admin_roles;
create policy active_super_admin_inserts_sub_admins on public.admin_roles
  for insert to authenticated
  with check (public.is_active_super_admin() and not is_super_admin);
drop policy if exists active_super_admin_updates_sub_admins on public.admin_roles;
create policy active_super_admin_updates_sub_admins on public.admin_roles
  for update to authenticated
  using (public.is_active_super_admin() and not is_super_admin)
  with check (public.is_active_super_admin() and not is_super_admin);
drop policy if exists active_super_admin_deletes_sub_admins on public.admin_roles;
create policy active_super_admin_deletes_sub_admins on public.admin_roles
  for delete to authenticated
  using (public.is_active_super_admin() and not is_super_admin);

revoke all on public.app_config from public, anon, authenticated;
grant select on public.app_config to anon, authenticated;
revoke delete, truncate on public.app_config from service_role;
grant select, insert, update on public.app_config to service_role;
drop policy if exists public_reads_app_config on public.app_config;
create policy public_reads_app_config on public.app_config
  for select to anon, authenticated using (true);

revoke all on public.admin_audit_logs from public, anon, authenticated;
revoke update, delete, truncate on public.admin_audit_logs from service_role;
grant select on public.admin_audit_logs to authenticated;
grant insert, select on public.admin_audit_logs to service_role;
drop policy if exists active_super_admin_reads_admin_audit_logs on public.admin_audit_logs;
create policy active_super_admin_reads_admin_audit_logs on public.admin_audit_logs
  for select to authenticated using (public.is_active_super_admin());
drop policy if exists service_role_inserts_admin_audit_logs on public.admin_audit_logs;
create policy service_role_inserts_admin_audit_logs on public.admin_audit_logs
  for insert to service_role with check (true);

revoke all on public.system_health_logs from public, anon, authenticated;
revoke update, delete, truncate on public.system_health_logs from service_role;
grant select on public.system_health_logs to authenticated;
grant insert, select on public.system_health_logs to service_role;
drop policy if exists active_super_admin_reads_system_health_logs on public.system_health_logs;
create policy active_super_admin_reads_system_health_logs on public.system_health_logs
  for select to authenticated using (public.is_active_super_admin());
drop policy if exists service_role_inserts_system_health_logs on public.system_health_logs;
create policy service_role_inserts_system_health_logs on public.system_health_logs
  for insert to service_role with check (true);

insert into public.app_config (key, value, description)
values
  ('public_site_live', 'true'::jsonb, 'Whether the public MyMoney website is available.'),
  ('maintenance_message', to_jsonb('MyMoney is temporarily under scheduled maintenance. We''ll be back shortly.'::text), 'Message shown while the public website is in maintenance mode.'),
  ('finance_news_enabled', 'true'::jsonb, 'Whether finance news is available in the public app.'),
  ('market_watch_enabled', 'true'::jsonb, 'Whether live market watch is available in the public app.')
on conflict (key) do nothing;