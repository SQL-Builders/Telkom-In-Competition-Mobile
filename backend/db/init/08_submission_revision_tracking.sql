-- Track revision count & full proposal version history so Web Admin clearly sees
-- when a pending submission is a student's resubmitted revision (v2, v3, ...).

ALTER TABLE public.submissions
  ADD COLUMN IF NOT EXISTS revision_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS proposal_history jsonb NOT NULL DEFAULT '[]'::jsonb;

-- Backfill v1 history for existing submissions that have empty proposal_history
UPDATE public.submissions
SET proposal_history = jsonb_build_array(
  jsonb_build_object(
    'version', 1,
    'title', title,
    'url', COALESCE(proposal_url, ''),
    'submittedDate', to_char(submitted_at AT TIME ZONE 'UTC', 'YYYY-MM-DD')
  )
)
WHERE jsonb_array_length(proposal_history) = 0;

-- Update INSERT trigger to initialize v1 in proposal_history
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

-- Update REVISION trigger to increment revision_count & append new version into proposal_history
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
