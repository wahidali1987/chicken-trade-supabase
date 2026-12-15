-- Makes the trial length editable from the Supabase Table Editor
-- (app_settings.trial_days) instead of being baked into the traders
-- table's column default — change the number there any time, it applies
-- to every signup from that point on. Existing traders are unaffected
-- either way (their expires_at was already set at their own signup).
alter table app_settings add column if not exists trial_days int not null default 30;
