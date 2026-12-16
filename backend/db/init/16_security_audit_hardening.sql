-- Security Audit Hardening (2026-12-16):
-- 1. [CRITICAL] Protect team_posts.invite_code from public/non-member reads + restrict join_team_by_code to open teams.
-- 2. [MEDIUM] Add BEFORE UPDATE trigger on team_posts to enforce competitions.max_team_members and solo lock.
-- 3. [MEDIUM] Harden prepare_submission: force submitted_at=now(), require active competition, require matching team.competition_id.
-- 4. [LOW] REVOKE EXECUTE FROM PUBLIC on SECURITY DEFINER RPCs; hide draft competition schedules & private team rosters.

-- ============================================================================
-- 1. Protect public.team_posts.invite_code & tighten SELECT policies
-- ============================================================================
REVOKE SELECT ON public.team_posts FROM web_anon, authenticated;

GRANT SELECT (
  id, leader_id, leader_name, team_name, competition_id, competition_title,
  category, description, needed_roles, max_members, current_members,
  status, is_recruiting, created_at
) ON public.team_posts TO web_anon, authenticated;

CREATE OR REPLACE FUNCTION public.is_team_member(p_team_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_id = p_team_id AND user_id = p_user_id
  );
$$;

REVOKE ALL ON FUNCTION public.is_team_member(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_team_member(uuid, uuid) TO authenticated, admin;

DROP POLICY IF EXISTS team_posts_select_all ON public.team_posts;
DROP POLICY IF EXISTS team_posts_select_public_recruiting ON public.team_posts;
DROP POLICY IF EXISTS team_posts_select_authenticated ON public.team_posts;

CREATE POLICY team_posts_select_public_recruiting
  ON public.team_posts FOR SELECT TO web_anon
  USING (is_recruiting = true AND status = 'open');

CREATE POLICY team_posts_select_authenticated
  ON public.team_posts FOR SELECT TO authenticated
  USING (
    (is_recruiting = true AND status = 'open')
    OR leader_id = public.current_user_id()
    OR public.is_team_member(team_posts.id, public.current_user_id())
  );

-- Dedicated RPC so only the team leader or verified team members can read invite_code
CREATE OR REPLACE FUNCTION public.get_my_team_invite_code(p_team_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := public.current_user_id();
  v_code text;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT tp.invite_code
  INTO v_code
  FROM public.team_posts tp
  WHERE tp.id = p_team_id
    AND (
      tp.leader_id = v_caller
      OR EXISTS (
        SELECT 1 FROM public.team_members tm
        WHERE tm.team_id = tp.id AND tm.user_id = v_caller
      )
    );

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Access denied or team not found' USING ERRCODE = '42501';
  END IF;

  RETURN v_code;
END;
$$;

-- Tighten join_team_by_code: require authenticated role & open team status
CREATE OR REPLACE FUNCTION public.join_team_by_code(p_invite_code text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller uuid := public.current_user_id();
  v_role text := coalesce(current_setting('request.jwt.claims', true)::jsonb ->> 'role', '');
  v_code text := upper(trim(COALESCE(p_invite_code, '')));
  v_team record;
  v_member_name text;
  v_new_count integer;
BEGIN
  IF v_caller IS NULL OR v_role <> 'authenticated' THEN
    RAISE EXCEPTION 'Student authentication required' USING ERRCODE = '42501';
  END IF;

  IF v_code = '' OR char_length(v_code) > 16 THEN
    RAISE EXCEPTION 'Please enter a valid invite code.' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_team
  FROM public.team_posts
  WHERE invite_code = v_code
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite code not found. Please check with your team leader.'
      USING ERRCODE = '22023';
  END IF;

  IF v_team.status <> 'open' THEN
    RAISE EXCEPTION 'This team is currently closed for new members.'
      USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_id = v_team.id AND user_id = v_caller
  ) THEN
    RETURN jsonb_build_object(
      'team_id', v_team.id,
      'team_name', v_team.team_name,
      'competition_id', v_team.competition_id,
      'already_member', true
    );
  END IF;

  IF v_team.competition_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.team_members tm
    JOIN public.team_posts tp ON tp.id = tm.team_id
    WHERE tm.user_id = v_caller
      AND tp.competition_id = v_team.competition_id
  ) THEN
    RAISE EXCEPTION 'You are already in a team for this competition.'
      USING ERRCODE = '23505';
  END IF;

  IF v_team.current_members >= v_team.max_members THEN
    RAISE EXCEPTION 'This team is already full (%/ % members).',
      v_team.current_members, v_team.max_members
      USING ERRCODE = '22023';
  END IF;

  SELECT full_name INTO v_member_name
  FROM public.profiles
  WHERE user_id = v_caller;

  INSERT INTO public.team_members (team_id, user_id, member_name, role)
  VALUES (v_team.id, v_caller, COALESCE(NULLIF(trim(v_member_name), ''), 'Student'), 'member');

  v_new_count := v_team.current_members + 1;

  UPDATE public.team_posts
  SET current_members = v_new_count,
      status = CASE WHEN v_new_count >= max_members THEN 'closed' ELSE status END,
      is_recruiting = CASE WHEN v_new_count >= max_members THEN false ELSE is_recruiting END
  WHERE id = v_team.id;

  INSERT INTO public.notifications (user_id, type, title, message, competition_id)
  VALUES (
    v_team.leader_id,
    'update',
    'New Team Member Joined',
    left(COALESCE(NULLIF(trim(v_member_name), ''), 'A student') || ' joined "' || v_team.team_name || '" via invite code.', 500),
    v_team.competition_id
  );

  RETURN jsonb_build_object(
    'team_id', v_team.id,
    'team_name', v_team.team_name,
    'competition_id', v_team.competition_id,
    'current_members', v_new_count,
    'max_members', v_team.max_members,
    'already_member', false
  );
END;
$$;

-- ============================================================================
-- 2. Enforce max_team_members and solo lock on public.team_posts UPDATE
-- ============================================================================
CREATE OR REPLACE FUNCTION public.guard_team_post_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text := coalesce(current_setting('request.jwt.claims', true)::jsonb ->> 'role', '');
  v_comp_max integer;
BEGIN
  IF v_role = 'authenticated' THEN
    NEW.invite_code := OLD.invite_code;
    NEW.current_members := OLD.current_members;
    NEW.competition_id := OLD.competition_id;
    NEW.leader_id := OLD.leader_id;

    IF OLD.competition_id IS NOT NULL THEN
      SELECT max_team_members INTO v_comp_max
      FROM public.competitions
      WHERE id = OLD.competition_id;

      IF v_comp_max IS NOT NULL THEN
        NEW.max_members := LEAST(GREATEST(NEW.max_members, OLD.current_members), v_comp_max);
        IF v_comp_max <= 1 THEN
          NEW.max_members := 1;
          NEW.status := 'closed';
          NEW.is_recruiting := false;
        END IF;
      END IF;
    ELSE
      NEW.max_members := GREATEST(NEW.max_members, OLD.current_members);
    END IF;

    IF OLD.current_members >= NEW.max_members THEN
      NEW.status := 'closed';
      NEW.is_recruiting := false;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_team_post_update ON public.team_posts;
CREATE TRIGGER trg_guard_team_post_update
  BEFORE UPDATE ON public.team_posts
  FOR EACH ROW EXECUTE FUNCTION public.guard_team_post_update();

-- ============================================================================
-- 3. Harden prepare_submission: submitted_at, competition active, team binding
-- ============================================================================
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
  v_comp_status text;
  v_extra_members text[];
BEGIN
  IF v_caller IS NOT NULL AND v_role = 'authenticated' THEN
    NEW.user_id := v_caller;
    NEW.status := 'pending';
    NEW.score := NULL;
    NEW.feedback := '';
    NEW.revision_count := 0;
    NEW.submitted_at := now();

    SELECT status INTO v_comp_status
    FROM public.competitions
    WHERE id = NEW.competition_id;

    IF NOT FOUND OR v_comp_status <> 'active' THEN
      RAISE EXCEPTION 'Submissions are only accepted for active competitions.'
        USING ERRCODE = '22023';
    END IF;
  END IF;

  IF NEW.team_id IS NOT NULL THEN
    SELECT * INTO v_team FROM public.team_posts WHERE id = NEW.team_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Team not found';
    END IF;
    IF v_team.competition_id IS NOT NULL AND v_team.competition_id <> NEW.competition_id THEN
      RAISE EXCEPTION 'Team does not belong to this competition.'
        USING ERRCODE = '22023';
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

  NEW.team_members := public.validate_submission_team_members(NEW.competition_id, NEW.team_members);
  NEW.proposal_url := public.validate_https_url(NEW.proposal_url, 'Proposal Google Drive link', true);
  NEW.extra_links := public.validate_extra_links(NEW.extra_links);
  NEW.repository_url := public.validate_https_url(NEW.repository_url, 'GitHub repository link', false);
  NEW.figma_url := public.validate_https_url(NEW.figma_url, 'Figma link', false);
  NEW.demo_video_url := public.validate_https_url(NEW.demo_video_url, 'Demo video link', false);

  NEW.proposal_history := jsonb_build_array(
    jsonb_build_object(
      'version', 1,
      'title', COALESCE(NEW.title, ''),
      'url', COALESCE(NEW.proposal_url, ''),
      'submittedDate', to_char(COALESCE(NEW.submitted_at, now()) AT TIME ZONE 'UTC', 'YYYY-MM-DD')
    )
  );

  RETURN NEW;
END;
$$;

-- ============================================================================
-- 4. REVOKE EXECUTE FROM PUBLIC on SECURITY DEFINER RPCs & tighten misc RLS
-- ============================================================================
REVOKE ALL ON FUNCTION public.get_my_team_invite_code(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_team_invite_code(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.join_team_by_code(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.join_team_by_code(text) TO authenticated;

REVOKE ALL ON FUNCTION public.review_team_join_request(uuid, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.review_team_join_request(uuid, text, text) TO authenticated;

REVOKE ALL ON FUNCTION public.validate_submission_team_members(text, text[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_submission_team_members(text, text[]) TO authenticated, admin;

-- Hide draft competition schedules from public/students
DROP POLICY IF EXISTS competition_schedules_public_select ON public.competition_schedules;
CREATE POLICY competition_schedules_public_select
  ON public.competition_schedules FOR SELECT TO web_anon, authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.competitions c
      WHERE c.id = competition_schedules.competition_id
        AND c.status <> 'draft'
    )
  );

-- Restrict team_members SELECT to own teams or open recruiting teams (no RLS recursion)
DROP POLICY IF EXISTS team_members_select_authenticated ON public.team_members;
CREATE POLICY team_members_select_authenticated
  ON public.team_members FOR SELECT TO authenticated
  USING (
    user_id = public.current_user_id()
    OR public.is_team_member(team_members.team_id, public.current_user_id())
    OR EXISTS (
      SELECT 1 FROM public.team_posts tp
      WHERE tp.id = team_members.team_id
        AND tp.is_recruiting = true
        AND tp.status = 'open'
    )
  );
