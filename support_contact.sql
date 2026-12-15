-- Support contact numbers shown on the subscription-expired screen —
-- editable in the Table Editor, no code change needed to update them.
alter table app_settings add column if not exists support_whatsapp text;
alter table app_settings add column if not exists support_phone text;
