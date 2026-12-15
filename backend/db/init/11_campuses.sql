-- Dynamic Campus Branches (managed by Web Admin, selected by Mobile students on proposal submission).

CREATE TABLE IF NOT EXISTS public.campuses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE CHECK (char_length(trim(name)) BETWEEN 2 AND 100),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.campuses (name)
VALUES
  ('Kampus Bandung'),
  ('Kampus Purwokerto'),
  ('Kampus Jakarta'),
  ('Kampus Surabaya')
ON CONFLICT (name) DO NOTHING;

-- Allow submissions.stage to store any campus branch name (replacing fixed University/National check)
ALTER TABLE public.submissions DROP CONSTRAINT IF EXISTS submissions_stage_check;
ALTER TABLE public.submissions
  ALTER COLUMN stage SET DEFAULT 'Kampus Bandung';
ALTER TABLE public.submissions
  ADD CONSTRAINT submissions_stage_check CHECK (char_length(trim(stage)) BETWEEN 1 AND 100);

-- Grants & RLS for public.campuses
GRANT SELECT ON public.campuses TO web_anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.campuses TO admin;

ALTER TABLE public.campuses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.campuses FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS campuses_public_select ON public.campuses;
CREATE POLICY campuses_public_select ON public.campuses
  FOR SELECT TO web_anon, authenticated
  USING (is_active = true);

DROP POLICY IF EXISTS campuses_admin_all ON public.campuses;
CREATE POLICY campuses_admin_all ON public.campuses
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);
