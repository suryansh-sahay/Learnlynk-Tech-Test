# LearnLynk – Technical Assessment 

Thanks for taking the time to complete this assessment. The goal is to understand how you think about problems and how you structure real project work. This is a small, self-contained exercise that should take around **2–3 hours**. It’s completely fine if you don’t finish everything—just note any assumptions or TODOs.

We use:

- **Supabase Postgres**
- **Supabase Edge Functions (TypeScript)**
- **Next.js + TypeScript**

You may use your own free Supabase project.

---

## Overview

There are four technical tasks:

1. Database schema — `backend/schema.sql`  
2. RLS policies — `backend/rls_policies.sql`  
3. Edge Function — `backend/edge-functions/create-task/index.ts`  
4. Next.js page — `frontend/pages/dashboard/today.tsx`  

There is also a short written question about Stripe in this README.

Feel free to use Supabase/PostgreSQL docs, or any resource you normally use.

---

## Task 1 — Database Schema

File: `backend/schema.sql`

Create the following tables:

- `leads`  
- `applications`  
- `tasks`  

Each table should include standard fields:

```sql
id uuid primary key default gen_random_uuid(),
tenant_id uuid not null,
created_at timestamptz default now(),
updated_at timestamptz default now()
```

Additional requirements:

- `applications.lead_id` → FK to `leads.id`  
- `tasks.application_id` → FK to `applications.id`  
- `tasks.type` should only allow: `call`, `email`, `review`  
- `tasks.due_at >= tasks.created_at`  
- Add reasonable indexes for typical queries:  
  - Leads: `tenant_id`, `owner_id`, `stage`  
  - Applications: `tenant_id`, `lead_id`  
  - Tasks: `tenant_id`, `due_at`, `status`  

---

## Task 2 — Row-Level Security

File: `backend/rls_policies.sql`

We want:

- Counselors can see:
  - Leads they own, or  
  - Leads assigned to any team they belong to  
- Admins can see all leads belonging to their tenant

Assume the existence of:

```
users(id, tenant_id, role)
teams(id, tenant_id)
user_teams(user_id, team_id)
```

JWT contains:

- `user_id`
- `role`
- `tenant_id`

Tasks:

1. Enable RLS on `leads`  
2. Write a **SELECT** policy enforcing the rules above  
3. Write an **INSERT** policy that allows counselors/admins to add leads under their tenant  

---

## Task 3 — Edge Function: create-task

File: `backend/edge-functions/create-task/index.ts`

Write a simple POST endpoint that:

### Input:
```json
{
  "application_id": "uuid",
  "task_type": "call",
  "due_at": "2025-01-01T12:00:00Z"
}
```

### Requirements:
- Validate:
  - `task_type` is `call`, `email`, or `review`
  - `due_at` is a valid *future* timestamp  
- Insert a row into `tasks` using the service role key  
- Return:

```json
{ "success": true, "task_id": "..." }
```

On validation error → return **400**  
On internal errors → return **500**

---

## Task 4 — Frontend Page: `/dashboard/today`

File: `frontend/pages/dashboard/today.tsx`

Build a small page that:

- Fetches tasks due **today** (status ≠ completed)  
- Uses the provided Supabase client  
- Displays:  
  - type  
  - application_id  
  - due_at  
  - status  
- Adds a “Mark Complete” button that updates the task in Supabase  

---

## Task 5 — Stripe Checkout (Written Answer)

Add a section titled:

```
## Stripe Answer
```

Write **8–12 lines** describing how you would implement a Stripe Checkout flow for an application fee, including:

- When you insert a `payment_requests` row  
- When you call Stripe  
- What you store from the checkout session  
- How you handle webhooks  
- How you update the application after payment succeeds  

---

## Submission

1. Push your work to a public GitHub repo.  
2. Add your Stripe answer at the bottom of this file.  
3. Share the link.


Good luck.

---

## Stripe Answer

To implement a Stripe Checkout flow for an application fee, I would follow this approach:

1. **Create Payment Request**: When a counselor initiates payment for an application, insert a row into the `payment_requests` table with fields: `application_id`, `amount`, `currency`, `status` (set to "pending"), and `created_at`. This creates an audit trail before calling Stripe.

2. **Create Checkout Session**: Call `stripe.checkout.sessions.create()` with the amount, currency, success/cancel URLs, and metadata containing `application_id` and `payment_request_id`. This redirects the user to Stripe's hosted checkout page.

3. **Store Session Data**: Save the returned `checkout_session.id`, `checkout_session.url`, and `checkout_session.expires_at` in the `payment_requests` table. Update the status to "checkout_created" and store the session URL for potential retry scenarios.

4. **Handle Webhooks**: Set up a webhook endpoint to listen for `checkout.session.completed` and `payment_intent.succeeded` events. Verify the webhook signature using `stripe.webhooks.constructEvent()`. When payment succeeds, update the `payment_requests.status` to "completed" and store `payment_intent_id` and `paid_at` timestamp.

5. **Update Application**: In the same webhook transaction, update the `applications` table: set `payment_status` to "paid", `application_fee_paid_at` to the current timestamp, and potentially advance the `stage` to the next step (e.g., from "pending_payment" to "under_review"). This ensures payment confirmation triggers the application workflow progression atomically.

**Error Handling**: For failed payments or expired sessions, listen to `checkout.session.expired` and `payment_intent.payment_failed` events to update `payment_requests.status` to "failed" or "expired", allowing counselors to retry or contact the applicant.

---

## Testing Note

> **Note:** The RLS policies assume `users`, `teams`, and `user_teams` tables exist. For testing purposes, run `backend/helper_tables.sql` before running `rls_policies.sql` to create these supporting tables.

---

## Testing

I tested this locally with a free Supabase account. Created a project, ran the SQL files (`schema.sql`, `helper_tables.sql`, `rls_policies.sql`), added test data, configured the frontend with environment variables, and ran `npm run dev`. 

![Working Dashboard](screenshot-working.png)

Everything works - tasks load and display correctly.
