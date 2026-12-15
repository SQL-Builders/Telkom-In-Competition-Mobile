-- Team member limit per competition (admin-configurable) and student team_members array on submissions.

ALTER TABLE public.competitions
  ADD COLUMN IF NOT EXISTS max_team_members integer NOT NULL DEFAULT 3;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'competitions_max_team_members_check'
  ) THEN
    ALTER TABLE public.competitions
      ADD CONSTRAINT competitions_max_team_members_check
      CHECK (max_team_members BETWEEN 1 AND 20);
  END IF;
END $$;

ALTER TABLE public.submissions
  ADD COLUMN IF NOT EXISTS team_members text[] NOT NULL DEFAULT '{}';

-- Clean up any previously serialized '[object Object]' feedback strings
UPDATE public.submissions
SET feedback = ''
WHERE feedback = '[object Object]';

-- Grant UPDATE on team_members to authenticated for revision resubmission
GRANT UPDATE (team_name, team_members, title, proposal_url, stage) ON public.submissions TO authenticated;

-- Helper: sanitize team_members array (trim, drop blanks) and validate total team size (1 leader + additional members)
CREATE OR REPLACE FUNCTION public.validate_submission_team_members(
  p_competition_id text,
  p_members text[]
)
RETURNS text[]
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_max integer := 3;
  v_cleaned text[] := '{}';
  v_item text;
BEGIN
  SELECT COALESCE(max_team_members, 3) INTO v_max
  FROM public.competitions
  WHERE id = p_competition_id;

  IF p_members IS NOT NULL THEN
    FOREACH v_item IN ARRAY p_members LOOP
      v_item := trim(COALESCE(v_item, ''));
      IF char_length(v_item) > 0 THEN
        v_cleaned := array_append(v_cleaned, left(v_item, 100));
      END IF;
    END LOOP;
  END IF;

  -- Total members = 1 (logged-in leader) + additional team_members
  IF (1 + COALESCE(array_length(v_cleaned, 1), 0)) > v_max THEN
    RAISE EXCEPTION 'Maximum team size for this competition is % members.', v_max
      USING ERRCODE = '22023';
  END IF;

  RETURN v_cleaned;
END;
$$;

-- Update INSERT trigger to enforce max_team_members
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
BEGIN
  IF v_caller IS NOT NULL AND v_role = 'authenticated' THEN
    NEW.user_id := v_caller;
    NEW.status := 'pending';
    NEW.score := NULL;
    NEW.feedback := '';
    NEW.revision_count := 0;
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

-- Update REVISION trigger to enforce max_team_members too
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

    IF NEW.proposal_url IS NOT NULL AND trim(NEW.proposal_url) <> '' THEN
      NEW.proposal_url := trim(NEW.proposal_url);
      IF NEW.proposal_url !~ '^https://[^[:space:]]+$' THEN
        RAISE EXCEPTION 'Proposal link must start with https://'
          USING ERRCODE = '22023';
      END IF;
    ELSE
      NEW.proposal_url := NULL;
    END IF;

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
