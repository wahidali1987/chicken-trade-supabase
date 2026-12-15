-- Product analytics + crash logging, both write-only from the app.
-- Nobody (anon/authenticated) gets a select policy on purpose — reads
-- are meant to happen from a separate owner-only tool (Table Editor,
-- SQL editor, or a future web dashboard) using the service_role key,
-- which bypasses RLS entirely.

create table if not exists analytics_events (
  id uuid primary key default gen_random_uuid(),
  trader_id uuid references traders(id) on delete set null,
  actor_role text,
  event_name text not null,
  meta jsonb,
  created_at timestamptz not null default now()
);

alter table analytics_events enable row level security;

create policy "analytics_events_insert_anyone"
  on analytics_events for insert
  with check (true);

create table if not exists error_logs (
  id uuid primary key default gen_random_uuid(),
  trader_id uuid references traders(id) on delete set null,
  actor_role text,
  message text not null,
  stack text,
  context jsonb,
  created_at timestamptz not null default now()
);

alter table error_logs enable row level security;

create policy "error_logs_insert_anyone"
  on error_logs for insert
  with check (true);
