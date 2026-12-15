# Chicken Trade — Supabase backend

SQL schema, migrations and the edge function for the
[Chicken Trade mobile app](https://github.com/wahidali1987/chicken-trade-mobile).

The app is multi-tenant: every business table carries a `trader_id`, and
Row Level Security (RLS) restricts each session to its own trader's rows.
A trader's `auth.users.id` doubles as `traders.id`; staff accounts are
linked to a trader through `staff.trader_id`.

## Contents

| File | Purpose |
|---|---|
| `schema.sql` | Full base schema: `app_settings`, `traders`, `staff`, `farmers`, `customers`, `orders`, the `current_trader_id()` helper and all RLS policies |
| `archive_farmers_customers.sql` | Adds the `archived` flag to `farmers` and `customers` |
| `payment_tombstones.sql` | Adds `deleted_payment_ids` to `farmers`/`customers` — multi-device sync merge for the `payments` array |
| `staff_payroll.sql` | Adds daily/monthly pay (`pay_type`, `pay_rate`, `earnings`, `payments`, and their tombstone lists) to `staff` |
| `analytics_events.sql` | Write-only product analytics / crash-log table |
| `storage_dhaar_photos.sql` | `dhaar-photos` storage bucket and its upload policies |
| `run_all_pending.sql` | Idempotent catch-up script (`app_settings` + subscription columns) for a database created before those were added |
| `app_settings.sql`, `subscription.sql`, `support_contact.sql`, `trial_days_config.sql`, `settings_migration_v2.sql` | Individual migrations. Already folded into `schema.sql` for fresh installs |
| `fix_recursion.sql`, `fix_trader_update_policy.sql` | Fixes. Already folded into `schema.sql` for fresh installs |
| `functions/create-staff/index.ts` | Edge function: trader-only staff account creation |

## Setting up a new project

Run these in the Supabase SQL editor, in this order:

1. `schema.sql`
2. `archive_farmers_customers.sql`
3. `payment_tombstones.sql`
4. `staff_payroll.sql`
5. `analytics_events.sql`
6. `storage_dhaar_photos.sql`

Then deploy the edge function (see below).

For an **existing** database created from an older `schema.sql`, run
`run_all_pending.sql` (safe to re-run) and then whichever of the
individual migrations above it is still missing.

> This ordering is derived from reading the files, not from replaying
> them against a fresh project. Verify on a scratch Supabase project
> before relying on it.

## CLI migrations (`supabase/migrations/`)

The same six files above are also tracked as ordered, timestamped
migrations under `supabase/migrations/`, so schema changes can go through
`supabase db push` (and the CI workflow below) instead of pasting SQL
into the dashboard by hand from here on.

**One-time catch-up for this project** (`tradpro`, already has the first
four applied by hand, from before this existed): tell the CLI they're
already applied, so `db push` doesn't try to re-run `schema.sql`'s plain
`create table` statements against tables that already exist.

```sh
cd supabase
supabase link --project-ref ymdlifpzqetlwbdbjwyq
supabase migration repair --status applied 20260101000001  # schema.sql
supabase migration repair --status applied 20260101000002  # archive_farmers_customers.sql
supabase migration repair --status applied 20260101000005  # analytics_events.sql
supabase migration repair --status applied 20260101000006  # storage_dhaar_photos.sql
```

Then push the two genuinely-not-yet-applied ones:

```sh
supabase db push
```

That applies `20260101000003_payment_tombstones.sql` and
`20260101000004_staff_payroll.sql` — both idempotent (`add column if not
exists`), safe even if run twice.

From then on, a new schema change is just: add a new
`supabase/migrations/<timestamp>_<name>.sql` file, `supabase db push` to
apply it locally/manually, and let the CI workflow apply it to `tradpro`
on merge to `master`.

### CI: `.github/workflows/deploy-migrations.yml`

Runs `supabase db push` against `tradpro` whenever a migration file is
pushed to `master`. Needs two repo secrets (Settings → Secrets and
variables → Actions), not committed anywhere:

- `SUPABASE_ACCESS_TOKEN` — a personal access token from
  [supabase.com/dashboard/account/tokens](https://supabase.com/dashboard/account/tokens)
- `SUPABASE_DB_PASSWORD` — this project's database password (Project
  Settings → Database)

## Edge function: `create-staff`

Staff never sign up themselves. Only this function, running with the
service role key, can create a staff login. It verifies that the caller
is a signed-in trader before doing anything, then creates the auth user
(`<mobile>@chickentrade.internal`) and the matching `staff` row, rolling
back the auth user if the insert fails.

It reads these from the function environment, which Supabase injects
automatically on deploy. Nothing is hard-coded and nothing needs to be
committed:

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

Deploy with the Supabase CLI:

```sh
supabase login
supabase link --project-ref <your-project-ref>
supabase functions deploy create-staff
```

## App settings (no code change needed)

`app_settings` is a single-row table, readable by everyone and written
only from the Supabase dashboard. Edit it in the Table Editor:

- `min_supported_version`, `update_message`: bumping the version forces the update screen.
- `trial_days`: free-trial length for signups from that point on.
- `support_whatsapp`, `support_phone`: shown on the subscription-expired screen.

Subscriptions are tracked manually: to renew a trader, push
`traders.subscription_expires_at` forward in the Table Editor. The app
goes read-only when `subscription_status = 'cancelled'` or
`subscription_expires_at < now()`.

## Security notes

- Never commit `.env` files or any service role / secret key. `.gitignore` already excludes `.env*` and the CLI's `.temp/` state.
- The mobile app only ships the **publishable** key; protection comes from RLS, so keep RLS enabled on every new table.
- `analytics_events` has no select policy on purpose. Read it with the service role from an owner-only tool.
