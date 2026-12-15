-- ===== 1. app_settings (force-update + trial_days + support contact) =====
create table if not exists app_settings (
  id int primary key default 1,
  min_supported_version text not null default '1.0.0',
  update_message text,
  trial_days int not null default 30,
  support_whatsapp text,
  support_phone text,
  constraint single_row check (id = 1)
);

insert into app_settings (id, min_supported_version)
values (1, '1.0.0')
on conflict (id) do nothing;

alter table app_settings enable row level security;

drop policy if exists "app settings public read" on app_settings;
create policy "app settings public read" on app_settings
  for select using (true);

-- ===== 2. subscription tracking on traders =====
alter table traders add column if not exists subscription_status text not null default 'trial'
  check (subscription_status in ('trial', 'active', 'cancelled'));
alter table traders add column if not exists subscription_expires_at timestamptz
  not null default (now() + interval '30 days');

-- ===== 3. safety net columns (in case app_settings already existed
-- from an earlier partial run without these) =====
alter table app_settings add column if not exists trial_days int not null default 30;
alter table app_settings add column if not exists support_whatsapp text;
alter table app_settings add column if not exists support_phone text;
