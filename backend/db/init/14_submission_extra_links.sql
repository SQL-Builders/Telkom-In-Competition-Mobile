-- Flexible optional extra_links array (up to 3 https:// URLs) on public.submissions.

ALTER TABLE public.submissions
  ADD COLUMN IF NOT EXISTS extra_links text[] NOT NULL DEFAULT '{}';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'submissions_extra_links_check'
  ) THEN
    ALTER TABLE public.submissions
      ADD CONSTRAINT submissions_extra_links_check
      CHECK (cardinality(extra_links) <= 3);
  END IF;
END $$;

GRANT UPDATE (team_name, team_members, title, proposal_url, extra_links, repository_url, figma_url, demo_video_url, stage)
  ON public.submissions TO authenticated;

CREATE OR REPLACE FUNCTION public.validate_extra_links(p_links text[])
RETURNS text[]
LANGUAGE plpgsql
AS $$
DECLARE
  v_cleaned text[] := '{}';
  v_item text;
BEGIN
  IF p_links IS NULL THEN
    RETURN v_cleaned;
  END IF;

  FOREACH v_item IN ARRAY p_links LOOP
    v_item := trim(COALESCE(v_item, ''));
    IF v_item <> '' THEN
      IF char_length(v_item) > 500 OR v_item !~ '^https://[^[:space:]]+$' THEN
        RAISE EXCEPTION 'Additional links must start with https:// (no spaces).'
          USING ERRCODE = '22023';
      END IF;
      v_cleaned := array_append(v_cleaned, v_item);
    END IF;
  END LOOP;

  IF COALESCE(array_length(v_cleaned, 1), 0) > 3 THEN
    RAISE EXCEPTION 'Maximum 3 additional links allowed.'
      USING ERRCODE = '22023';
  END IF;

  RETURN v_cleaned;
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
  NEW.extra_links := public.validate_extra_links(NEW.extra_links);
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
    NEW.extra_links := public.validate_extra_links(NEW.extra_links);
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
