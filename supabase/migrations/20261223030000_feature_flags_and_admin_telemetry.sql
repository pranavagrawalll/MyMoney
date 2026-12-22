-- New feature flags for MyMoney v1.0.0 remote toggles & privacy-safe admin metadata tables.
insert into public.app_config (key, value, description)
values
  ('smart_calculator_enabled', 'true'::jsonb, 'Whether Smart Calculator, FX, EMI, SIP, GST, Split, and Units are enabled.'),
  ('duplicate_charge_tracker_enabled', 'true'::jsonb, 'Whether Duplicate Charge detection, auto-merge, and Refund Tracker banners are enabled.'),
  ('bill_scan_and_attach_enabled', 'true'::jsonb, 'Whether Bill Attachment and Bill Scan OCR are enabled.'),
  ('mymoney_coins_enabled', 'true'::jsonb, 'Whether the MyMoney Coins Wallet and anti-cheat rewards are enabled.'),
  ('news_feed_enabled', 'true'::jsonb, 'Whether Scam Alerts, Cyber Crime, Finance, and RBI News feed is enabled.'),
  ('passkey_login_enabled', 'true'::jsonb, 'Whether Try other ways Passkey login is enabled.'),
  ('help_support_enabled', 'true'::jsonb, 'Whether Help & Support ticketing inside Feedback is enabled.')
on conflict (key) do nothing;

-- Privacy-safe metadata tables for Admin Console visibility.
-- These tables NEVER store receipt images, raw SMS bodies, or personal financial balances.
create table if not exists public.coins_ledger_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  event_type text not null check (event_type in ('issued', 'scan', 'duplicate_block', 'reversal', 'adjustment')),
  amount integer not null default 0,
  reason text,
  source text,
  created_at timestamptz not null default now()
);

create table if not exists public.duplicate_charge_stats (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  event_type text not null check (event_type in ('flagged', 'merged', 'pending', 'received')),
  amount numeric(12, 2) not null default 0,
  detection_source text,
  created_at timestamptz not null default now()
);

create table if not exists public.bill_scan_usage_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  event_type text not null check (event_type in ('scanned', 'attached')),
  has_ocr boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.coins_ledger_events enable row level security;
alter table public.duplicate_charge_stats enable row level security;
alter table public.bill_scan_usage_events enable row level security;

create policy "Users insert own coins metadata"
  on public.coins_ledger_events for insert to authenticated
  with check (auth.uid() = user_id);

create policy "Users insert own duplicate stats metadata"
  on public.duplicate_charge_stats for insert to authenticated
  with check (auth.uid() = user_id);

create policy "Users insert own bill scan metadata"
  on public.bill_scan_usage_events for insert to authenticated
  with check (auth.uid() = user_id);

grant select, insert on public.coins_ledger_events to service_role;
grant select, insert on public.duplicate_charge_stats to service_role;
grant select, insert on public.bill_scan_usage_events to service_role;
