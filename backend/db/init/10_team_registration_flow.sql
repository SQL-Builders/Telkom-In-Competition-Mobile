-- End-to-end 2-stage Competition Registration:
-- Stage 1: Create Team (with invite_code) or Join by Code / Open Recruitment (Team Finder with WA + Portfolio + Profile view)
-- Stage 2: Team Leader submits Proposal linked to team_id; all team members see submission status.

-- 1. Extend public.team_posts
ALTER TABLE public.team_posts
  ADD COLUMN IF NOT EXISTS competition_id text REFERENCES public.competitions(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS invite_code text,
  ADD COLUMN IF NOT EXISTS is_recruiting boolean NOT NULL DEFAULT true;

-- Relax max_members check to allow 1..20 (supports individual competitions too)
ALTER TABLE public.team_posts DROP CONSTRAINT IF EXISTS team_posts_max_members_check;
ALTER TABLE public.team_posts
  ADD CONSTRAINT team_posts_max_members_check
  CHECK (max_members BETWEEN 1 AND 20 AND current_members <= max_members);

-- Backfill invite_code on existing rows
UPDATE public.team_posts
SET invite_code = upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6))
WHERE invite_code IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS team_posts_invite_code_uidx
  ON public.team_posts (invite_code);

CREATE INDEX IF NOT EXISTS team_posts_competition_idx
  ON public.team_posts (competition_id);

-- 2. Official team_members table
CREATE TABLE IF NOT EXISTS public.team_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL REFERENCES public.team_posts(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  member_name text NOT NULL DEFAULT '' CHECK (char_length(member_name) <= 100),
  role text NOT NULL DEFAULT 'member' CHECK (role IN ('leader', 'member')),
  joined_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (team_id, user_id)
);

CREATE INDEX IF NOT EXISTS team_members_team_idx
  ON public.team_members (team_id, joined_at ASC);

CREATE INDEX IF NOT EXISTS team_members_user_idx
  ON public.team_members (user_id);

-- Backfill existing team_posts leaders into team_members
INSERT INTO public.team_members (team_id, user_id, member_name, role)
SELECT id, leader_id, COALESCE(NULLIF(trim(leader_name), ''), 'Student'), 'leader'
FROM public.team_posts
ON CONFLICT (team_id, user_id) DO NOTHING;

-- 3. Extend public.team_join_requests with WhatsApp + full applicant profile snapshot
ALTER TABLE public.team_join_requests
  ADD COLUMN IF NOT EXISTS whatsapp_number text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS applicant_university text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS applicant_bio text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS applicant_interests text[] NOT NULL DEFAULT '{}';

-- 4. Link public.submissions to team_posts
ALTER TABLE public.submissions
  ADD COLUMN IF NOT EXISTS team_id uuid REFERENCES public.team_posts(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS submissions_team_idx
  ON public.submissions (team_id);

-- 5. Update team_posts BEFORE INSERT trigger
CREATE OR REPLACE FUNCTION public.populate_team_post_leader()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_name text;
  v_comp record;
BEGIN
  SELECT full_name INTO v_name
  FROM public.profiles
  WHERE user_id = NEW.leader_id;

  NEW.leader_name := coalesce(nullif(trim(v_name), ''), 'Student');
  NEW.current_members := 1;

  IF NEW.invite_code IS NULL OR trim(NEW.invite_code) = '' THEN
    NEW.invite_code := upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6));
  ELSE
    NEW.invite_code := upper(trim(NEW.invite_code));
  END IF;

  IF NEW.competition_id IS NOT NULL THEN
    IF EXISTS (
      SELECT 1
      FROM public.team_members tm
      JOIN public.team_posts tp ON tp.id = tm.team_id
      WHERE tm.user_id = NEW.leader_id
        AND tp.competition_id = NEW.competition_id
    ) THEN
      RAISE EXCEPTION 'You are already in a team for this competition.'
        USING ERRCODE = '23505';
    END IF;

    SELECT title, category, max_team_members INTO v_comp
    FROM public.competitions
    WHERE id = NEW.competition_id;

    IF FOUND THEN
      IF trim(COALESCE(NEW.competition_title, '')) = '' THEN
        NEW.competition_title := v_comp.title;
      END IF;
      IF trim(COALESCE(NEW.category, '')) = '' THEN
        NEW.category := v_comp.category;
      END IF;
      NEW.max_members := LEAST(GREATEST(COALESCE(NEW.max_members, v_comp.max_team_members), 1), v_comp.max_team_members);
    END IF;
  END IF;

  IF NEW.max_members <= 1 THEN
    NEW.status := 'closed';
    NEW.is_recruiting := false;
  ELSE
    NEW.status := 'open';
  END IF;

  RETURN NEW;
END;
$$;

-- Automatically add leader to team_members after team_posts INSERT
CREATE OR REPLACE FUNCTION public.add_leader_to_team_members()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.team_members (team_id, user_id, member_name, role)
  VALUES (NEW.id, NEW.leader_id, NEW.leader_name, 'leader')
  ON CONFLICT (team_id, user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_add_leader_to_team_members ON public.team_posts;
CREATE TRIGGER trg_add_leader_to_team_members
  AFTER INSERT ON public.team_posts
  FOR EACH ROW EXECUTE FUNCTION public.add_leader_to_team_members();

-- 6. Update join request validation trigger (WhatsApp + full profile snapshot + duplicate team check)
CREATE OR REPLACE FUNCTION public.validate_and_enrich_join_request()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_team record;
  v_profile record;
  v_link text;
  v_wa text;
BEGIN
  SELECT id, leader_id, competition_id, status, is_recruiting, current_members, max_members
  INTO v_team
  FROM public.team_posts
  WHERE id = NEW.team_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Team not found';
  END IF;

  IF v_team.leader_id = NEW.applicant_id THEN
    RAISE EXCEPTION 'You cannot apply to your own team';
  END IF;

  IF v_team.status <> 'open' OR NOT v_team.is_recruiting OR v_team.current_members >= v_team.max_members THEN
    RAISE EXCEPTION 'This team is no longer accepting requests';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_id = NEW.team_id AND user_id = NEW.applicant_id
  ) THEN
    RAISE EXCEPTION 'You are already a member of this team';
  END IF;

  IF v_team.competition_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.team_members tm
    JOIN public.team_posts tp ON tp.id = tm.team_id
    WHERE tm.user_id = NEW.applicant_id
      AND tp.competition_id = v_team.competition_id
  ) THEN
    RAISE EXCEPTION 'You are already in a team for this competition';
  END IF;

  v_wa := regexp_replace(trim(COALESCE(NEW.whatsapp_number, '')), '[\s\-]+', '', 'g');
  IF v_wa <> '' AND v_wa !~ '^\+?[0-9]{8,16}$' THEN
    RAISE EXCEPTION 'Enter a valid WhatsApp number (8-16 digits)';
  END IF;
  NEW.whatsapp_number := v_wa;

  IF NEW.portfolio_links IS NOT NULL THEN
    FOREACH v_link IN ARRAY NEW.portfolio_links LOOP
      IF char_length(v_link) > 300 OR v_link !~ '^https://[^[:space:]]+$' THEN
        RAISE EXCEPTION 'Portfolio links must be valid https:// URLs';
      END IF;
    END LOOP;
  END IF;

  SELECT full_name, university, major, bio, interests, skills
  INTO v_profile
  FROM public.profiles
  WHERE user_id = NEW.applicant_id;

  NEW.applicant_name := coalesce(nullif(trim(v_profile.full_name), ''), 'Student');
  NEW.applicant_university := coalesce(v_profile.university, 'Telkom University');
  NEW.applicant_major := coalesce(v_profile.major, '');
  NEW.applicant_bio := coalesce(v_profile.bio, '');
  NEW.applicant_interests := coalesce(v_profile.interests, '{}');
  NEW.applicant_skills := coalesce(v_profile.skills, '{}');
  NEW.status := 'pending';
  NEW.reviewer_note := '';
  RETURN NEW;
END;
$$;

-- 7. Update review_team_join_request RPC to insert accepted applicant into public.team_members
CREATE OR REPLACE FUNCTION public.review_team_join_request(
  p_request_id uuid,
  p_decision text,
  p_note text DEFAULT ''
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := public.current_user_id();
  v_req record;
  v_team record;
  v_clean_note text := left(coalesce(trim(p_note), ''), 200);
  v_next_members integer;
  v_next_status text;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF p_decision NOT IN ('accepted', 'rejected') THEN
    RAISE EXCEPTION 'Decision must be accepted or rejected';
  END IF;

  SELECT * INTO v_req
  FROM public.team_join_requests
  WHERE id = p_request_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Join request not found';
  END IF;

  SELECT * INTO v_team
  FROM public.team_posts
  WHERE id = v_req.team_id
  FOR UPDATE;

  IF v_team.leader_id <> v_caller THEN
    RAISE EXCEPTION 'Only the team leader can review this request';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Join request has already been processed';
  END IF;

  v_next_members := v_team.current_members;
  v_next_status := v_team.status;

  IF p_decision = 'accepted' THEN
    IF v_team.current_members >= v_team.max_members THEN
      RAISE EXCEPTION 'Team is already full';
    END IF;
    IF v_team.competition_id IS NOT NULL AND EXISTS (
      SELECT 1
      FROM public.team_members tm
      JOIN public.team_posts tp ON tp.id = tm.team_id
      WHERE tm.user_id = v_req.applicant_id
        AND tp.competition_id = v_team.competition_id
    ) THEN
      RAISE EXCEPTION 'Applicant is already in another team for this competition';
    END IF;

    INSERT INTO public.team_members (team_id, user_id, member_name, role)
    VALUES (v_team.id, v_req.applicant_id, v_req.applicant_name, 'member')
    ON CONFLICT (team_id, user_id) DO NOTHING;

    SELECT count(*)::integer INTO v_next_members
    FROM public.team_members
    WHERE team_id = v_team.id;

    IF v_next_members >= v_team.max_members THEN
      v_next_status := 'closed';
    END IF;

    UPDATE public.team_posts
    SET current_members = v_next_members, status = v_next_status
    WHERE id = v_team.id;
  END IF;

  UPDATE public.team_join_requests
  SET status = p_decision, reviewer_note = v_clean_note
  WHERE id = v_req.id;

  INSERT INTO public.notifications (user_id, type, title, message, reference_id, competition_id)
  VALUES (
    v_req.applicant_id,
    'team',
    CASE WHEN p_decision = 'accepted'
      THEN 'Team request accepted!'
      ELSE 'Team request declined'
    END,
    CASE WHEN p_decision = 'accepted'
      THEN 'You have been accepted into ' || v_team.team_name || ' (' || v_req.applied_role || ').'
      ELSE 'Your request to join ' || v_team.team_name || ' was not accepted.'
    END || CASE WHEN v_clean_note <> '' THEN ' Note: ' || v_clean_note ELSE '' END,
    'team:mine:' || v_req.id::text,
    v_team.competition_id
  );

  RETURN jsonb_build_object(
    'id', v_req.id,
    'status', p_decision,
    'current_members', v_next_members,
    'max_members', v_team.max_members
  );
END;
$$;

-- 8. Atomic RPC: Join a team directly via Invite Code
CREATE OR REPLACE FUNCTION public.join_team_by_code(p_invite_code text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := public.current_user_id();
  v_code text := upper(trim(COALESCE(p_invite_code, '')));
  v_team record;
  v_name text;
  v_next_members integer;
  v_next_status text;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF v_code = '' THEN
    RAISE EXCEPTION 'Invite code is required';
  END IF;

  SELECT * INTO v_team
  FROM public.team_posts
  WHERE invite_code = v_code
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invalid invite code. Team not found.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_id = v_team.id AND user_id = v_caller
  ) THEN
    RAISE EXCEPTION 'You are already a member of this team.';
  END IF;

  IF v_team.competition_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.team_members tm
    JOIN public.team_posts tp ON tp.id = tm.team_id
    WHERE tm.user_id = v_caller
      AND tp.competition_id = v_team.competition_id
  ) THEN
    RAISE EXCEPTION 'You are already in a team for this competition.';
  END IF;

  IF v_team.current_members >= v_team.max_members THEN
    RAISE EXCEPTION 'This team is already full (max % members).', v_team.max_members;
  END IF;

  SELECT full_name INTO v_name FROM public.profiles WHERE user_id = v_caller;
  v_name := coalesce(nullif(trim(v_name), ''), 'Student');

  INSERT INTO public.team_members (team_id, user_id, member_name, role)
  VALUES (v_team.id, v_caller, v_name, 'member');

  SELECT count(*)::integer INTO v_next_members
  FROM public.team_members
  WHERE team_id = v_team.id;

  v_next_status := CASE WHEN v_next_members >= v_team.max_members THEN 'closed' ELSE v_team.status END;

  UPDATE public.team_posts
  SET current_members = v_next_members, status = v_next_status
  WHERE id = v_team.id;

  INSERT INTO public.notifications (user_id, type, title, message, competition_id)
  VALUES (
    v_team.leader_id,
    'team',
    'New member joined via code',
    v_name || ' joined ' || v_team.team_name || ' using your invite code.',
    v_team.competition_id
  );

  RETURN jsonb_build_object(
    'team_id', v_team.id,
    'team_name', v_team.team_name,
    'competition_id', v_team.competition_id,
    'current_members', v_next_members,
    'max_members', v_team.max_members
  );
END;
$$;

-- 9. Update submissions triggers so team-linked submissions enforce leader-only & auto-sync team_members
CREATE OR REPLACE FUNCTION public.prepare_submission()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := public.current_user_id();
  v_role text := coalesce(current_setting('request.jwt.claims', true)::jsonb ->> 'role', '');
  v_name text;
  v_email text;
  v_team record;
  v_extra_members text[];
BEGIN
  IF v_caller IS NOT NULL AND v_role = 'authenticated' THEN
    NEW.user_id := v_caller;
    NEW.status := 'pending';
    NEW.score := NULL;
    NEW.feedback := '';
    NEW.revision_count := 0;
  END IF;

  IF NEW.team_id IS NOT NULL THEN
    SELECT * INTO v_team FROM public.team_posts WHERE id = NEW.team_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Team not found';
    END IF;
    IF v_role = 'authenticated' AND v_team.leader_id <> v_caller THEN
      RAISE EXCEPTION 'Only the team leader can submit the proposal.'
        USING ERRCODE = '42501';
    END IF;
    NEW.team_name := v_team.team_name;
    SELECT COALESCE(array_agg(member_name ORDER BY joined_at ASC), '{}')
    INTO v_extra_members
    FROM public.team_members
    WHERE team_id = NEW.team_id AND role <> 'leader';
    NEW.team_members := v_extra_members;
  END IF;

  IF NEW.user_id IS NOT NULL THEN
    SELECT full_name, email INTO v_name, v_email
    FROM public.profiles
    WHERE user_id = NEW.user_id;

    IF v_name IS NOT NULL AND char_length(trim(v_name)) > 0 THEN
      NEW.student_name := v_name;
    END IF;
    IF v_email IS NOT NULL THEN
      NEW.student_email := v_email;
    END IF;
  END IF;

  NEW.team_members := public.validate_submission_team_members(
    NEW.competition_id,
    NEW.team_members
  );

  IF NEW.proposal_url IS NOT NULL AND trim(NEW.proposal_url) <> '' THEN
    NEW.proposal_url := trim(NEW.proposal_url);
    IF NEW.proposal_url !~ '^https://[^[:space:]]+$' THEN
      RAISE EXCEPTION 'Proposal link must start with https://'
        USING ERRCODE = '22023';
    END IF;
  ELSE
    NEW.proposal_url := NULL;
  END IF;

  NEW.proposal_history := jsonb_build_array(
    jsonb_build_object(
      'version', 1,
      'title', NEW.title,
      'url', COALESCE(NEW.proposal_url, ''),
      'submittedDate', to_char(COALESCE(NEW.submitted_at, now()) AT TIME ZONE 'UTC', 'YYYY-MM-DD')
    )
  );

  RETURN NEW;
END;
$$;

-- 10. Grants & RLS updates
GRANT INSERT (competition_id, team_name, competition_title, category, description, needed_roles, max_members, is_recruiting),
      UPDATE (team_name, competition_title, category, description, needed_roles, max_members, status, is_recruiting)
  ON public.team_posts TO authenticated;

GRANT INSERT (team_id, applied_role, message, whatsapp_number, portfolio_links)
  ON public.team_join_requests TO authenticated;

GRANT SELECT ON public.team_members TO authenticated, admin;
GRANT EXECUTE ON FUNCTION public.join_team_by_code(text) TO authenticated;

ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_members FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS team_members_select_authenticated ON public.team_members;
CREATE POLICY team_members_select_authenticated ON public.team_members
  FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS team_members_admin_all ON public.team_members;
CREATE POLICY team_members_admin_all ON public.team_members
  FOR ALL TO admin
  USING (true)
  WITH CHECK (true);

-- Allow all team members to view their team's submission
DROP POLICY IF EXISTS submissions_student_select_own ON public.submissions;
CREATE POLICY submissions_student_select_own ON public.submissions
  FOR SELECT TO authenticated
  USING (
    user_id = public.current_user_id()
    OR (
      team_id IS NOT NULL
      AND EXISTS (
        SELECT 1 FROM public.team_members tm
        WHERE tm.team_id = submissions.team_id
          AND tm.user_id = public.current_user_id()
      )
    )
  );
