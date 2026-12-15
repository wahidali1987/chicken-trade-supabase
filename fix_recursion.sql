create or replace function current_trader_id()
returns uuid
language sql stable security definer set search_path = public set row_security = off
as $$
  select coalesce(
    (select id from traders where id = auth.uid()),
    (select trader_id from staff where id = auth.uid())
  );
$$;
