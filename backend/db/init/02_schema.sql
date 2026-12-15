CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS auth;

-- Internal authentication tables (never exposed via PostgREST)
CREATE TABLE IF NOT EXISTS auth.users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL UNIQUE CHECK (char_length(email) <= 254),
  password_hash text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS auth.refresh_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS refresh_tokens_user_idx
  ON auth.refresh_tokens (user_id, expires_at DESC);

CREATE TABLE IF NOT EXISTS auth.password_reset_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  used_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Public API tables (exposed via PostgREST with strict RLS)
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NOT NULL CHECK (char_length(email) <= 254),
  full_name text NOT NULL CHECK (char_length(full_name) BETWEEN 1 AND 100),
  university text NOT NULL DEFAULT 'Telkom University' CHECK (char_length(university) <= 120),
  major text NOT NULL DEFAULT '' CHECK (char_length(major) <= 120),
  bio text NOT NULL DEFAULT '' CHECK (char_length(bio) <= 120),
  interests text[] NOT NULL DEFAULT ARRAY['UI/UX Design', 'Data Science']
    CHECK (cardinality(interests) <= 20),
  skills text[] NOT NULL DEFAULT ARRAY['Figma', 'Prototyping']
    CHECK (cardinality(skills) <= 30),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.competitions (
  id text PRIMARY KEY CHECK (id ~ '^[a-z0-9][a-z0-9-]{1,63}$'),
  title text NOT NULL CHECK (char_length(title) <= 160),
  category text NOT NULL CHECK (char_length(category) <= 60),
  description text NOT NULL CHECK (char_length(description) <= 2000),
  keywords text[] NOT NULL DEFAULT '{}',
  deadline timestamptz NOT NULL,
  format text NOT NULL CHECK (format IN ('online', 'offline', 'hybrid')),
  poster_url text,
  organizer_name text NOT NULL DEFAULT 'Telkom University',
  organizer_logo_url text,
  registration_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.participations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  competition_id text NOT NULL REFERENCES public.competitions(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'planned'
    CHECK (status IN ('planned', 'preparing', 'registered', 'completed')),
  is_bookmarked boolean NOT NULL DEFAULT false,
  notes text NOT NULL DEFAULT '' CHECK (char_length(notes) <= 500),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, competition_id)
);

CREATE INDEX IF NOT EXISTS participations_user_idx
  ON public.participations (user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS public.deadline_reminders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  competition_id text NOT NULL REFERENCES public.competitions(id) ON DELETE CASCADE,
  enabled boolean NOT NULL DEFAULT true,
  days_before integer NOT NULL DEFAULT 3 CHECK (days_before IN (1, 3, 7)),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, competition_id)
);

CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type text NOT NULL DEFAULT 'update'
    CHECK (type IN ('deadline', 'update', 'team', 'recommendation')),
  title text NOT NULL CHECK (char_length(title) <= 120),
  message text NOT NULL CHECK (char_length(message) <= 500),
  is_read boolean NOT NULL DEFAULT false,
  competition_id text REFERENCES public.competitions(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS notifications_user_created_idx
  ON public.notifications (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  deadline_reminders boolean NOT NULL DEFAULT true,
  relevant_competitions boolean NOT NULL DEFAULT true,
  competition_updates boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Initial seed competitions (idempotent)
INSERT INTO public.competitions (id, title, category, description, keywords, deadline, format, organizer_name)
VALUES
  (
    'ui-ux-2026',
    'National UI/UX Design Challenge 2026',
    'UI/UX Design',
    'Design thoughtful digital experiences and present your ideas to a panel of industry experts.',
    ARRAY['design', 'product', 'user experience', 'creative'],
    '2026-12-28T16:59:59Z',
    'online',
    'Telkom University Design Lab'
  ),
  (
    'app-innovation-2026',
    'International App Innovation Awards',
    'Programming',
    'Build an innovative mobile application with a team of creative problem solvers.',
    ARRAY['app', 'mobile', 'development', 'technology'],
    '2027-01-15T16:59:59Z',
    'hybrid',
    'Telkom Innovation Center'
  ),
  (
    'data-science-2026',
    'National Data Science Competition',
    'Data Science',
    'Turn real-world data into useful insights through analytics and machine learning.',
    ARRAY['analytics', 'machine learning', 'AI', 'data'],
    '2027-01-25T16:59:59Z',
    'online',
    'Telkom AI & Data Society'
  ),
  (
    'business-case-2026',
    'Young Business Case Competition',
    'Business',
    'Solve a business challenge and pitch a practical strategy to industry judges.',
    ARRAY['strategy', 'startup', 'entrepreneurship', 'case study'],
    '2027-02-05T16:59:59Z',
    'offline',
    'School of Economics & Business'
  )
ON CONFLICT (id) DO NOTHING;
