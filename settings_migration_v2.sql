-- Replaces the earlier two-boolean staff visibility columns with one
-- flexible jsonb config, so adding another toggle later never needs a
-- schema migration again. Default: everything OFF (staff sees nothing
-- extra until the trader explicitly turns a field on).
alter table traders drop column if exists staff_show_rate;
alter table traders drop column if exists staff_show_amount;

alter table traders add column if not exists staff_visibility jsonb not null default '{
  "loadingRate": false,
  "farmerPaidAmount": false,
  "unloadingRate": false,
  "customerPaidAmount": false,
  "customerDue": false,
  "shortage": false,
  "profitLoss": false
}'::jsonb;
