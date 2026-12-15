-- End-to-end Competition Registration & Submission Review triggers.
-- Idempotent & forward-only.

-- Prevent duplicate submissions by the same student for the same competition
CREATE UNIQUE INDEX IF NOT EXISTS submissions_unique_user_comp_idx
  ON public.submissions (competition_id, user_id)
  WHERE user_id IS NOT NULL;

-- 1. Authoritatively populate student_name, student_email, and validate proposal_url on INSERT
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

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_submissions_prepare ON public.submissions;
CREATE TRIGGER trg_submissions_prepare
  BEFORE INSERT ON public.submissions
  FOR EACH ROW EXECUTE FUNCTION public.prepare_submission();

-- 2. Notify student automatically when Admin updates submission status (approved / rejected / revision)
CREATE OR REPLACE FUNCTION public.notify_student_on_submission_review()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_comp_title text;
  v_title text;
  v_msg text;
BEGIN
  IF NEW.user_id IS NULL OR NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  IF NEW.status NOT IN ('approved', 'rejected', 'revision') THEN
    RETURN NEW;
  END IF;

  SELECT title INTO v_comp_title
  FROM public.competitions
  WHERE id = NEW.competition_id;

  v_comp_title := COALESCE(v_comp_title, NEW.competition_id);

  IF NEW.status = 'approved' THEN
    v_title := 'Registration Approved!';
    v_msg := format('Your submission "%s" for %s was approved.', NEW.title, v_comp_title);
  ELSIF NEW.status = 'revision' THEN
    v_title := 'Submission Needs Revision';
    v_msg := format('Your submission "%s" for %s requires revision.', NEW.title, v_comp_title);
  ELSE
    v_title := 'Submission Not Approved';
    v_msg := format('Your submission "%s" for %s was not approved.', NEW.title, v_comp_title);
  END IF;

  IF NEW.score IS NOT NULL THEN
    v_msg := v_msg || format(' Score: %s.', NEW.score);
  END IF;
  IF NEW.feedback IS NOT NULL AND trim(NEW.feedback) <> '' THEN
    v_msg := v_msg || ' Note: ' || left(trim(NEW.feedback), 200);
  END IF;

  INSERT INTO public.notifications (user_id, type, title, message, competition_id)
  VALUES (NEW.user_id, 'update', left(v_title, 120), left(v_msg, 500), NEW.competition_id);

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_submissions_review_notify ON public.submissions;
CREATE TRIGGER trg_submissions_review_notify
  AFTER UPDATE OF status ON public.submissions
  FOR EACH ROW EXECUTE FUNCTION public.notify_student_on_submission_review();

-- Allow authenticated students to view & update their own pending submission if needed
GRANT SELECT, INSERT ON public.submissions TO authenticated;
