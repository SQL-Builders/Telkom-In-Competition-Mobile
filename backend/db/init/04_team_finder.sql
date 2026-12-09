-- Team Finder tables, RLS, notification triggers, and atomic review RPC

ALTER TABLE public.notifications
  ADD COLUMN IF NOT EXISTS reference_id text;

CREATE TABLE IF NOT EXISTS public.team_posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  leader_id uuid NOT NULL DEFAULT public.current_user_id()
    REFERENCES auth.users(id) ON DELETE CASCADE,
  leader_name text NOT NULL DEFAULT '' CHECK (char_length(leader_name) <= 100),
  team_name text NOT NULL CHECK (char_length(team_name) BETWEEN 1 AND 60),
  competition_title text NOT NULL CHECK (char_length(competition_title) BETWEEN 1 AND 160),
  category text NOT NULL CHECK (char_length(category) BETWEEN 1 AND 60),
  description text NOT NULL CHECK (char_length(description) BETWEEN 1 AND 400),
  needed_roles text[] NOT NULL DEFAULT '{}'
    CHECK (cardinality(needed_roles) BETWEEN 1 AND 8),
  current_members integer NOT NULL DEFAULT 1 CHECK (current_members >= 1),
  max_members integer NOT NULL DEFAULT 4
    CHECK (max_members BETWEEN 2 AND 10 AND current_members <= max_members),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS team_posts_created_idx
  ON public.team_posts (created_at DESC);

CREATE TABLE IF NOT EXISTS public.team_join_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL REFERENCES public.team_posts(id) ON DELETE CASCADE,
  applicant_id uuid NOT NULL DEFAULT public.current_user_id()
    REFERENCES auth.users(id) ON DELETE CASCADE,
  applicant_name text NOT NULL DEFAULT '' CHECK (char_length(applicant_name) <= 100),
  applicant_major text NOT NULL DEFAULT '' CHECK (char_length(applicant_major) <= 120),
  applicant_skills text[] NOT NULL DEFAULT '{}',
  applied_role text NOT NULL CHECK (char_length(applied_role) BETWEEN 1 AND 60),
  message text NOT NULL CHECK (char_length(message) BETWEEN 1 AND 300),
  portfolio_links text[] NOT NULL DEFAULT '{}'
    CHECK (cardinality(portfolio_links) <= 3),
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'accepted', 'rejected', 'cancelled')),
  reviewer_note text NOT NULL DEFAULT '' CHECK (char_length(reviewer_note) <= 200),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (team_id, applicant_id)
);

CREATE INDEX IF NOT EXISTS team_join_requests_team_idx
  ON public.team_join_requests (team_id, created_at DESC);

CREATE INDEX IF NOT EXISTS team_join_requests_applicant_idx
  ON public.team_join_requests (applicant_id, created_at DESC);

DROP TRIGGER IF EXISTS trg_team_join_requests_updated_at ON public.team_join_requests;
CREATE TRIGGER trg_team_join_requests_updated_at
  BEFORE UPDATE ON public.team_join_requests
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Populate leader_name authoritatively from public.profiles on team creation
CREATE OR REPLACE FUNCTION public.populate_team_post_leader()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_name text;
BEGIN
  SELECT full_name INTO v_name
  FROM public.profiles
  WHERE user_id = NEW.leader_id;

  NEW.leader_name := coalesce(nullif(trim(v_name), ''), 'Student');
  NEW.current_members := 1;
  NEW.status := 'open';
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_populate_team_post_leader ON public.team_posts;
CREATE TRIGGER trg_populate_team_post_leader
  BEFORE INSERT ON public.team_posts
  FOR EACH ROW EXECUTE FUNCTION public.populate_team_post_leader();

-- Validate join request & attach applicant profile snapshot (without exposing email)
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
BEGIN
  SELECT id, leader_id, status, current_members, max_members
  INTO v_team
  FROM public.team_posts
  WHERE id = NEW.team_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Team not found';
  END IF;

  IF v_team.leader_id = NEW.applicant_id THEN
    RAISE EXCEPTION 'You cannot apply to your own team';
  END IF;

  IF v_team.status <> 'open' OR v_team.current_members >= v_team.max_members THEN
    RAISE EXCEPTION 'This team is no longer accepting requests';
  END IF;

  IF NEW.portfolio_links IS NOT NULL THEN
    FOREACH v_link IN ARRAY NEW.portfolio_links LOOP
      IF char_length(v_link) > 300 OR v_link !~ '^https://[^[:space:]]+$' THEN
        RAISE EXCEPTION 'Portfolio links must be valid https:// URLs';
      END IF;
    END LOOP;
  END IF;

  SELECT full_name, major, skills
  INTO v_profile
  FROM public.profiles
  WHERE user_id = NEW.applicant_id;

  NEW.applicant_name := coalesce(nullif(trim(v_profile.full_name), ''), 'Student');
  NEW.applicant_major := coalesce(v_profile.major, '');
  NEW.applicant_skills := coalesce(v_profile.skills, '{}');
  NEW.status := 'pending';
  NEW.reviewer_note := '';
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_join_request ON public.team_join_requests;
CREATE TRIGGER trg_validate_join_request
  BEFORE INSERT ON public.team_join_requests
  FOR EACH ROW EXECUTE FUNCTION public.validate_and_enrich_join_request();

-- Notify team leader automatically when a new join request is submitted
CREATE OR REPLACE FUNCTION public.notify_leader_on_join_request()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_team record;
BEGIN
  SELECT leader_id, team_name
  INTO v_team
  FROM public.team_posts
  WHERE id = NEW.team_id;

  IF FOUND THEN
    INSERT INTO public.notifications (user_id, type, title, message, reference_id)
    VALUES (
      v_team.leader_id,
      'team',
      'New team join request',
      NEW.applicant_name || ' wants to join ' || v_team.team_name || ' as ' || NEW.applied_role || '.',
      'team:incoming:' || NEW.id::text
    );
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_leader_on_join_request ON public.team_join_requests;
CREATE TRIGGER trg_notify_leader_on_join_request
  AFTER INSERT ON public.team_join_requests
  FOR EACH ROW EXECUTE FUNCTION public.notify_leader_on_join_request();

-- Atomic RPC for team leader to accept or reject a pending join request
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
    v_next_members := v_team.current_members + 1;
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

  INSERT INTO public.notifications (user_id, type, title, message, reference_id)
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
    'team:mine:' || v_req.id::text
  );

  RETURN jsonb_build_object(
    'id', v_req.id,
    'status', p_decision,
    'current_members', v_next_members,
    'max_members', v_team.max_members
  );
END;
$$;

-- Grants & RLS
REVOKE ALL ON public.team_posts FROM PUBLIC, web_anon, authenticated;
REVOKE ALL ON public.team_join_requests FROM PUBLIC, web_anon, authenticated;

GRANT SELECT ON public.team_posts TO web_anon, authenticated;
GRANT INSERT (team_name, competition_title, category, description, needed_roles, max_members),
      UPDATE (team_name, competition_title, category, description, needed_roles, max_members, status),
      DELETE
  ON public.team_posts TO authenticated;

GRANT SELECT ON public.team_join_requests TO authenticated;
GRANT INSERT (team_id, applied_role, message, portfolio_links),
      UPDATE (status)
  ON public.team_join_requests TO authenticated;

GRANT EXECUTE ON FUNCTION public.review_team_join_request(uuid, text, text) TO authenticated;

ALTER TABLE public.team_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_posts FORCE ROW LEVEL SECURITY;

ALTER TABLE public.team_join_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_join_requests FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS team_posts_select_all ON public.team_posts;
CREATE POLICY team_posts_select_all ON public.team_posts
  FOR SELECT TO web_anon, authenticated
  USING (true);

DROP POLICY IF EXISTS team_posts_insert_own ON public.team_posts;
CREATE POLICY team_posts_insert_own ON public.team_posts
  FOR INSERT TO authenticated
  WITH CHECK (leader_id = public.current_user_id());

DROP POLICY IF EXISTS team_posts_update_own ON public.team_posts;
CREATE POLICY team_posts_update_own ON public.team_posts
  FOR UPDATE TO authenticated
  USING (leader_id = public.current_user_id())
  WITH CHECK (leader_id = public.current_user_id());

DROP POLICY IF EXISTS team_posts_delete_own ON public.team_posts;
CREATE POLICY team_posts_delete_own ON public.team_posts
  FOR DELETE TO authenticated
  USING (leader_id = public.current_user_id());

-- Join requests: visible only to the applicant or the target team's leader
DROP POLICY IF EXISTS team_join_requests_select_participants ON public.team_join_requests;
CREATE POLICY team_join_requests_select_participants ON public.team_join_requests
  FOR SELECT TO authenticated
  USING (
    applicant_id = public.current_user_id()
    OR EXISTS (
      SELECT 1 FROM public.team_posts t
      WHERE t.id = team_join_requests.team_id
        AND t.leader_id = public.current_user_id()
    )
  );

DROP POLICY IF EXISTS team_join_requests_insert_own ON public.team_join_requests;
CREATE POLICY team_join_requests_insert_own ON public.team_join_requests
  FOR INSERT TO authenticated
  WITH CHECK (applicant_id = public.current_user_id());

-- Applicant may only cancel their own pending request (accept/reject must go through RPC)
DROP POLICY IF EXISTS team_join_requests_cancel_own ON public.team_join_requests;
CREATE POLICY team_join_requests_cancel_own ON public.team_join_requests
  FOR UPDATE TO authenticated
  USING (applicant_id = public.current_user_id() AND status = 'pending')
  WITH CHECK (applicant_id = public.current_user_id() AND status = 'cancelled');
