-- Helper tables for RLS policies (assumed to exist per README)
-- Need to run this before rls_policies.sql for testing

CREATE TABLE IF NOT EXISTS public.users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  role text NOT NULL CHECK (role IN ('admin', 'counselor')),
  email text,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.teams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  name text,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_teams (
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  PRIMARY KEY (user_id, team_id)
);

-- Add team_id to leads table (for team-based lead assignment)
ALTER TABLE public.leads 
  ADD COLUMN IF NOT EXISTS team_id uuid REFERENCES public.teams(id);

-- Add index for team_id lookups
CREATE INDEX IF NOT EXISTS idx_leads_team_id ON public.leads(team_id);
