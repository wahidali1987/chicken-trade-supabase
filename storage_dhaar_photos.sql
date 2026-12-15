-- Storage for the "dhaar" (weighing tally) paper photos, one per
-- farmer/customer line. Public bucket (photos aren't sensitive data,
-- just proof-of-weighing) so the app can display them via a plain URL
-- without generating signed URLs — but writes still stay scoped to the
-- uploader's own trader folder via RLS, so no one can dump files into
-- another tenant's path.
insert into storage.buckets (id, name, public)
values ('dhaar-photos', 'dhaar-photos', true)
on conflict (id) do nothing;

drop policy if exists "dhaar photos public read" on storage.objects;
create policy "dhaar photos public read" on storage.objects
  for select using (bucket_id = 'dhaar-photos');

drop policy if exists "dhaar photos tenant write" on storage.objects;
create policy "dhaar photos tenant write" on storage.objects
  for insert with check (
    bucket_id = 'dhaar-photos' and (storage.foldername(name))[1] = current_trader_id()::text
  );

drop policy if exists "dhaar photos tenant update" on storage.objects;
create policy "dhaar photos tenant update" on storage.objects
  for update using (
    bucket_id = 'dhaar-photos' and (storage.foldername(name))[1] = current_trader_id()::text
  );

drop policy if exists "dhaar photos tenant delete" on storage.objects;
create policy "dhaar photos tenant delete" on storage.objects
  for delete using (
    bucket_id = 'dhaar-photos' and (storage.foldername(name))[1] = current_trader_id()::text
  );
