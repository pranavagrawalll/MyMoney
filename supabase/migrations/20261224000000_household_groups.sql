-- Household Budgets & Shared Group Bill Splitting (Unlimited free entries, RLS enforced)
CREATE TABLE IF NOT EXISTS public.household_groups (
  id TEXT PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  monthly_budget DOUBLE PRECISION NOT NULL DEFAULT 0 CHECK (monthly_budget >= 0),
  members TEXT[] NOT NULL DEFAULT '{}',
  member_user_ids UUID[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.household_expenses (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES public.household_groups(id) ON DELETE CASCADE,
  created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  description TEXT NOT NULL,
  amount DOUBLE PRECISION NOT NULL CHECK (amount > 0),
  paid_by TEXT NOT NULL,
  split_among TEXT[] NOT NULL DEFAULT '{}',
  category TEXT NOT NULL DEFAULT 'Shared',
  expense_date TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_household_groups_owner ON public.household_groups(owner_id);
CREATE INDEX IF NOT EXISTS idx_household_expenses_group ON public.household_expenses(group_id, expense_date DESC);

ALTER TABLE public.household_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.household_expenses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS household_groups_select ON public.household_groups;
CREATE POLICY household_groups_select ON public.household_groups
  FOR SELECT USING (
    auth.uid() = owner_id OR auth.uid() = ANY(member_user_ids)
  );

DROP POLICY IF EXISTS household_groups_modify ON public.household_groups;
CREATE POLICY household_groups_modify ON public.household_groups
  FOR ALL USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS household_expenses_select ON public.household_expenses;
CREATE POLICY household_expenses_select ON public.household_expenses
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.household_groups g
      WHERE g.id = household_expenses.group_id
        AND (g.owner_id = auth.uid() OR auth.uid() = ANY(g.member_user_ids))
    )
  );

DROP POLICY IF EXISTS household_expenses_modify ON public.household_expenses;
CREATE POLICY household_expenses_modify ON public.household_expenses
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.household_groups g
      WHERE g.id = household_expenses.group_id
        AND (g.owner_id = auth.uid() OR auth.uid() = ANY(g.member_user_ids))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.household_groups g
      WHERE g.id = household_expenses.group_id
        AND (g.owner_id = auth.uid() OR auth.uid() = ANY(g.member_user_ids))
    )
  );
