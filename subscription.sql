-- Manual subscription tracking. New traders get a 30-day trial
-- automatically (default expression below); after that, whoever manages
-- billing extends `subscription_expires_at` by hand in the Supabase
-- Table Editor whenever a trader pays (no separate admin UI needed for
-- this manual phase) — no app code involved in activating someone.
--
-- Read-only cutoff (enforced by the app) is simply:
--   subscription_status = 'cancelled' OR subscription_expires_at < now()
-- so "renewing" is just pushing expires_at forward; "status" only needs
-- touching to force an immediate cutoff (cancelled) or to label it
-- 'active' once paid (informational — expires_at is what actually gates).
alter table traders add column if not exists subscription_status text not null default 'trial'
  check (subscription_status in ('trial', 'active', 'cancelled'));
alter table traders add column if not exists subscription_expires_at timestamptz
  not null default (now() + interval '30 days');
