-- MyMoney 2027: Server-Driven Live Push, Forced Update Controls & Optional Member Linking

-- 1. Remote Live-Push & Forced Update configuration keys
INSERT INTO public.app_config (key, value) VALUES
  ('remote_config_version', '1'::jsonb),
  ('push_mode', '"live_push"'::jsonb),
  ('last_pushed_at', '""'::jsonb),
  ('remote_push_note', '""'::jsonb),
  ('force_update_enabled', 'false'::jsonb),
  ('min_supported_version', '"1.0.0"'::jsonb),
  ('latest_app_version', '"1.0.0"'::jsonb),
  ('force_update_message', '"New version available, kindly update the app"'::jsonb),
  ('force_update_download_url', '"https://github.com/pranavagrawalll/MyMoney/releases"'::jsonb),
  ('remote_announcement_banner', '""'::jsonb),
  ('remote_copy_overrides', '{}'::jsonb),
  ('remote_theme_overrides', '{}'::jsonb),
  ('remote_layout_defaults', '{}'::jsonb),
  ('remote_feature_badges', '{}'::jsonb),
  ('remote_student_offers', '[]'::jsonb)
ON CONFLICT (key) DO NOTHING;

-- 2. Optional member linking columns on lending & safekeeping (if tables exist)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'lending_entries') THEN
    ALTER TABLE public.lending_entries
      ADD COLUMN IF NOT EXISTS linked_member_name TEXT,
      ADD COLUMN IF NOT EXISTS linked_member_identifier TEXT,
      ADD COLUMN IF NOT EXISTS linked_member_status TEXT NOT NULL DEFAULT 'none';
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'safekeeping_entries') THEN
    ALTER TABLE public.safekeeping_entries
      ADD COLUMN IF NOT EXISTS linked_member_name TEXT,
      ADD COLUMN IF NOT EXISTS linked_member_identifier TEXT,
      ADD COLUMN IF NOT EXISTS linked_member_status TEXT NOT NULL DEFAULT 'none';
  END IF;
END $$;

-- 3. In-app member link notifications & reminders queue (strict RLS)
CREATE TABLE IF NOT EXISTS public.member_link_notifications (
  id TEXT PRIMARY KEY,
  source_type TEXT NOT NULL CHECK (source_type IN ('lending', 'safekeeping')),
  entry_id TEXT NOT NULL,
  from_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  target_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  target_identifier TEXT NOT NULL,
  member_name TEXT,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'declined', 'read')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_member_link_notifications_target
  ON public.member_link_notifications(target_user_id, status);

ALTER TABLE public.member_link_notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS member_link_notifications_select ON public.member_link_notifications;
CREATE POLICY member_link_notifications_select ON public.member_link_notifications
  FOR SELECT USING (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  );

DROP POLICY IF EXISTS member_link_notifications_insert ON public.member_link_notifications;
CREATE POLICY member_link_notifications_insert ON public.member_link_notifications
  FOR INSERT WITH CHECK (auth.uid() = from_user_id);

DROP POLICY IF EXISTS member_link_notifications_update ON public.member_link_notifications;
CREATE POLICY member_link_notifications_update ON public.member_link_notifications
  FOR UPDATE USING (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  )
  WITH CHECK (
    auth.uid() = from_user_id OR auth.uid() = target_user_id
  );

-- 4. Ensure Realtime covers live app_config pushes and member notifications
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.app_config;
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.member_link_notifications;
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
  END IF;
END $$;
