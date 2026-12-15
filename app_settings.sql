-- System-wide config the app checks on startup — not tied to any one
-- trader, so it needs its own table with a public read policy. Only
-- ever written from the Supabase dashboard (no insert/update/delete
-- policy is granted to any client role), so bumping min_supported_version
-- there is what triggers the force-update screen for everyone.
create table if not exists app_settings (
  id int primary key default 1,
  min_supported_version text not null default '1.0.0',
  update_message text,
  -- Free trial length for new trader signups — edit this number in the
  -- Table Editor any time, no SQL needed; applies to signups from then on.
  trial_days int not null default 30,
  -- Shown on the subscription-expired screen — edit any time.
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
