-- MyMoney 2027: Member Directory Lookup RPC & Rejection Notification Support

-- 1. Safe database lookup RPC for username / phone / email matching
--    (used by Lending, Borrowing, Safekeeping, and Group Splitting).
CREATE OR REPLACE FUNCTION public.search_mymoney_users(p_query TEXT)
RETURNS TABLE (
  user_id UUID,
  username TEXT,
  full_name TEXT,
  email TEXT,
  phone_number TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_clean TEXT := lower(trim(regexp_replace(coalesce(p_query, ''), '^@+', '')));
BEGIN
  IF length(v_clean) < 2 THEN
    RETURN;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'profiles'
  ) THEN
    RETURN QUERY
    SELECT
      p.id AS user_id,
      p.username::TEXT,
      p.full_name::TEXT,
      p.email::TEXT,
      p.phone_number::TEXT
    FROM public.profiles p
    WHERE p.id <> auth.uid()
      AND (
        lower(coalesce(p.username, '')) LIKE '%' || v_clean || '%'
        OR lower(coalesce(p.email, '')) LIKE '%' || v_clean || '%'
        OR lower(coalesce(p.phone_number, '')) LIKE '%' || v_clean || '%'
        OR lower(coalesce(p.full_name, '')) LIKE '%' || v_clean || '%'
      )
    LIMIT 15;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.search_mymoney_users(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.search_mymoney_users(TEXT) TO authenticated;

-- 2. Extend member_link_notifications with rejection / resolution metadata
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'member_link_notifications'
  ) THEN
    ALTER TABLE public.member_link_notifications
      ADD COLUMN IF NOT EXISTS responded_at TIMESTAMPTZ,
      ADD COLUMN IF NOT EXISTS responder_name TEXT,
      ADD COLUMN IF NOT EXISTS requester_notified BOOLEAN NOT NULL DEFAULT false;
  END IF;
END $$;

-- 3. Trigger: when a recipient rejects a member link request, automatically
--    enqueue a rejection notification row back to the requester.
CREATE OR REPLACE FUNCTION public.notify_requester_on_member_reject()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status = 'declined' AND OLD.status IS DISTINCT FROM 'declined' AND NOT NEW.requester_notified THEN
    INSERT INTO public.member_link_notifications (
      id,
      source_type,
      entry_id,
      from_user_id,
      target_user_id,
      target_identifier,
      member_name,
      title,
      message,
      status,
      requester_notified
    )
    VALUES (
      'rej_' || NEW.id || '_' || floor(extract(epoch FROM now()))::TEXT,
      NEW.source_type,
      NEW.entry_id,
      coalesce(NEW.target_user_id, NEW.from_user_id),
      NEW.from_user_id,
      NEW.target_identifier,
      coalesce(NEW.responder_name, NEW.member_name, NEW.target_identifier),
      'Request rejected by ' || coalesce(NEW.responder_name, NEW.member_name, NEW.target_identifier),
      coalesce(NEW.responder_name, NEW.member_name, NEW.target_identifier)
        || ' rejected your ' || NEW.source_type || ' connection request.',
      'declined',
      true
    )
    ON CONFLICT (id) DO NOTHING;

    NEW.responded_at := now();
    NEW.requester_notified := true;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_member_link_reject_notify ON public.member_link_notifications;
CREATE TRIGGER trg_member_link_reject_notify
  BEFORE UPDATE ON public.member_link_notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_requester_on_member_reject();
