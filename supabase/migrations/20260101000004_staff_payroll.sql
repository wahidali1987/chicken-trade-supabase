-- Staff payroll: two staff types, tracked differently.
--   pay_type = 'daily'   ('roz') — the trader logs an `earnings` entry
--                          per batch of days worked (days x pay_rate).
--   pay_type = 'monthly'          — no earnings entries at all; pay_rate
--                          IS each calendar month's fixed salary, and due
--                          is computed from `payments` alone (see the
--                          app's staffLedger in src/context/AppContext.js).
-- `payments` is money actually handed over — can land any time (mid-month
-- advance), independent of when/whether an earning was logged. Same
-- id-keyed array + tombstone-list merge pattern as a farmer/customer's
-- `payments` (see payment_tombstones.sql and mergeById in the app's
-- offline/sync.js) — `deleted_earning_ids`/`deleted_payment_ids` are what
-- stop a sync merge from resurrecting a deleted earning/payment from
-- another device's still-undeleted copy.
alter table staff add column if not exists pay_type text not null default 'monthly';
alter table staff add column if not exists pay_rate numeric default 0;
alter table staff add column if not exists earnings jsonb default '[]'::jsonb;
alter table staff add column if not exists payments jsonb default '[]'::jsonb;
alter table staff add column if not exists deleted_earning_ids jsonb default '[]'::jsonb;
alter table staff add column if not exists deleted_payment_ids jsonb default '[]'::jsonb;
