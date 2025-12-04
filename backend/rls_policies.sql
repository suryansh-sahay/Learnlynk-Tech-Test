-- LearnLynk Tech Test - Task 2: RLS Policies on leads

alter table public.leads enable row level security;

-- Example helper: assume JWT has tenant_id, user_id, role.
-- You can use: current_setting('request.jwt.claims', true)::jsonb

-- TODO: write a policy so:
-- - counselors see leads where they are owner_id OR in one of their teams
-- - admins can see all leads of their tenant


-- Example skeleton for SELECT (replace with your own logic):

-- SELECT policy: Admins see all tenant leads, counselors see owned or team leads
create policy "leads_select_policy"
on public.leads
for select
using (
  -- Extract JWT claims
  (
    -- Admins can see all leads in their tenant
    ((current_setting('request.jwt.claims', true)::jsonb->>'role') = 'admin'
     and tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid)
    
    or
    
    -- Counselors can see leads they own
    ((current_setting('request.jwt.claims', true)::jsonb->>'role') = 'counselor'
     and owner_id = (current_setting('request.jwt.claims', true)::jsonb->>'user_id')::uuid)
    
    or
    
    -- Counselors can see leads assigned to their teams
    ((current_setting('request.jwt.claims', true)::jsonb->>'role') = 'counselor'
     and exists (
       select 1 from public.user_teams ut
       join public.teams t on t.id = ut.team_id
       where ut.user_id = (current_setting('request.jwt.claims', true)::jsonb->>'user_id')::uuid
         and t.id = leads.team_id
     ))
  )
);

-- INSERT policy: Counselors and admins can insert leads for their tenant
create policy "leads_insert_policy"
on public.leads
for insert
with check (
  -- Ensure user is admin or counselor
  (current_setting('request.jwt.claims', true)::jsonb->>'role') in ('admin', 'counselor')
  
  and
  
  -- Ensure tenant_id matches JWT tenant_id
  tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid
);
