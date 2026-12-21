-- Apply a single owner-bound policy to the existing MyMoney sync tables.
-- Their original schema is deployed separately; skip absent tables rather than
-- making a fresh project migration fail before that schema has been provisioned.
do $$
declare
  target_table text;
  owner_column text;
  existing_policy record;
begin
  foreach target_table in array array[
    'user_profiles',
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
      raise notice 'Skipping RLS hardening for public.%: table is not deployed', target_table;
      continue;
    end if;

    owner_column := case
      when target_table = 'user_profiles' then 'user_id'
      else 'owner_account_id'
    end;

    if not exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and information_schema.columns.table_name = target_table
        and information_schema.columns.column_name = owner_column
    ) then
      raise exception 'Cannot harden public.%: expected owner column % is missing',
        target_table, owner_column;
    end if;

    execute format('alter table public.%I enable row level security', target_table);

    for existing_policy in
      select pg_policies.policyname
      from pg_policies
      where schemaname = 'public'
        and pg_policies.tablename = target_table
    loop
      execute format(
        'drop policy %I on public.%I',
        existing_policy.policyname,
        target_table
      );
    end loop;

    execute format(
      'revoke all on table public.%I from public, anon, authenticated',
      target_table
    );
    execute format(
      'grant select, insert, update, delete on table public.%I to authenticated',
      target_table
    );
    execute format(
      'create policy mymoney_owner_isolation on public.%I '
      'for all to authenticated '
      'using ((select auth.uid()) = %I) '
      'with check ((select auth.uid()) = %I)',
      target_table,
      owner_column,
      owner_column
    );

    if target_table = 'user_profiles' then
      execute $sql$
        create or replace function public.guard_profile_phone_verification()
        returns trigger
        language plpgsql
        set search_path = ''
        as $function$
        begin
          if coalesce(auth.role(), '') <> 'service_role' then
            if tg_op = 'INSERT' then
              if new.phone_verified then
                raise exception 'Phone verification must be completed through the verification flow';
              end if;
            elsif tg_op = 'UPDATE' then
              if new.phone_verified is distinct from old.phone_verified
                or (old.phone_verified and new.phone_number is distinct from old.phone_number) then
                raise exception 'Phone verification fields are managed by the verification service';
              end if;
            end if;
          end if;
          return new;
        end;
        $function$;
      $sql$;
      execute 'revoke all on function public.guard_profile_phone_verification() from public, anon, authenticated';
      execute 'grant execute on function public.guard_profile_phone_verification() to service_role';
      execute 'drop trigger if exists guard_profile_phone_verification on public.user_profiles';
      execute 'create trigger guard_profile_phone_verification before insert or update on public.user_profiles for each row execute function public.guard_profile_phone_verification()';
    end if;
  end loop;
end;
$$;