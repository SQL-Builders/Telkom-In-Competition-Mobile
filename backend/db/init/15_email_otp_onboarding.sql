-- Email OTP verification & post-registration profile onboarding.

-- 1. Track email verification on auth.users (backfill existing users as verified)
ALTER TABLE auth.users
  ADD COLUMN IF NOT EXISTS email_verified_at timestamptz;

UPDATE auth.users
SET email_verified_at = COALESCE(email_verified_at, created_at, now())
WHERE email_verified_at IS NULL;

-- 2. Internal OTP codes table (never exposed via PostgREST)
CREATE TABLE IF NOT EXISTS auth.email_otps (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  code_hash text NOT NULL,
  attempts integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  expires_at timestamptz NOT NULL,
  used_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS email_otps_user_created_idx
  ON auth.email_otps (user_id, created_at DESC);

GRANT SELECT, INSERT, UPDATE, DELETE ON auth.email_otps TO auth_service;

-- 3. Track profile onboarding completion on public.profiles (backfill existing profiles as completed)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS profile_completed boolean NOT NULL DEFAULT false;

UPDATE public.profiles
SET profile_completed = true
WHERE profile_completed = false;

GRANT UPDATE (full_name, university, major, bio, interests, skills, profile_completed, updated_at)
  ON public.profiles TO authenticated;
GRANT UPDATE (full_name, university, major, bio, interests, skills, profile_completed, updated_at)
  ON public.profiles TO reviewer;
GRANT UPDATE (full_name, university, major, bio, interests, skills, profile_completed, updated_at)
  ON public.profiles TO admin;
