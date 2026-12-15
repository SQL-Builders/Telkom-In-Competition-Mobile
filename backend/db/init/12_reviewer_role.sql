-- Reviewer role, submission_reviewers assignment table, and strict RLS.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'reviewer') THEN
    CREATE ROLE reviewer NOLOGIN;
  END IF;
END $$;

GRANT reviewer TO authenticator;

-- 1. Allow 'reviewer' role in auth.users and mirror role column on public.profiles
ALTER TABLE auth.users DROP CONSTRAINT IF EXISTS users_role_check;
ALTER TABLE auth.users
  ADD CONSTRAINT users_role_check CHECK (role IN ('authenticated', 'reviewer', 'admin'));

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS role text NOT NULL DEFAULT 'authenticated';

ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_role_check;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_role_check CHECK (role IN ('authenticated', 'reviewer', 'admin'));

-- Sync existing roles from auth.users to public.profiles
UPDATE public.profiles p
SET role = u.role
FROM auth.users u
WHERE u.id = p.user_id AND p.role IS DISTINCT FROM u.role;

-- 2. Submission reviewers assignment table
CREATE TABLE IF NOT EXISTS public.submission_reviewers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  submission_id uuid NOT NULL REFERENCES public.submissions(id) ON DELETE CASCADE,
  reviewer_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reviewer_name text NOT NULL DEFAULT '' CHECK (char_length(reviewer_name) <= 100),
  reviewer_email text NOT NULL DEFAULT '' CHECK (char_length(reviewer_email) <= 254),
  assigned_by uuid DEFAULT public.current_user_id() REFERENCES auth.users(id) ON DELETE SET NULL,
  assigned_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (submission_id, reviewer_id)
);

CREATE INDEX IF NOT EXISTS submission_reviewers_sub_idx
  ON public.submission_reviewers (submission_id);

CREATE INDEX IF NOT EXISTS submission_reviewers_rev_idx
  ON public.submission_reviewers (reviewer_id, assigned_at DESC);

-- 3. Populate reviewer_name & reviewer_email authoritatively and verify reviewer role
CREATE OR REPLACE FUNCTION public.prepare_submission_reviewer()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user record;
BEGIN
  SELECT u.role, p.full_name, p.email
  INTO v_user
  FROM auth.users u
  JOIN public.profiles p ON p.user_id = u.id
  WHERE u.id = NEW.reviewer_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Reviewer account not found';
  END IF;

  IF v_user.role NOT IN ('reviewer', 'admin') THEN
    RAISE EXCEPTION 'Target user does not have reviewer or admin role';
  END IF;

  NEW.reviewer_name := COALESCE(NULLIF(trim(v_user.full_name), ''), 'Reviewer');
  NEW.reviewer_email := COALESCE(v_user.email, '');
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_submission_reviewers_prepare ON public.submission_reviewers;
CREATE TRIGGER trg_submission_reviewers_prepare
  BEFORE INSERT ON public.submission_reviewers
  FOR EACH ROW EXECUTE FUNCTION public.prepare_submission_reviewer();

-- 4. Notify reviewer automatically when assigned to a submission
CREATE OR REPLACE FUNCTION public.notify_reviewer_on_assignment()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_sub record;
BEGIN
  SELECT s.team_name, s.title, s.competition_id
  INTO v_sub
  FROM public.submissions s
  WHERE s.id = NEW.submission_id;

  IF FOUND THEN
    INSERT INTO public.notifications (user_id, type, title, message, competition_id)
    VALUES (
      NEW.reviewer_id,
      'update',
      'New Proposal Assigned',
      left('You have been assigned to review "' || v_sub.title || '" by ' || v_sub.team_name || '.', 500),
      v_sub.competition_id
    );
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_submission_reviewers_notify ON public.submission_reviewers;
CREATE TRIGGER trg_submission_reviewers_notify
  AFTER INSERT ON public.submission_reviewers
  FOR EACH ROW EXECUTE FUNCTION public.notify_reviewer_on_assignment();

-- 5. Grants & RLS for reviewer and admin
GRANT USAGE ON SCHEMA public TO reviewer;
GRANT EXECUTE ON FUNCTION public.current_user_id() TO reviewer;

GRANT SELECT ON public.competitions, public.campuses, public.competition_schedules TO reviewer;
GRANT SELECT ON public.profiles TO reviewer;
GRANT SELECT ON public.participations TO reviewer;
GRANT SELECT ON public.submission_reviewers TO reviewer;
GRANT SELECT, UPDATE (status, score, feedback) ON public.submissions TO reviewer;
GRANT SELECT, UPDATE (is_read) ON public.notifications TO reviewer;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.submission_reviewers TO admin;

ALTER TABLE public.submission_reviewers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.submission_reviewers FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS submission_reviewers_admin_all ON public.submission_reviewers;
CREATE POLICY submission_reviewers_admin_all ON public.submission_reviewers
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS submission_reviewers_reviewer_select ON public.submission_reviewers;
CREATE POLICY submission_reviewers_reviewer_select ON public.submission_reviewers
  FOR SELECT TO reviewer
  USING (reviewer_id = public.current_user_id());

-- Reviewer policies on existing tables
DROP POLICY IF EXISTS competitions_reviewer_select ON public.competitions;
CREATE POLICY competitions_reviewer_select ON public.competitions
  FOR SELECT TO reviewer
  USING (true);

DROP POLICY IF EXISTS campuses_reviewer_select ON public.campuses;
CREATE POLICY campuses_reviewer_select ON public.campuses
  FOR SELECT TO reviewer
  USING (true);

DROP POLICY IF EXISTS profiles_reviewer_select_own ON public.profiles;
CREATE POLICY profiles_reviewer_select_own ON public.profiles
  FOR SELECT TO reviewer
  USING (user_id = public.current_user_id());

DROP POLICY IF EXISTS notifications_reviewer_select_own ON public.notifications;
CREATE POLICY notifications_reviewer_select_own ON public.notifications
  FOR SELECT TO reviewer
  USING (user_id = public.current_user_id());

DROP POLICY IF EXISTS notifications_reviewer_update_own ON public.notifications;
CREATE POLICY notifications_reviewer_update_own ON public.notifications
  FOR UPDATE TO reviewer
  USING (user_id = public.current_user_id())
  WITH CHECK (user_id = public.current_user_id());

-- Submissions: reviewer can ONLY view & review submissions assigned to them!
DROP POLICY IF EXISTS submissions_reviewer_assigned_select ON public.submissions;
CREATE POLICY submissions_reviewer_assigned_select ON public.submissions
  FOR SELECT TO reviewer
  USING (
    EXISTS (
      SELECT 1 FROM public.submission_reviewers sr
      WHERE sr.submission_id = submissions.id
        AND sr.reviewer_id = public.current_user_id()
    )
  );

DROP POLICY IF EXISTS submissions_reviewer_assigned_update ON public.submissions;
CREATE POLICY submissions_reviewer_assigned_update ON public.submissions
  FOR UPDATE TO reviewer
  USING (
    EXISTS (
      SELECT 1 FROM public.submission_reviewers sr
      WHERE sr.submission_id = submissions.id
        AND sr.reviewer_id = public.current_user_id()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.submission_reviewers sr
      WHERE sr.submission_id = submissions.id
        AND sr.reviewer_id = public.current_user_id()
    )
  );
