-- Allow students to revise and resubmit ONLY their own submission when Admin sets status = 'revision'.
-- Students cannot directly modify status, score, or feedback; trigger resets status to 'pending'.

GRANT UPDATE (team_name, title, proposal_url, stage) ON public.submissions TO authenticated;

DROP POLICY IF EXISTS submissions_student_update_revision ON public.submissions;
CREATE POLICY submissions_student_update_revision ON public.submissions
  FOR UPDATE TO authenticated
  USING (user_id = public.current_user_id() AND status = 'revision')
  WITH CHECK (user_id = public.current_user_id());

CREATE OR REPLACE FUNCTION public.prepare_submission_revision()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text := coalesce(current_setting('request.jwt.claims', true)::jsonb ->> 'role', '');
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

    NEW.status := 'pending';
    NEW.submitted_at := now();
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_submissions_student_resubmit ON public.submissions;
CREATE TRIGGER trg_submissions_student_resubmit
  BEFORE UPDATE ON public.submissions
  FOR EACH ROW EXECUTE FUNCTION public.prepare_submission_revision();
