-- Admin role, extended competition fields, schedules & submissions for Web Admin + Mobile integration.
-- Idempotent & forward-only: safe to run on both fresh and existing databases.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'admin') THEN
    CREATE ROLE admin NOLOGIN;
  END IF;
END $$;

GRANT admin TO authenticator;

-- 1. Role column on auth.users (defaults to 'authenticated'; never settable by public register)
ALTER TABLE auth.users
  ADD COLUMN IF NOT EXISTS role text NOT NULL DEFAULT 'authenticated';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'users_role_check'
  ) THEN
    ALTER TABLE auth.users
      ADD CONSTRAINT users_role_check CHECK (role IN ('authenticated', 'admin'));
  END IF;
END $$;

-- 2. Extend public.competitions with Web Admin fields (non-breaking)
ALTER TABLE public.competitions
  ADD COLUMN IF NOT EXISTS short_title text,
  ADD COLUMN IF NOT EXISTS full_description text,
  ADD COLUMN IF NOT EXISTS registration_start_date timestamptz,
  ADD COLUMN IF NOT EXISTS registration_deadline timestamptz,
  ADD COLUMN IF NOT EXISTS competition_date timestamptz,
  ADD COLUMN IF NOT EXISTS competition_end_date timestamptz,
  ADD COLUMN IF NOT EXISTS level text NOT NULL DEFAULT 'National',
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active',
  ADD COLUMN IF NOT EXISTS featured boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS recommended boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS location text NOT NULL DEFAULT 'Online',
  ADD COLUMN IF NOT EXISTS whatsapp_group text,
  ADD COLUMN IF NOT EXISTS prizes jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS requirements jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS timeline jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS rubric_criteria jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'competitions_level_check'
  ) THEN
    ALTER TABLE public.competitions
      ADD CONSTRAINT competitions_level_check
      CHECK (level IN ('National', 'International', 'University'));
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'competitions_status_check'
  ) THEN
    ALTER TABLE public.competitions
      ADD CONSTRAINT competitions_status_check
      CHECK (status IN ('active', 'draft', 'completed', 'closed'));
  END IF;
END $$;

DROP TRIGGER IF EXISTS trg_competitions_updated_at ON public.competitions;
CREATE TRIGGER trg_competitions_updated_at
  BEFORE UPDATE ON public.competitions
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 3. Submissions table (proposal / karya peserta yang direview admin)
CREATE TABLE IF NOT EXISTS public.submissions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  competition_id text NOT NULL REFERENCES public.competitions(id) ON DELETE CASCADE,
  user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  team_name text NOT NULL CHECK (char_length(team_name) BETWEEN 1 AND 120),
  student_name text NOT NULL CHECK (char_length(student_name) BETWEEN 1 AND 120),
  student_email text NOT NULL DEFAULT '' CHECK (char_length(student_email) <= 254),
  title text NOT NULL CHECK (char_length(title) BETWEEN 1 AND 200),
  proposal_url text,
  stage text NOT NULL DEFAULT 'University' CHECK (stage IN ('University', 'National')),
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'approved', 'rejected', 'revision')),
  score numeric(5,2),
  feedback text NOT NULL DEFAULT '' CHECK (char_length(feedback) <= 2000),
  submitted_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS submissions_competition_idx
  ON public.submissions (competition_id, submitted_at DESC);

DROP TRIGGER IF EXISTS trg_submissions_updated_at ON public.submissions;
CREATE TRIGGER trg_submissions_updated_at
  BEFORE UPDATE ON public.submissions
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 4. Custom competition schedules table (for Web Admin SchedulesPage)
CREATE TABLE IF NOT EXISTS public.competition_schedules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  competition_id text REFERENCES public.competitions(id) ON DELETE CASCADE,
  title text NOT NULL CHECK (char_length(title) BETWEEN 1 AND 160),
  stage text NOT NULL DEFAULT 'General' CHECK (char_length(stage) <= 60),
  event_date timestamptz NOT NULL,
  end_date timestamptz,
  location text NOT NULL DEFAULT 'Online' CHECK (char_length(location) <= 160),
  notes text NOT NULL DEFAULT '' CHECK (char_length(notes) <= 1000),
  status text NOT NULL DEFAULT 'upcoming'
    CHECK (status IN ('upcoming', 'ongoing', 'completed', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS competition_schedules_date_idx
  ON public.competition_schedules (event_date ASC);

DROP TRIGGER IF EXISTS trg_competition_schedules_updated_at ON public.competition_schedules;
CREATE TRIGGER trg_competition_schedules_updated_at
  BEFORE UPDATE ON public.competition_schedules
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 5. Grants & RLS for admin, authenticated, web_anon
GRANT USAGE ON SCHEMA public TO admin;
GRANT EXECUTE ON FUNCTION public.current_user_id() TO admin;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.competitions TO admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.competition_schedules TO admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.submissions TO admin;
GRANT SELECT, UPDATE ON public.profiles TO admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.participations TO admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.notifications TO admin;
GRANT SELECT, UPDATE, DELETE ON public.team_posts TO admin;
GRANT SELECT, UPDATE, DELETE ON public.team_join_requests TO admin;

GRANT SELECT ON public.competition_schedules TO web_anon, authenticated;
GRANT SELECT, INSERT ON public.submissions TO authenticated;

-- RLS on competitions: public/students see non-draft; admin manages all
ALTER TABLE public.competitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.competitions FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS competitions_public_select ON public.competitions;
CREATE POLICY competitions_public_select ON public.competitions
  FOR SELECT TO web_anon, authenticated
  USING (status <> 'draft');

DROP POLICY IF EXISTS competitions_admin_all ON public.competitions;
CREATE POLICY competitions_admin_all ON public.competitions
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

-- RLS on competition_schedules
ALTER TABLE public.competition_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.competition_schedules FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS competition_schedules_public_select ON public.competition_schedules;
CREATE POLICY competition_schedules_public_select ON public.competition_schedules
  FOR SELECT TO web_anon, authenticated
  USING (true);

DROP POLICY IF EXISTS competition_schedules_admin_all ON public.competition_schedules;
CREATE POLICY competition_schedules_admin_all ON public.competition_schedules
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

-- RLS on submissions
ALTER TABLE public.submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.submissions FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS submissions_student_select_own ON public.submissions;
CREATE POLICY submissions_student_select_own ON public.submissions
  FOR SELECT TO authenticated
  USING (user_id = public.current_user_id());

DROP POLICY IF EXISTS submissions_student_insert_own ON public.submissions;
CREATE POLICY submissions_student_insert_own ON public.submissions
  FOR INSERT TO authenticated
  WITH CHECK (user_id = public.current_user_id());

DROP POLICY IF EXISTS submissions_admin_all ON public.submissions;
CREATE POLICY submissions_admin_all ON public.submissions
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

-- Admin full access policies on existing tables
DROP POLICY IF EXISTS profiles_admin_all ON public.profiles;
CREATE POLICY profiles_admin_all ON public.profiles
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS participations_admin_all ON public.participations;
CREATE POLICY participations_admin_all ON public.participations
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS notifications_admin_all ON public.notifications;
CREATE POLICY notifications_admin_all ON public.notifications
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS team_posts_admin_all ON public.team_posts;
CREATE POLICY team_posts_admin_all ON public.team_posts
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

DROP POLICY IF EXISTS team_join_requests_admin_all ON public.team_join_requests;
CREATE POLICY team_join_requests_admin_all ON public.team_join_requests
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

-- Backfill richer metadata on the 4 seed competitions so Web Admin & Mobile look complete immediately
UPDATE public.competitions
SET
  short_title = COALESCE(short_title, title),
  full_description = COALESCE(full_description, description),
  registration_deadline = COALESCE(registration_deadline, deadline),
  competition_date = COALESCE(competition_date, deadline + interval '10 days'),
  featured = true,
  recommended = true
WHERE short_title IS NULL;
