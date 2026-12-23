-- Enable Supabase Realtime replication for public.autopay_mandates
-- (and ensure the expected owner_account_id filter column is present).
-- Also ensures any other MyMoney synced table that exists is included in
-- the supabase_realtime publication idempotently.
do $$
declare
  target_table text;
begin
  foreach target_table in array array[
    'accounts',
    'categories',
    'finance_transactions',
    'transfers',
    'budgets',
    'investment_transactions',
    'refund_trackers',
    'autopay_mandates'
  ] loop
    if to_regclass(format('public.%I', target_table)) is null then
      raise notice 'Skipping Realtime setup for public.%: table is not deployed', target_table;
      continue;
    end if;

    if not exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and information_schema.columns.table_name = target_table
        and information_schema.columns.column_name = 'owner_account_id'
    ) then
      raise notice 'Skipping Realtime setup for public.%: column owner_account_id not found', target_table;
      continue;
    end if;

    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = target_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', target_table);
      raise notice 'Added public.% to supabase_realtime publication', target_table;
    end if;
  end loop;
end;
$$;
