-- ChickenTradeApp — Supabase multi-tenant schema
-- Every business table carries trader_id; RLS policies enforce that a
-- session can only touch rows belonging to its own trader (tenant).
-- auth.users.id doubles as traders.id for the trader account itself.
--
-- Orders keep their rich nested shape (farmerLines/customerLines/
-- weighings/vehicle/expenses) as a single `data` jsonb column, same
-- choice the local SQLite version made and for the same reason: the
-- whole app (12+ screens) reads/writes that nested shape through one
-- generic `updateOrder` patcher, so normalizing every nested array into
-- its own table would mean rewriting every screen for no real benefit
-- at this scale. `date`/`status` stay as real indexed columns so
-- date-range and status filtering is still a real SQL query.

-- App-wide config the app checks on startup (force-update gate) — not
-- tied to any trader, so it gets its own public-read table. Only ever
-- written from the Supabase dashboard, never from the app.
create table app_settings (
  id int primary key default 1,
  min_supported_version text not null default '1.0.0',
  update_message text,
  -- Free trial length for new signups — edit in the Table Editor any
  -- time, no SQL needed; applies to signups from then on.
  trial_days int not null default 30,
  -- Shown on the subscription-expired screen — edit any time.
  support_whatsapp text,
  support_phone text,
  constraint single_row check (id = 1)
);
insert into app_settings (id, min_supported_version) values (1, '1.0.0');
alter table app_settings enable row level security;
create policy "app settings public read" on app_settings for select using (true);

create table traders (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  mobile text not null unique,
  -- Trader-controlled staff-visibility toggles (Settings tab) — one
  -- flexible jsonb blob so a new toggle never needs a schema migration.
  -- Everything defaults to OFF: staff see nothing extra until the
  -- trader explicitly turns a field on.
  staff_visibility jsonb not null default '{
    "loadingRate": false,
    "farmerPaidAmount": false,
    "unloadingRate": false,
    "customerPaidAmount": false,
    "customerDue": false,
    "shortage": false,
    "profitLoss": false
  }'::jsonb,
  -- Manual subscription tracking — see supabase/subscription.sql for
  -- the full rationale. Trial length actually comes from app_settings.
  -- trial_days at signup time (the app computes it); the 30-day default
  -- below is just a fallback if that lookup ever fails. "Renewing" is
  -- just pushing expires_at forward by hand in the Table Editor.
  -- Read-only cutoff = status='cancelled' or expires_at < now().
  subscription_status text not null default 'trial' check (subscription_status in ('trial', 'active', 'cancelled')),
  subscription_expires_at timestamptz not null default (now() + interval '30 days'),
  created_at timestamptz not null default now()
);

create table staff (
  id uuid primary key references auth.users(id) on delete cascade,
  trader_id uuid not null references traders(id) on delete cascade,
  name text not null,
  mobile text not null,
  role text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (trader_id, mobile)
);

create table farmers (
  id uuid primary key default gen_random_uuid(),
  trader_id uuid not null references traders(id) on delete cascade,
  name text not null,
  mobile text,
  area text,
  district text,
  state text,
  pincode text,
  default_rate numeric not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table customers (
  id uuid primary key default gen_random_uuid(),
  trader_id uuid not null references traders(id) on delete cascade,
  name text not null,
  mobile text,
  address text,
  district text,
  state text,
  pincode text,
  default_rate numeric not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table orders (
  id uuid primary key default gen_random_uuid(),
  trader_id uuid not null references traders(id) on delete cascade,
  date date not null,
  status text not null default 'new' check (status in ('new','loading','transit','delivered','settled')),
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_orders_trader_date on orders(trader_id, date);
create index idx_orders_trader_status on orders(trader_id, status);

-- ---- helper: current session's trader_id (works for both trader & staff logins) ----
-- security definer + row_security off: must bypass RLS on traders/staff
-- itself — otherwise looking up a staff row here re-triggers the same
-- staff RLS policy that calls this function, an infinite loop (Postgres
-- error "stack depth limit exceeded").
create or replace function current_trader_id()
returns uuid
language sql stable security definer set search_path = public set row_security = off
as $$
  select coalesce(
    (select id from traders where id = auth.uid()),
    (select trader_id from staff where id = auth.uid())
  );
$$;

-- ---- RLS ----
alter table traders enable row level security;
alter table staff enable row level security;
alter table farmers enable row level security;
alter table customers enable row level security;
alter table orders enable row level security;

create policy trader_self on traders for select using (id = auth.uid());
create policy trader_self_insert on traders for insert with check (id = auth.uid());
create policy trader_update_self on traders for update using (id = auth.uid()) with check (id = auth.uid());
create policy staff_read_own_trader on traders for select using (id = current_trader_id());

create policy staff_same_tenant on staff for all
  using (trader_id = current_trader_id())
  with check (trader_id = current_trader_id());

create policy farmers_tenant on farmers for all
  using (trader_id = current_trader_id())
  with check (trader_id = current_trader_id());

create policy customers_tenant on customers for all
  using (trader_id = current_trader_id())
  with check (trader_id = current_trader_id());

create policy orders_tenant on orders for all
  using (trader_id = current_trader_id())
  with check (trader_id = current_trader_id());
