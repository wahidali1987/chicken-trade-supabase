-- Multi-device sync merges a farmer/customer's `payments` array by id
-- (see mergeById in the app's offline/sync.js) — a whole-row overwrite
-- would let one device silently wipe a payment another device just
-- added. `deleted_payment_ids` is the matching tombstone list: an id a
-- device has deleted stays here forever, so a sync merge never lets
-- another device's still-undeleted copy of that same payment resurrect it.
alter table farmers add column if not exists deleted_payment_ids jsonb default '[]'::jsonb;
alter table customers add column if not exists deleted_payment_ids jsonb default '[]'::jsonb;
