-- Separate mandatory proposal link (Google Drive/PDF) from optional external artifact links
-- (GitHub repository, Figma prototype, Demo video) on public.submissions.

ALTER TABLE public.submissions
  ADD COLUMN IF NOT EXISTS repository_url text,
  ADD COLUMN IF NOT EXISTS figma_url text,
  ADD COLUMN IF NOT EXISTS demo_video_url text;

GRANT UPDATE (team_name, team_members, title, proposal_url, repository_url, figma_url, demo_video_url, stage)
  ON public.submissions TO authenticated;

CREATE OR REPLACE FUNCTION public.validate_https_url(p_url text, p_label text, p_required boolean DEFAULT false)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
  v_clean text := trim(COALESCE(p_url, ''));
BEGIN
  IF v_clean = '' THEN
    IF p_required THEN
      RAISE EXCEPTION '% is required.', p_label USING ERRCODE = '22023';
    END IF;
    RETURN NULL;
  END IF;

  IF char_length(v_clean) > 500 OR v_clean !~ '^https://[^[:space:]]+$' THEN
    RAISE EXCEPTION '% must start with https:// (no spaces).', p_label
      USING ERRCODE = '22023';
  END IF;

  RETURN v_clean;
END;
$$;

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

  NEW.proposal_url := public.validate_https_url(NEW.proposal_url, 'Proposal Drive link', true);
  NEW.repository_url := public.validate_https_url(NEW.repository_url, 'GitHub link', false);
  NEW.figma_url := public.validate_https_url(NEW.figma_url, 'Figma link', false);
  NEW.demo_video_url := public.validate_https_url(NEW.demo_video_url, 'Demo video link', false);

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

CREATE OR REPLACE FUNCTION public.prepare_submission_revision()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text := coalesce(current_setting('request.jwt.claims', true)::jsonb ->> 'role', '');
  v_next_rev integer;
  v_history jsonb;
BEGIN
  IF v_role = 'authenticated' THEN
    IF OLD.status <> 'revision' THEN
      RAISE EXCEPTION 'Only submissions marked for revision can be edited.'
        USING ERRCODE = '42501';
    END IF;

    NEW.team_members := public.validate_submission_team_members(
      OLD.competition_id,
      NEW.team_members
    );

    NEW.proposal_url := public.validate_https_url(NEW.proposal_url, 'Proposal Drive link', true);
    NEW.repository_url := public.validate_https_url(NEW.repository_url, 'GitHub link', false);
    NEW.figma_url := public.validate_https_url(NEW.figma_url, 'Figma link', false);
    NEW.demo_video_url := public.validate_https_url(NEW.demo_video_url, 'Demo video link', false);

    v_next_rev := COALESCE(OLD.revision_count, 0) + 1;
    v_history := COALESCE(OLD.proposal_history, '[]'::jsonb);
    IF jsonb_array_length(v_history) = 0 THEN
      v_history := jsonb_build_array(
        jsonb_build_object(
          'version', 1,
          'title', OLD.title,
          'url', COALESCE(OLD.proposal_url, ''),
          'submittedDate', to_char(OLD.submitted_at AT TIME ZONE 'UTC', 'YYYY-MM-DD')
        )
      );
    END IF;

    NEW.revision_count := v_next_rev;
    NEW.proposal_history := v_history || jsonb_build_array(
      jsonb_build_object(
        'version', v_next_rev + 1,
        'title', NEW.title,
        'url', COALESCE(NEW.proposal_url, ''),
        'submittedDate', to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD')
      )
    );
    NEW.status := 'pending';
    NEW.submitted_at := now();
  END IF;

  RETURN NEW;
END;
$$;
