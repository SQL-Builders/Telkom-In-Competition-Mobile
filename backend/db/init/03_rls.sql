-- Helper: extract authenticated user UUID from PostgREST JWT claims
CREATE OR REPLACE FUNCTION public.current_user_id()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT nullif(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid;
$$;

-- Trigger: enforce server-side updated_at timestamps
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_profiles_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_participations_updated_at ON public.participations;
CREATE TRIGGER trg_participations_updated_at
  BEFORE UPDATE ON public.participations
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_deadline_reminders_updated_at ON public.deadline_reminders;
CREATE TRIGGER trg_deadline_reminders_updated_at
  BEFORE UPDATE ON public.deadline_reminders
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_notification_preferences_updated_at ON public.notification_preferences;
CREATE TRIGGER trg_notification_preferences_updated_at
  BEFORE UPDATE ON public.notification_preferences
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Lock down internal auth schema completely from PostgREST roles
REVOKE ALL ON SCHEMA auth FROM PUBLIC, web_anon, authenticated, authenticator;
REVOKE ALL ON ALL TABLES IN SCHEMA auth FROM PUBLIC, web_anon, authenticated, authenticator;

GRANT USAGE ON SCHEMA auth TO auth_service;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA auth TO auth_service;

-- Public schema grants (principle of least privilege)
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, web_anon, authenticated;
GRANT USAGE ON SCHEMA public TO web_anon, authenticated, auth_service;
GRANT EXECUTE ON FUNCTION public.current_user_id() TO web_anon, authenticated;

-- auth_service privileges on public tables (profile creation, welcome/system notifications)
GRANT SELECT, INSERT, UPDATE ON public.profiles TO auth_service;
GRANT SELECT, INSERT ON public.notifications TO auth_service;
GRANT SELECT, INSERT ON public.notification_preferences TO auth_service;

-- competitions: read-only for web_anon & authenticated
GRANT SELECT ON public.competitions TO web_anon, authenticated;

-- profiles: authenticated may only SELECT own row and UPDATE mutable fields (not user_id/email)
GRANT SELECT, UPDATE (full_name, university, major, bio, interests, skills)
  ON public.profiles TO authenticated;

-- participations & deadline_reminders: owner-scoped CRUD
GRANT SELECT, INSERT, UPDATE, DELETE ON public.participations TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.deadline_reminders TO authenticated;

-- notifications: authenticated may ONLY SELECT own rows and UPDATE is_read (NO INSERT/DELETE)
GRANT SELECT, UPDATE (is_read) ON public.notifications TO authenticated;

-- notification_preferences: authenticated may SELECT/INSERT/UPDATE own row
GRANT SELECT, INSERT, UPDATE (deadline_reminders, relevant_competitions, competition_updates)
  ON public.notification_preferences TO authenticated;

-- Enable & force RLS on all user-owned tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;

ALTER TABLE public.participations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.participations FORCE ROW LEVEL SECURITY;

ALTER TABLE public.deadline_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deadline_reminders FORCE ROW LEVEL SECURITY;

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications FORCE ROW LEVEL SECURITY;

ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences FORCE ROW LEVEL SECURITY;

-- Policies: profiles
CREATE POLICY profiles_select_own ON public.profiles
  FOR SELECT TO authenticated
  USING (user_id = public.current_user_id());

CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE TO authenticated
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

CREATE POLICY profiles_auth_service_all ON public.profiles
  FOR ALL TO auth_service
  USING (true)
  WITH CHECK (true);

-- Policies: participations
CREATE POLICY participations_own_all ON public.participations
  FOR ALL TO authenticated
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

-- Policies: deadline_reminders
CREATE POLICY deadline_reminders_own_all ON public.deadline_reminders
  FOR ALL TO authenticated
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

-- Policies: notifications (read + mark-read only for authenticated; insert only by auth_service)
CREATE POLICY notifications_select_own ON public.notifications
  FOR SELECT TO authenticated
  USING (user_id = public.current_user_id());

CREATE POLICY notifications_update_own ON public.notifications
  FOR UPDATE TO authenticated
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

CREATE POLICY notifications_auth_service_all ON public.notifications
  FOR ALL TO auth_service
  USING (true)
  WITH CHECK (true);

-- Policies: notification_preferences
CREATE POLICY notification_preferences_select_own ON public.notification_preferences
  FOR SELECT TO authenticated
  USING (user_id = public.current_user_id());

CREATE POLICY notification_preferences_insert_own ON public.notification_preferences
  FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_user_id());

CREATE POLICY notification_preferences_update_own ON public.notification_preferences
  FOR UPDATE TO authenticated
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

CREATE POLICY notification_preferences_auth_service_all ON public.notification_preferences
  FOR ALL TO auth_service
  USING (true)
  WITH CHECK (true);
