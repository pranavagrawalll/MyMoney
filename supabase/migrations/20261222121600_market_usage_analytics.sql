create table if not exists public.market_usage_events (
  id uuid primary key default gen_random_uuid(),
  item_key text not null check (item_key ~ '^[a-z0-9][a-z0-9._-]{0,119}$'),
  item_type text not null check (item_type in ('graph', 'commodity', 'stock')),
  action text not null check (action in ('view', 'toggle_on', 'toggle_off')),
  created_at timestamptz not null default now()
);

create index if not exists market_usage_events_created_at_idx
  on public.market_usage_events (created_at desc);

create index if not exists market_usage_events_aggregate_idx
  on public.market_usage_events (item_type, item_key, action, created_at desc);

alter table public.market_usage_events enable row level security;
revoke all on public.market_usage_events from public, anon, authenticated;
grant insert on public.market_usage_events to anon, authenticated;

drop policy if exists market_usage_events_anon_insert
  on public.market_usage_events;
create policy market_usage_events_anon_insert
  on public.market_usage_events
  for insert
  to anon, authenticated
  with check (
    item_key ~ '^[a-z0-9][a-z0-9._-]{0,119}$' and
    item_type in ('graph', 'commodity', 'stock') and
    action in ('view', 'toggle_on', 'toggle_off') and
    created_at >= now() - interval '1 minute' and
    created_at <= now() + interval '5 minutes'
  );

drop function if exists public.admin_market_usage_summary(timestamptz);

create function public.admin_market_usage_summary(
  p_since timestamptz default now() - interval '30 days'
)
returns table (
  item_key text,
  item_type text,
  event_count bigint,
  view_count bigint,
  toggle_on_count bigint,
  toggle_off_count bigint,
  last_seen timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select events.item_key, events.item_type,
         count(*) as event_count,
         count(*) filter (where events.action = 'view') as view_count,
         count(*) filter (where events.action = 'toggle_on') as toggle_on_count,
         count(*) filter (where events.action = 'toggle_off') as toggle_off_count,
         max(events.created_at) as last_seen
  from public.market_usage_events as events
  where events.created_at >= coalesce(p_since, now() - interval '30 days')
  group by events.item_key, events.item_type
  order by event_count desc, last_seen desc;
$$;

revoke all on function public.admin_market_usage_summary(timestamptz)
  from public, anon, authenticated;
grant execute on function public.admin_market_usage_summary(timestamptz)
  to service_role;