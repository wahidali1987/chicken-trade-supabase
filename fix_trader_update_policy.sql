-- Missing since the original schema only ever granted select+insert on
-- traders — updateStaffVisibility's UPDATE was silently blocked by RLS
-- (0 rows affected, no error surfaced), so toggles never actually saved.
drop policy if exists trader_update_self on traders;
create policy trader_update_self on traders for update using (id = auth.uid()) with check (id = auth.uid());

-- Also missing: staff could never read their own trader's row (needed
-- so a staff device picks up the visibility settings at all).
drop policy if exists staff_read_own_trader on traders;
create policy staff_read_own_trader on traders for select using (id = current_trader_id());
