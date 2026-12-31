-- MyMoney v17 Feature Flags, Account/Transaction Enhancements, Group Splitting Requests & Strict RLS

INSERT INTO public.app_config (key, value) VALUES
  ('custom_categories_enabled', 'true'::jsonb),
  ('hide_amounts_enabled', 'true'::jsonb),
  ('transaction_templates_enabled', 'true'::jsonb),
  ('group_splitting_enabled', 'true'::jsonb),
  ('qr_invites_enabled', 'true'::jsonb),
  ('contacts_discovery_enabled', 'true'::jsonb),
  ('lending_balance_sync_enabled', 'true'::jsonb),
  ('overlay_popups_enabled', 'true'::jsonb),
  ('mandatory_app_lock_enabled', 'false'::jsonb),
  ('sync_interval_minutes', '5'::jsonb)
ON CONFLICT (key) DO NOTHING;

-- Optional account nickname, transaction time & timezone metadata, and group member nicknames.
ALTER TABLE public.accounts
  ADD COLUMN IF NOT EXISTS account_nickname TEXT;

ALTER TABLE public.finance_transactions
  ADD COLUMN IF NOT EXISTS transaction_time TEXT,
  ADD COLUMN IF NOT EXISTS timezone_offset TEXT;

ALTER TABLE public.household_groups
  ADD COLUMN IF NOT EXISTS member_nicknames JSONB NOT NULL DEFAULT '{}'::jsonb;

-- Live friend & group splitting Accept / Decline request queue (RLS-protected).
CREATE TABLE IF NOT EXISTS public.group_invite_requests (
  id TEXT PRIMARY KEY,
  group_id TEXT NOT NULL REFERENCES public.household_groups(id) ON DELETE CASCADE,
  group_name TEXT NOT NULL,
  from_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  from_identifier TEXT NOT NULL,
  target_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  target_identifier TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'declined')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_group_invite_requests_target
  ON public.group_invite_requests(target_user_id, status);
CREATE INDEX IF NOT EXISTS idx_group_invite_requests_from
  ON public.group_invite_requests(from_user_id, status);

ALTER TABLE public.group_invite_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS group_invite_requests_select ON public.group_invite_requests;
CREATE POLICY group_invite_requests_select ON public.group_invite_requests
  FOR SELECT USING (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  );

DROP POLICY IF EXISTS group_invite_requests_insert ON public.group_invite_requests;
CREATE POLICY group_invite_requests_insert ON public.group_invite_requests
  FOR INSERT WITH CHECK (auth.uid() = from_user_id);

DROP POLICY IF EXISTS group_invite_requests_update ON public.group_invite_requests;
CREATE POLICY group_invite_requests_update ON public.group_invite_requests
  FOR UPDATE USING (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  )
  WITH CHECK (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  );

DROP POLICY IF EXISTS group_invite_requests_delete ON public.group_invite_requests;
CREATE POLICY group_invite_requests_delete ON public.group_invite_requests
  FOR DELETE USING (auth.uid() = from_user_id);

-- Ensure Realtime replication covers synced ledger & group tables.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.group_invite_requests;
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.household_groups;
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.household_expenses;
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
  END IF;
END $$;
